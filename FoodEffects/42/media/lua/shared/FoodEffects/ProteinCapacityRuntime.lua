require "TimedActions/ISEatFoodAction"
local ProteinEffect = require "FoodEffects/ProteinEffect"
local CarbohydrateRecovery = require "FoodEffects/CarbohydrateRecovery"
local Runtime = {}

function Runtime.start(dedicated, publish)
    local active = {}
    local conflicted = {}
    local known = {}
    local stopped = false
    local recordKey = "FoodEffects_ProteinCapacity"

    local function observe(outcome, detail, food, fraction, grams, now, previous, deadline, baseline, consumption, boundary)
        if type(ProteinEffect.observer) == "function" then
            pcall(ProteinEffect.observer, outcome, detail, food, fraction, grams, now, previous, deadline, baseline, consumption, boundary)
        end
    end

    local function settings()
        if isServer() ~= dedicated or (not dedicated and isClient()) or type(SandboxVars) ~= "table" then return end
        local options = ProteinEffect.settings(SandboxVars.FoodEffects)
        if options and (not dedicated or options.DedicatedProteinCapacityExperiment == true) then return options end
    end

    local function getActiveDeadline(player)
        local effect = active[player]
        if effect and not stopped and settings() then return effect.deadline end
    end

    local function isEligiblePlayer(player)
        if dedicated then
            local id = player:getOnlineID()
            return id >= 0 and getPlayerByOnlineID(id) == player
        end
        return player:isLocalPlayer()
    end

    local carbohydrate
    local function notify(player)
        if publish then publish(player, getActiveDeadline(player), carbohydrate.getActiveDeadline(player)) end
    end
    carbohydrate = CarbohydrateRecovery.start(dedicated, isEligiblePlayer, publish and notify)

    local function readScalar(player)
        local ok, value = pcall(function() return player:getMaxWeightDelta() end)
        if ok and ProteinEffect.isFinite(value) then return value end
    end

    local function writeScalar(player, value)
        pcall(function() player:setMaxWeightDelta(value) end)
        return readScalar(player)
    end

    local function playerData(player, create)
        local ok, data = pcall(function()
            if create or player:hasModData() then return player:getModData() end
        end)
        if ok and type(data) == "table" then return data end
    end

    local function saveDeadline(effect)
        if effect.data then
            effect.data[recordKey] = { version = 1, deadline = effect.deadline, multiplier = effect.multiplier }
        end
    end

    local function stopEffect(player, reason, now, keepRecord)
        local effect = active[player]
        if not effect then return end
        active[player] = nil
        if effect.data and not keepRecord then effect.data[recordKey] = nil end
        local current = readScalar(player)
        if current == nil then
            if effect.data then effect.data[recordKey] = nil end
            stopped = true
            print("[FoodEffects] Capacity ownership could not be verified. Stop testing and retire this disposable save.")
        elseif current ~= effect.applied then
            if effect.data then effect.data[recordKey] = nil end
            conflicted[player] = true
            print("[FoodEffects] Capacity scalar changed during the experiment. Effect ended without writing the baseline.")
        elseif writeScalar(player, effect.baseline) ~= effect.baseline then
            if effect.data then effect.data[recordKey] = nil end
            stopped = true
            print("[FoodEffects] Capacity restoration failed. Stop testing and retire this disposable save.")
        else
            observe("restored", reason, nil, nil, nil, now, effect.deadline)
        end
        notify(player)
    end

    local function updateEffect(player, effect, now, enabled)
        if not enabled or not ProteinEffect.isFinite(now) or now < effect.lastWorldAge or now >= effect.deadline or
            readScalar(player) ~= effect.applied then
            local reason = enabled and (ProteinEffect.isFinite(now) and now >= effect.deadline and "expired" or "invalid-clock-or-scalar") or "disabled"
            stopEffect(player, reason, now)
        else
            effect.lastWorldAge = now
        end
    end

    local function applyEffect(player, now, deadline, multiplier, data)
        -- Only the neutral scalar observed in the existing SP experiment is supported.
        local baseline = readScalar(player)
        if baseline ~= 1 then return nil, "unsupported-capacity-baseline", baseline end

        local target = baseline * multiplier
        local applied = writeScalar(player, target)
        if applied and math.abs(applied - target) <= 0.000001 then
            local effect = { baseline = baseline, applied = applied, deadline = deadline, lastWorldAge = now,
                multiplier = multiplier, data = data }
            active[player] = effect
            return effect, nil, baseline
        end
        if applied ~= baseline then
            stopped = true
            print("[FoodEffects] Capacity write could not be verified. Stop testing and retire this disposable save.")
        end
        return nil, "capacity-write-unverified", baseline
    end

    local function resumeEffect(player, now)
        if not player or active[player] or conflicted[player] or stopped or player:isDead() then return end
        local data = playerData(player, false)
        local record = data and data[recordKey]
        if type(ProteinEffect.observer) == "function" then
            local detail = record == nil and "no-saved-record" or "record-present"
            observe("reload-baseline", detail, nil, nil, nil, now, nil, nil, readScalar(player))
        end
        if record == nil then return end
        if not ProteinEffect.canResume(record, now) then
            if dedicated then data[recordKey] = nil end
            observe("reload-skipped", "invalid-or-expired-record", nil, nil, nil, now)
            return
        end

        local resumed, reason, baseline = applyEffect(player, now, record.deadline, record.multiplier, data)
        observe(resumed and "resumed" or "reload-skipped", reason or "saved-deadline", nil, nil, nil, now,
            nil, record.deadline, baseline)
        if resumed then notify(player) end
    end

    local function grant(player, grams, options)
        local now = getGameTime():getWorldAgeHours()
        local effect = active[player]
        if effect then updateEffect(player, effect, now, true) end
        if stopped or conflicted[player] then return "skipped", "capacity-unavailable", now end

        effect = active[player]
        local deadline = ProteinEffect.deadline(now, effect and effect.deadline, grams, options)
        if not deadline then return "skipped", "invalid-deadline", now end
        if effect then
            local previous = effect.deadline
            effect.deadline = deadline
            if deadline ~= previous then
                saveDeadline(effect)
                notify(player)
            end
            local outcome = "unchanged"
            if deadline > previous then outcome = "extended" end
            if deadline < previous then outcome = "shortened" end
            return outcome, "active", now, previous, deadline
        end

        local data = dedicated and playerData(player, true) or nil
        if dedicated and not data then return "skipped", "player-mod-data-unavailable", now end
        local applied, reason = applyEffect(player, now, deadline, options.ProteinCapacityMultiplier, data)
        if not applied then return "skipped", reason, now end
        if not dedicated then applied.data = playerData(player, true) end
        saveDeadline(applied)
        notify(player)
        return "applied", "new", now, nil, deadline
    end

    local function asFloat(value)
        -- Calling the float overload with equal endpoints preserves the value after conversion.
        return PZMath.lerp(value, value, 0)
    end

    local function readNutrient(source, getter)
        local ok, value = pcall(function() return source[getter](source) end)
        if ok and ProteinEffect.isFinite(value) then return value end
    end

    local function snapshotNutrient(food, nutrition, getter)
        local item, player = readNutrient(food, getter), readNutrient(nutrition, getter)
        if item and item > 0 and player then return { item = item, player = player } end
    end

    local function snapshot(action, fraction, boundary, proteinEnabled, carbohydrateEnabled)
        local player, food = action.character, action.item
        if not player or not food or not instanceof(food, "Food") or not isEligiblePlayer(player) or player:isDead() then
            return nil, "unsupported-player-or-item"
        end
        if not ProteinEffect.isFinite(fraction) or fraction < 0 or fraction > 1 or
            (fraction == 0 and boundary == "complete") then return nil, "invalid-fraction" end
        local onEat = food:getOnEat()
        if food:haveExtraItems() or food:hasSpices() or (onEat and onEat ~= "") or
            food:getCustomMenuOption() == getText("ContextMenu_Drink") then return nil, "unsupported-food" end

        local inventory = player:getInventory()
        if not inventory:contains(food) then return nil, "item-outside-main-inventory" end
        local hunger = food:getHungChange()
        if ProteinEffect.isFinite(hunger) and hunger < 0 then
            local nutrition = player:getNutrition()
            local protein = proteinEnabled and snapshotNutrient(food, nutrition, "getProteins")
            local carbs = carbohydrateEnabled and snapshotNutrient(food, nutrition, "getCarbohydrates")
            if not protein and not carbs then return nil, "missing-or-ineligible-starting-nutrition" end
            -- Vanilla adjusts the requested fraction against the remaining hunger,
            -- then consumes the rest if less than one hunger point would remain.
            local expectedFull = false
            local baseHunger = food:getBaseHunger()
            if ProteinEffect.isFinite(baseHunger) then
                fraction = asFloat(fraction)
                if baseHunger ~= 0 then
                    local requestedHunger = asFloat(baseHunger * fraction)
                    fraction = asFloat(math.max(0, math.min(1, requestedHunger / hunger)))
                end
                local remainingHunger = asFloat(hunger * asFloat(1 - fraction))
                expectedFull = remainingHunger > asFloat(-0.01)
            end
            return { player = player, food = food, inventory = inventory, hunger = hunger,
                protein = protein, carbs = carbs, burnt = food:isBurnt(), expectedFull = expectedFull }
        end
        return nil, "missing-or-ineligible-starting-nutrition"
    end

    local function consumedNutrient(before, nutrient, getter, name)
        if not nutrient then return nil, "missing-or-ineligible-starting-nutrition" end
        local player, food = before.player, before.food
        if player:isDead() or (dedicated and not isEligiblePlayer(player)) or player:getInventory() ~= before.inventory then
            return nil, "player-or-inventory-changed"
        end
        local playerValue = readNutrient(player:getNutrition(), getter)
        if not playerValue or playerValue <= nutrient.player then return nil, "no-player-" .. name .. "-gain" end
        local gained = playerValue - nutrient.player
        local nutritionScale = before.burnt and 0.2 or 1
        if not before.inventory:contains(food) then
            if not before.expectedFull then return nil, "unexpected-item-removal" end
            return math.min(nutrient.item * nutritionScale, gained), nil, "full"
        end

        local hunger, itemValue = food:getHungChange(), readNutrient(food, getter)
        if not ProteinEffect.isFinite(hunger) or hunger <= before.hunger or hunger >= 0 then return nil, "no-partial-hunger-change" end
        if not itemValue or itemValue < 0 or itemValue >= nutrient.item then
            return nil, "no-item-" .. name .. "-decrease"
        end
        return math.min((nutrient.item - itemValue) * nutritionScale, gained), nil, "partial"
    end

    local function observeEat(action, original, boundary, fraction, ...)
        local options = not stopped and settings()
        local carbohydrateOptions = carbohydrate.settings()
        if dedicated and type(ProteinEffect.observer) == "function" then
            local detail = stopped and "stopped" or not options and "inactive" or
                action.foodEffectsProteinCapacityObserved and "duplicate" or "eligible-for-check"
            observe("boundary-enter", detail, action.item, fraction, nil, nil, nil, nil, nil, nil, boundary)
        end
        if (not options and not carbohydrateOptions) or action.foodEffectsProteinCapacityObserved then return original(action, ...) end
        action.foodEffectsProteinCapacityObserved = true

        local food = action.item
        local sampled, before, skipReason = pcall(snapshot, action, fraction, boundary, options, carbohydrateOptions)
        local result = original(action, ...)
        if carbohydrateOptions and sampled and before and (boundary ~= "complete" or result == true) then
            local measured, grams = pcall(consumedNutrient, before, before.carbs, "getCarbohydrates", "carbohydrate")
            if measured and grams and not pcall(carbohydrate.grant, before.player, grams, carbohydrateOptions) then
                carbohydrate.abort()
            end
        end
        if not options then return result end
        if boundary == "complete" and result ~= true then
            observe("skipped", "vanilla-completion-unsuccessful", food, fraction, nil, nil, nil, nil, nil, nil, boundary)
        elseif not sampled or not before then
            observe("skipped", sampled and skipReason or "snapshot-error", food, fraction, nil, nil, nil, nil, nil, nil, boundary)
        else
            local measured, grams, reason, consumption = pcall(consumedNutrient, before, before.protein, "getProteins", "protein")
            if measured and grams then
                if dedicated then resumeEffect(before.player, getGameTime():getWorldAgeHours()) end
                local outcome, detail, now, previous, deadline = grant(before.player, grams, options)
                observe(outcome, detail, food, fraction, grams, now, previous, deadline, nil, consumption, boundary)
            else
                observe("skipped", measured and reason or "measurement-error", food, fraction, nil, nil, nil, nil, nil, nil, boundary)
            end
        end
        return result
    end

    local function bindEatHooks()
        local action = ISEatFoodAction
        local complete, eat = action.complete, action.eat
        if type(complete) ~= "function" or type(eat) ~= "function" then
            observe("hook-skipped", "missing-eat-method")
            return
        end
        function action:complete()
            return observeEat(self, complete, "complete", self.percentage)
        end

        function action:eat(food, progress)
            -- Vanilla serverStop calls eat once with progress. Match eat's adjustment
            -- for the full-remainder check and let vanilla apply the actual portion.
            local fraction
            if ProteinEffect.isFinite(progress) and ProteinEffect.isFinite(self.percentage) and
                self.percentage > 0 and self.percentage <= 1 then
                fraction = self.percentage * (progress > 0.95 and 1 or progress)
            end
            return observeEat(self, eat, "cancelled", fraction, food, progress)
        end
        if dedicated then observe("hook-bound", settings() and "enabled" or "inactive") end
    end

    if dedicated then
        Events.OnServerStarted.Add(bindEatHooks)
    else
        bindEatHooks()
    end

    Events.OnTick.Add(function()
        if not pcall(carbohydrate.tick) then carbohydrate.abort() end
        local enabled = not stopped and settings() ~= nil
        local now
        local online = dedicated and {}
        if online and enabled then
            now = getGameTime():getWorldAgeHours()
            local players = getOnlinePlayers()
            for index = 0, players:size() - 1 do
                local player = players:get(index)
                if isEligiblePlayer(player) and not player:isDead() then
                    online[player] = true
                    if not known[player] then resumeEffect(player, now) end
                end
            end
        end
        for player, effect in pairs(active) do
            if now == nil then now = getGameTime():getWorldAgeHours() end
            if dedicated and player:isDead() then
                stopEffect(player, "death", now)
            elseif dedicated and enabled and not online[player] then
                stopEffect(player, "disconnect", now, true)
            else
                updateEffect(player, effect, now, enabled and not stopped)
            end
        end
        if online then
            for player in pairs(conflicted) do
                if not online[player] then conflicted[player] = nil end
            end
            known = online
        end
    end)

    if not dedicated then
        Events.OnGameStart.Add(function()
            if not settings() then return end
            local now = getGameTime():getWorldAgeHours()
            for slot = 0, getNumActivePlayers() - 1 do
                resumeEffect(getSpecificPlayer(slot), now)
            end
        end)
    end

    Events.OnPlayerDeath.Add(function(player)
        stopEffect(player, "death")
        if not pcall(carbohydrate.death, player) then carbohydrate.abort() end
    end)
    return getActiveDeadline, carbohydrate.getActiveDeadline
end

return Runtime
