local isFinite = require("FoodEffects/ProteinEffect").isFinite
local Recovery = {}
local recordKey = "FoodEffects_CarbohydrateRecovery"
local maxStep = 1 / 60

local function inRange(value, minimum, maximum)
    return isFinite(value) and value >= minimum and value <= maximum
end

local function playerData(player, create)
    local ok, data = pcall(function()
        if create or player:hasModData() then return player:getModData() end
    end)
    if ok and type(data) == "table" then return data end
end

local function readEndurance(player)
    if player:isSitting() ~= true or player:isPlayerMoving() ~= false or player:isAsleep() ~= false or
        player:isGodMod() ~= false or player:getVehicle() ~= nil then return end
    local stats = player:getStats()
    return stats:get(CharacterStat.ENDURANCE), stats
end

local function observe(event, now, deadline, grams, amount)
    if type(Recovery.observer) == "function" then
        pcall(Recovery.observer, event, now, deadline, grams, amount)
    end
end

function Recovery.start(server, ownsPlayer, publish)
    local active, known, blocked = {}, {}, {}
    local failed = false
    local runtime = {}

    function runtime.settings()
        if failed or isServer() ~= server or (not server and isClient()) or type(SandboxVars) ~= "table" then return end
        local options = SandboxVars.FoodEffects
        if type(options) == "table" and options.ExperimentalCarbohydrateRecovery == true and
            (not server or options.ServerCarbohydrateRecoveryExperiment == true) and
            inRange(options.CarbohydrateEndurancePerHour, 0.10, 1) and
            inRange(options.CarbohydrateMinutesPerGram, 0.10, 5) and
            inRange(options.CarbohydrateDurationCapMinutes, 1, 60) then return options end
    end

    function runtime.getActiveDeadline(player)
        local effect = active[player]
        if effect and runtime.settings() then return effect.deadline end
    end

    local function stop(player, now, reason)
        local effect = active[player]
        if not effect then return end
        active[player] = nil
        effect.data[recordKey] = nil
        observe(reason, now, effect.deadline)
        if publish then publish(player) end
    end

    local function resume(player, now)
        if active[player] or blocked[player] then return end
        local data = playerData(player, false)
        if not data or data[recordKey] == nil then return end
        local record = data[recordKey]
        if type(record) == "table" and record.version ~= 1 then return end
        if type(record) ~= "table" or not inRange(record.rate, 0.10, 1) or
            not inRange(record.deadline, now, now + 1) or record.deadline <= now then
            data[recordKey] = nil
            return
        end
        active[player] = { deadline = record.deadline, rate = record.rate, data = data, lastSeen = now }
        observe("resumed", now, record.deadline)
        if publish then publish(player) end
    end

    function runtime.grant(player, grams, options)
        local now = getGameTime():getWorldAgeHours()
        if not isFinite(now) or now < 0 or not isFinite(grams) or grams <= 0 or blocked[player] then return end
        local effect = active[player]
        if effect and (now >= effect.deadline or now < effect.lastSeen) then
            stop(player, now, now >= effect.deadline and "expired" or "clock-reset")
        elseif not effect then
            resume(player, now)
        end
        effect = active[player]
        local remaining = effect and effect.deadline - now or 0
        local cap = options.CarbohydrateDurationCapMinutes / 60
        local deadline = now + math.min(cap, remaining + grams * (options.CarbohydrateMinutesPerGram / 60))
        local data = effect and effect.data or playerData(player, true)
        if not data or deadline <= now then return end
        if not effect then
            local saved = data[recordKey]
            if type(saved) == "table" and saved.version ~= 1 then return end
            effect = { rate = options.CarbohydrateEndurancePerHour, data = data }
            active[player] = effect
        end
        local changed = effect.deadline ~= deadline
        effect.deadline, effect.lastSeen = deadline, now
        data[recordKey] = { version = 1, deadline = deadline, rate = effect.rate }
        observe("grant", now, deadline, grams)
        if changed and publish then publish(player) end
    end

    local function update(player, effect, now)
        if now >= effect.deadline or now < effect.lastSeen then
            stop(player, now, now >= effect.deadline and "expired" or "clock-reset")
            return
        end
        effect.lastSeen = now
        local ok, endurance, stats = pcall(readEndurance, player)
        if not ok or (stats ~= nil and not inRange(endurance, 0, 1)) then
            stop(player, now, "stat-error")
            blocked[player] = true
            return
        end
        if endurance == nil or endurance >= 1 then
            if effect.seatedAt then observe("recovery-paused", now, effect.deadline) end
            effect.seatedAt = nil
            return
        end
        local previous = effect.seatedAt
        effect.seatedAt = now
        if not previous then
            observe("recovery-started", now, effect.deadline)
            return
        end
        local elapsed = now - previous
        if elapsed <= 0 or elapsed > maxStep then return end
        local amount = math.min(1 - endurance, effect.rate * elapsed)
        local wrote, changed = pcall(function() return stats:add(CharacterStat.ENDURANCE, amount) end)
        if not wrote then
            stop(player, now, "stat-error")
            blocked[player] = true
        elseif changed and not effect.reportedWrite then
            effect.reportedWrite = true
            observe("first-write", now, effect.deadline, nil, amount)
        end
    end

    function runtime.tick()
        if not runtime.settings() then
            for player in pairs(active) do stop(player, nil, "disabled") end
            known = {}
            return
        end
        local now = getGameTime():getWorldAgeHours()
        if not isFinite(now) or now < 0 then
            for _, effect in pairs(active) do effect.seatedAt = nil end
            return
        end
        local present = {}
        local function visit(player)
            if not player or not ownsPlayer(player) then return end
            present[player] = true
            if player:isDead() ~= false then
                stop(player, now, "death")
                return
            end
            if not known[player] then resume(player, now) end
            if active[player] then update(player, active[player], now) end
        end
        if server then
            local players = getOnlinePlayers()
            for index = 0, players:size() - 1 do visit(players:get(index)) end
        else
            for slot = 0, getNumActivePlayers() - 1 do visit(getSpecificPlayer(slot)) end
        end
        for player in pairs(active) do
            if not present[player] then active[player] = nil end
        end
        for player in pairs(blocked) do
            if not present[player] then blocked[player] = nil end
        end
        known = present
    end

    function runtime.death(player)
        if active[player] then
            stop(player, nil, "death")
        elseif runtime.settings() then
            local data = playerData(player, false)
            if data and type(data[recordKey]) == "table" and data[recordKey].version == 1 then
                data[recordKey] = nil
            end
        end
    end

    function runtime.abort()
        failed = true
        for player in pairs(active) do stop(player, nil, "runtime-error") end
        print("[FoodEffects] Carbohydrate recovery stopped after a runtime error. Disable the experiment before another run.")
    end

    return runtime
end

return Recovery
