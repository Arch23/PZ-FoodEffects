-- From the repository root: lua tests/protein_capacity.lua
local loadFile = dofile
local luaRoot = "FoodEffects/42/media/lua/"
local effect = loadFile(luaRoot .. "shared/FoodEffects/ProteinEffect.lua")
local options = {
    ExperimentalProteinCapacity = true,
    ProteinMinutesPerGram = 1,
    ProteinDurationCapMinutes = 15,
    ProteinCapacityMultiplier = 1.25,
}

local function near(actual, expected)
    assert(math.abs(actual - expected) < 0.0000001, tostring(actual) .. " ~= " .. tostring(expected))
end

assert(effect.settings(nil) == nil)
assert(effect.settings({ ExperimentalProteinCapacity = false }) == nil)
assert(effect.settings({ ExperimentalProteinCapacity = true }) == nil)
assert(effect.settings(options) == options)
near(effect.deadline(1, nil, 6, options), 1.1)
near(effect.deadline(1, 1.1, 12, options), 1.25)
near(effect.deadline(2, 1.25, 6, options), 2.1)
assert(effect.deadline(1, nil, 0, options) == nil)
assert(effect.deadline(1, nil, math.huge, options) == nil)
assert(effect.deadline(-1, nil, 5, options) == nil)

local clients, servers, now, completed = false, false, 1, 0
local function float32(value)
    if value == 0 then return 0 end
    local magnitude = math.abs(value)
    local step = 2 ^ (math.floor(math.log(magnitude) / math.log(2)) - 23)
    local scaled = magnitude / step
    local rounded = math.floor(scaled)
    local remainder = scaled - rounded
    if remainder > 0.5 or (remainder == 0.5 and rounded % 2 == 1) then rounded = rounded + 1 end
    return (value < 0 and -1 or 1) * rounded * step
end

PZMath = { lerp = function(src, dest, alpha)
    assert(src == dest and alpha == 0)
    return float32(src)
end }

local function consume(action, fraction)
    local food, player = action.item, action.character
    fraction = action.actualFraction or fraction
    local consumed = food.protein * fraction
    player.protein = player.protein + (food.burnt and consumed / 5 or consumed)
    if player.proteinLimit then player.protein = math.min(player.protein, player.proteinLimit) end
    food.protein = food.protein - consumed
    local carbs = food.carbs * fraction
    player.carbs = player.carbs + (food.burnt and carbs / 5 or carbs)
    food.carbs = food.carbs - carbs
    food.hunger = float32(food.hunger * float32(1 - fraction))
    if fraction == 1 then player.food = nil end
end

local function baseComplete(action)
    completed = completed + 1
    consume(action, action.percentage)
    return true
end

local function baseEat(action, food, progress)
    assert(food == action.item)
    consume(action, action.percentage * (progress > 0.95 and 1 or progress))
end

function isClient() return clients end
function isServer() return servers end
function instanceof(item, class) return item.kind == class end
function getText(key) return key end
function getGameTime() return { getWorldAgeHours = function() return now end } end
function require(name)
    if name == "FoodEffects/ProteinEffect" then return effect end
    if name == "FoodEffects/ProteinCapacityRuntime" or name == "FoodEffects/CarbohydrateRecovery" then
        return loadFile(luaRoot .. "shared/" .. name .. ".lua")
    end
    assert(name == "TimedActions/ISEatFoodAction")
end

ISEatFoodAction = { complete = baseComplete, eat = baseEat }
function ISEatFoodAction:serverStop()
    if math.abs(self.item.hunger * 100) > 1 and self.character:getInventory():contains(self.item) then
        self:eat(self.item, self.progress)
    end
end
local adapter = luaRoot .. "client/FoodEffects_ProteinCapacity.lua"
clients = true
loadFile(adapter)
assert(ISEatFoodAction.complete == baseComplete and ISEatFoodAction.eat == baseEat)
clients, servers = false, true
loadFile(adapter)
assert(ISEatFoodAction.complete == baseComplete and ISEatFoodAction.eat == baseEat)
servers = false

local tick, death, gameStart, localPlayers
function getNumActivePlayers() return #localPlayers end
function getSpecificPlayer(slot) return localPlayers[slot + 1] end
Events = {
    OnTick = { Add = function(callback) tick = callback end },
    OnPlayerDeath = { Add = function(callback) death = callback end },
    OnGameStart = { Add = function(callback) gameStart = callback end },
}
loadFile(adapter)

local traces = {}
local diagnosticRoot = "FoodEffectsDiagnostics/42/media/lua/"
local previousRequire = require
local previousPrint = print
function require(name)
    if name == "FoodEffectsDiagnostics/Config" then return end
    if name == "FoodEffectsDiagnostics/Diagnostics" then
        return loadFile(diagnosticRoot .. "shared/" .. name .. ".lua")
    end
    return previousRequire(name)
end
function print(message) traces[#traces + 1] = message end
local observerFile = diagnosticRoot .. "shared/FoodEffectsDiagnostics_ProteinCapacity.lua"
FoodEffectsDiagnosticsConfig = { proteinCapacityTrace = false }
loadFile(observerFile)
assert(effect.observer == nil and #traces == 0)
FoodEffectsDiagnosticsConfig.proteinCapacityTrace = true
loadFile(observerFile)
assert(type(effect.observer) == "function")
assert(traces[#traces]:find("outcome=listening", 1, true) ~= nil)

local function lastTraceContains(expected)
    assert(traces[#traces]:find(expected, 1, true) ~= nil, traces[#traces])
end

local function newFood()
    return {
        hunger = -0.2, protein = 24, carbs = 20, kind = "Food",
        getHungChange = function(self) return self.hunger end,
        getBaseHunger = function(self) return self.baseHunger or -0.2 end,
        getFullType = function() return "Base.TestFood" end,
        getProteins = function(self) return self.protein end,
        getCarbohydrates = function(self) return self.carbs end,
        haveExtraItems = function(self) return self.extra == true end,
        hasSpices = function(self) return self.spiced == true end,
        getOnEat = function(self) return self.onEat end,
        getCustomMenuOption = function(self) return self.customMenu end,
        isBurnt = function(self) return self.burnt == true end,
    }
end

local function newPlayer()
    local player = {
        scalar = 1, protein = 0, carbs = 0, writes = 0, food = newFood(),
        isLocalPlayer = function() return true end,
        getOnlineID = function(self) return self.onlineId end,
        isDead = function() return false end,
        hasModData = function(self) return self.data ~= nil end,
        getModData = function(self) self.data = self.data or {}; return self.data end,
        getNutrition = function(self) return self end,
        getProteins = function(self) return self.protein end,
        getCarbohydrates = function(self) return self.carbs end,
        getMaxWeightDelta = function(self) return self.scalar end,
        setMaxWeightDelta = function(self, value)
            if self.beforeWrite then self.beforeWrite(value) end
            self.writes = self.writes + 1
            if not (self.rejectRestore and value == 1) then self.scalar = value end
        end,
        getInventory = function(self) return self.inventory end,
    }
    player.inventory = { contains = function(_, item) return item == player.food end }
    return player
end

local function portion(player, fraction, actualFraction)
    return setmetatable({
        character = player, item = player.food, percentage = fraction or 0.25, actualFraction = actualFraction,
    }, { __index = ISEatFoodAction })
end

local player = newPlayer()
ISEatFoodAction.complete(portion(player))
assert(player.scalar == 1 and completed == 1)
SandboxVars = true
ISEatFoodAction.complete(portion(newPlayer()))
assert(completed == 2)
SandboxVars = { FoodEffects = options }
local action = portion(player)
ISEatFoodAction.complete(action)
ISEatFoodAction.complete(action)
assert(player.scalar == 1.25 and player.writes == 1 and completed == 4)
lastTraceContains("outcome=applied reason=new item=Base.TestFood fraction=0.25 proteinGrams=4.5")
now = 1.07
tick()
assert(player.scalar == 1.25)
now = 1.09
tick()
assert(player.scalar == 1 and player.writes == 2) -- 4.5 g from the original qualifying completion
lastTraceContains("outcome=restored reason=expired")

player = newPlayer()
now = 1.5
ISEatFoodAction.complete(portion(player))
ISEatFoodAction.complete(portion(player))
assert(player.scalar == 1.25 and player.writes == 1)
lastTraceContains("outcome=extended")
lastTraceContains("previousMinutes=6 remainingMinutes=10.5")
death(player)

player = newPlayer()
local cancelled = portion(player, 0.5)
cancelled.progress = 0.25
cancelled:serverStop()
near(player.protein, 3)
near(effect.getActiveDeadline(player), now + 3 / 60)
lastTraceContains("fraction=0.125 proteinGrams=3")
lastTraceContains("consumption=partial boundary=cancelled")
cancelled:serverStop()
near(player.protein, 5.625)
near(effect.getActiveDeadline(player), now + 3 / 60)
ISEatFoodAction.complete(cancelled)
near(effect.getActiveDeadline(player), now + 3 / 60)
local beforeNextBite = player.protein
ISEatFoodAction.complete(portion(player))
near(effect.getActiveDeadline(player), now + (3 + player.protein - beforeNextBite) / 60)
assert(player.writes == 1)
death(player)

player = newPlayer()
cancelled = portion(player)
cancelled.progress = 0
cancelled:serverStop()
assert(player.protein == 0 and player.writes == 0 and effect.getActiveDeadline(player) == nil)
lastTraceContains("reason=no-player-protein-gain")

player = newPlayer()
player.food.hunger = -0.01
cancelled = portion(player)
cancelled.progress = 0.5
local previousTraceCount = #traces
cancelled:serverStop()
assert(#traces == previousTraceCount and player.writes == 0)

player = newPlayer()
player.food.hunger, player.food.baseHunger, player.food.protein = -0.012, -0.012, 3
cancelled = portion(player, 0.9, 1)
cancelled.progress = 0.96
cancelled:serverStop()
assert(player.food == nil and player.writes == 1)
lastTraceContains("fraction=0.9 proteinGrams=3")
lastTraceContains("consumption=full boundary=cancelled")
death(player)

player = newPlayer()
now = 2
options.ProteinMinutesPerGram = 2
options.ProteinDurationCapMinutes = 10
options.ProteinCapacityMultiplier = 1.30
ISEatFoodAction.complete(portion(player))
ISEatFoodAction.complete(portion(player))
assert(player.scalar == 1.30 and player.writes == 1)
lastTraceContains("outcome=unchanged")
now = 2.16
tick()
assert(player.scalar == 1.30)
now = 2.17
tick()
assert(player.scalar == 1 and player.writes == 2)

options.ProteinMinutesPerGram = 1
options.ProteinDurationCapMinutes = 15
options.ProteinCapacityMultiplier = 1.25
local function staysInactive(change, fraction, actualFraction)
    local candidate = newPlayer()
    if change then change(candidate) end
    ISEatFoodAction.complete(portion(candidate, fraction, actualFraction))
    assert(candidate.writes == 0)
end
staysInactive(nil, 0.25, 1) -- The item disappeared even though vanilla's fraction calculation predicted survival.
lastTraceContains("outcome=skipped reason=unexpected-item-removal")
staysInactive(function(candidate)
    -- Float32 -0.02 cut in half is exactly the Java float cutoff, not above it.
    candidate.food.hunger, candidate.food.baseHunger = float32(-0.02), float32(-0.02)
end, 0.5, 1)
lastTraceContains("outcome=skipped reason=unexpected-item-removal")
staysInactive(function(candidate) candidate.proteinLimit = 0 end, 1)
lastTraceContains("outcome=skipped reason=no-player-protein-gain")
staysInactive(function(candidate) candidate.food.extra = true end)
staysInactive(function(candidate) candidate.food.spiced = true end)
staysInactive(function(candidate) candidate.food.customMenu = "ContextMenu_Drink" end)
staysInactive(function(candidate) candidate.food.onEat = "CustomCallback" end)
staysInactive(function(candidate) candidate.scalar = 1.1 end)
options.ProteinCapacityMultiplier = 2
staysInactive()
options.ProteinCapacityMultiplier = 1.25

player = newPlayer()
local whole = portion(player, 1)
ISEatFoodAction.complete(whole)
assert(player.scalar == 1.25 and player.writes == 1 and player.food == nil)
lastTraceContains("fraction=1 proteinGrams=24")
lastTraceContains("consumption=full")
local traceCount = #traces
ISEatFoodAction.complete(whole)
assert(player.writes == 1 and #traces == traceCount)
death(player)

player = newPlayer()
ISEatFoodAction.complete(portion(player))
ISEatFoodAction.complete(portion(player, 1))
assert(player.scalar == 1.25 and player.writes == 1 and player.food == nil)
lastTraceContains("outcome=extended")
lastTraceContains("fraction=1 proteinGrams=18")
lastTraceContains("consumption=full")
death(player)

player = newPlayer()
player.food.hunger, player.food.baseHunger, player.food.protein = -0.012, -0.012, 3
ISEatFoodAction.complete(portion(player, 0.25, 1))
assert(player.scalar == 1.25 and player.food == nil)
lastTraceContains("fraction=0.25 proteinGrams=3")
lastTraceContains("consumption=full")
death(player)

player = newPlayer()
player.food.hunger, player.food.baseHunger = float32(-0.02), float32(-0.02)
player.food.protein = 6.9
ISEatFoodAction.complete(portion(player))
assert(player.food ~= nil)
lastTraceContains("consumption=partial")
ISEatFoodAction.complete(portion(player, 0.25, 1))
assert(player.scalar == 1.25 and player.writes == 1 and player.food == nil)
lastTraceContains("fraction=0.25 proteinGrams=5.175")
lastTraceContains("consumption=full")
death(player)

player = newPlayer()
player.food.burnt = true
ISEatFoodAction.complete(portion(player, 1))
lastTraceContains("fraction=1 proteinGrams=4.8")
death(player)

player = newPlayer()
player.protein, player.proteinLimit = 999, 1000
ISEatFoodAction.complete(portion(player, 1))
lastTraceContains("fraction=1 proteinGrams=1 worldHours=")
death(player)

player = newPlayer()
player.food.burnt = true
now = 3
ISEatFoodAction.complete(portion(player))
now = 3.019
tick()
assert(player.scalar == 1.25)
now = 3.021
tick()
assert(player.scalar == 1)

player = newPlayer()
ISEatFoodAction.complete(portion(player))
player.scalar = 1.1
tick()
ISEatFoodAction.complete(portion(player))
assert(player.scalar == 1.1 and player.writes == 1)

player = newPlayer()
ISEatFoodAction.complete(portion(player))
options.ExperimentalProteinCapacity = false
assert(effect.getActiveDeadline(player) == nil)
tick()
assert(player.scalar == 1)
options.ExperimentalProteinCapacity = true
ISEatFoodAction.complete(portion(player))
death(player)
assert(player.scalar == 1)

local recordKey = "FoodEffects_ProteinCapacity"
player = newPlayer()
now = 4
ISEatFoodAction.complete(portion(player))
ISEatFoodAction.complete(portion(player))
local savedRecord = player.data[recordKey]
assert(savedRecord.version == 1 and savedRecord.multiplier == 1.25)
near(savedRecord.deadline, 4.175)
near(effect.getActiveDeadline(player), savedRecord.deadline)

-- Recreate the adapter and character as on a load, keeping only player mod-data.
ISEatFoodAction.complete = baseComplete
ISEatFoodAction.eat = baseEat
loadFile(adapter)
local reloaded = newPlayer()
reloaded.data = { [recordKey] = savedRecord, anotherMod = "retained" }
reloaded.beforeWrite = function(value)
    if value == 1.25 then
        lastTraceContains("outcome=reload-baseline reason=record-present")
        lastTraceContains("baselineScalar=1")
    end
end
local unsupported = newPlayer()
unsupported.scalar = 1.25
unsupported.data = { [recordKey] = savedRecord }
local malformed = newPlayer()
malformed.data = { [recordKey] = { version = 2, deadline = savedRecord.deadline, multiplier = 1.25 } }
local farFuture = newPlayer()
farFuture.data = { [recordKey] = { version = 1, deadline = 6, multiplier = 1.25 } }
local empty = newPlayer()
now = 4.05
localPlayers = { reloaded, unsupported, malformed, farFuture, empty }
options.ExperimentalProteinCapacity = false
gameStart()
assert(reloaded.writes == 0)
options.ExperimentalProteinCapacity = true
options.ProteinCapacityMultiplier = 1.30
gameStart()
assert(reloaded.scalar == 1.25 and reloaded.writes == 1)
near(effect.getActiveDeadline(reloaded), savedRecord.deadline)
assert(unsupported.scalar == 1.25 and unsupported.writes == 0)
assert(malformed.writes == 0 and farFuture.writes == 0 and empty.data == nil)
gameStart()
assert(reloaded.writes == 1)
now = 4.17
tick()
assert(reloaded.scalar == 1.25)
now = 4.18
tick()
assert(reloaded.scalar == 1 and reloaded.writes == 2)
assert(effect.getActiveDeadline(reloaded) == nil)
assert(reloaded.data[recordKey] == nil and reloaded.data.anotherMod == "retained")

local afterExpiry = newPlayer()
afterExpiry.data = { [recordKey] = savedRecord }
localPlayers = { afterExpiry }
gameStart()
assert(afterExpiry.scalar == 1 and afterExpiry.writes == 0)
lastTraceContains("outcome=reload-skipped reason=invalid-or-expired-record")

options.ProteinCapacityMultiplier = 1.25
player = newPlayer()
ISEatFoodAction.complete(portion(player))
player.rejectRestore = true
now = now + 0.25
tick()
staysInactive() -- Failed restoration halts the active session.

local serverAdapter = luaRoot .. "server/FoodEffects_ProteinCapacityServer.lua"
local serverCommand, serverStarted
local packets = {}
local online = {}
function getOnlinePlayers()
    return {
        size = function() return #online end,
        get = function(_, index) return online[index + 1] end,
    }
end
function getPlayerByOnlineID(id)
    for _, candidate in ipairs(online) do
        if candidate.onlineId == id then return candidate end
    end
end
function sendServerCommand(target, module, command, state)
    assert(module == "FoodEffects" and command == "proteinCapacityState")
    assert(state.onlineId == target.onlineId)
    packets[#packets + 1] = { target = target, state = state }
end
Events.OnClientCommand = { Add = function(handler) serverCommand = handler end }
Events.OnServerStarted = { Add = function(handler) serverStarted = handler end }
ISEatFoodAction.complete, ISEatFoodAction.eat = baseComplete, baseEat
servers = true
loadFile(observerFile)
lastTraceContains("outcome=listening")
loadFile(serverAdapter)
assert(ISEatFoodAction.complete == baseComplete and ISEatFoodAction.eat == baseEat)
-- The runtime binds to the final action class after server bootstrap.
ISEatFoodAction = { complete = baseComplete, eat = baseEat, serverStop = ISEatFoodAction.serverStop }
serverStarted()
lastTraceContains("outcome=hook-bound reason=inactive")
local eater, idle = newPlayer(), newPlayer()
eater.onlineId, idle.onlineId = 1, 2
online = { eater, idle }
now = 10
ISEatFoodAction.complete(portion(eater))
lastTraceContains("outcome=boundary-enter reason=inactive")
tick()
assert(eater.writes == 0 and #packets == 0)
options.DedicatedProteinCapacityExperiment = true
local eatAction = portion(eater)
ISEatFoodAction.complete(eatAction)
local firstDeadline = packets[#packets].state.deadline
assert(#packets == 1 and packets[1].target == eater)
assert(eater.scalar == 1.25 and idle.scalar == 1 and idle.writes == 0)
ISEatFoodAction.complete(eatAction)
assert(#packets == 1 and eater.writes == 1)
lastTraceContains("outcome=boundary-enter reason=duplicate")
local cancelledAction = portion(eater)
cancelledAction.progress = 0.5
cancelledAction:serverStop()
local saved = eater.data[recordKey]
assert(#packets == 2 and saved.deadline > firstDeadline and eater.writes == 1)
serverCommand("FoodEffects", "requestProteinCapacityState", idle, { request = 1, onlineId = eater.onlineId })
assert(packets[3].target == idle and packets[3].state.deadline == nil and packets[3].state.request == 1 and idle.writes == 0)

tick()
online = { idle }
tick()
assert(eater.scalar == 1 and eater.data[recordKey] == saved)
local rejoined = newPlayer()
rejoined.onlineId, rejoined.data = 3, eater.data
online = { idle, rejoined }
now = (now + saved.deadline) / 2
tick()
assert(rejoined.scalar == 1.25 and packets[#packets].state.deadline == saved.deadline)
now = saved.deadline
tick()
assert(rejoined.scalar == 1 and rejoined.data[recordKey] == nil)
assert(packets[#packets].target == rejoined and packets[#packets].state.deadline == nil and idle.writes == 0)

local expired = newPlayer()
expired.onlineId, expired.data = 4, { [recordKey] = saved }
online = { idle, expired }
tick()
assert(expired.scalar == 1 and expired.writes == 0 and expired.data[recordKey] == nil)
local unrecognized = newPlayer()
unrecognized.onlineId = idle.onlineId
ISEatFoodAction.complete(portion(unrecognized))
assert(unrecognized.writes == 0)

local noData = newPlayer()
noData.onlineId, noData.getModData = 5, function() return nil end
online = { idle, noData }
ISEatFoodAction.complete(portion(noData))
assert(noData.writes == 0)

local full = newPlayer()
full.onlineId = 6
online = { idle, full }
ISEatFoodAction.complete(portion(full, 1))
assert(full.food == nil and full.scalar == 1.25 and full.writes == 1)
local restartRecord = full.data[recordKey]
ISEatFoodAction.complete, ISEatFoodAction.eat = baseComplete, baseEat
loadFile(serverAdapter)
serverStarted()
local restarted = newPlayer()
restarted.onlineId, restarted.data = 6, { [recordKey] = restartRecord }
online = { idle, restarted }
now = now + 0.05
tick()
assert(restarted.scalar == 1.25 and packets[#packets].state.deadline == restartRecord.deadline)
options.ExperimentalProteinCapacity = false
tick()
assert(restarted.scalar == 1 and restarted.data[recordKey] == nil and idle.writes == 0)

ISEatFoodAction.complete, ISEatFoodAction.eat = baseComplete, baseEat
local traceStart = #traces
local consumptionTrace = diagnosticRoot .. "shared/FoodEffectsDiagnostics/Consumption.lua"
loadFile(consumptionTrace)
local foodHooks = 0
for index = traceStart + 1, #traces do
    if traces[index]:find("wrapper hook=", 1, true) then
        assert(traces[index]:find("hook=ISEatFoodAction", 1, true))
        foodHooks = foodHooks + 1
    end
end
assert(foodHooks == 3)
ISEatFoodAction.complete(portion(newPlayer()))
lastTraceContains("hook=ISEatFoodAction.complete")

local capacitySamples = diagnosticRoot .. "shared/FoodEffectsDiagnostics_CapacitySamples.lua"
local realMs = 0
function getTimestampMs() return realMs end
local sampled = newPlayer()
sampled.godMode, sampled.effective = false, 12
function sampled:getMaxWeight() return self.effective end
function sampled:isGodMod() return self.godMode end
online = { sampled }
local writesBefore = sampled.writes
loadFile(capacitySamples)
tick()
lastTraceContains("phase=initial")
lastTraceContains("scalar=1 effective=12 godMode=false")
sampled.scalar = 1.25
realMs = 500
tick()
lastTraceContains("phase=change")
lastTraceContains("scalar=1.25 effective=12")
realMs = 3500
tick()
lastTraceContains("phase=settled")
sampled.effective = 15
realMs = 4000
tick()
lastTraceContains("scalar=1.25 effective=15")
assert(sampled.writes == writesBefore)

local disconnectSamples
Events.OnTickEvenPaused = { Add = function(callback) tick = callback end }
Events.OnDisconnect = { Add = function(callback) disconnectSamples = callback end }
servers, clients = false, true
localPlayers = { sampled }
local deadline = now + 0.25
function effect.getActiveDeadline() return deadline end
loadFile(capacitySamples)
tick()
lastTraceContains("deadline=" .. tostring(deadline))
deadline = now
realMs = 4500
tick()
lastTraceContains("deadline=nil")
disconnectSamples()
tick()
lastTraceContains("phase=initial")

print = previousPrint
print("FoodEffects protein capacity tests passed")

local recoveryOptions = {
    ExperimentalCarbohydrateRecovery = true,
    CarbohydrateEndurancePerHour = 0.50,
    CarbohydrateMinutesPerGram = 1,
    CarbohydrateDurationCapMinutes = 15,
}
local carbKey = "FoodEffects_CarbohydrateRecovery"
CharacterStat = { ENDURANCE = "endurance" }
local function recoveryPlayer()
    local subject = newPlayer()
    subject.food.protein = 0
    subject.endurance = 0.5
    function subject:isSitting() return self.seated == true end
    function subject:isPlayerMoving() return self.moving == true end
    function subject:isAsleep() return self.sleeping == true end
    function subject:isGodMod() return self.god == true end
    function subject:getVehicle() return self.vehicle end
    function subject:getStats() return self end
    function subject:get(stat)
        assert(stat == CharacterStat.ENDURANCE)
        return self.endurance
    end
    function subject:add(stat, amount)
        assert(stat == CharacterStat.ENDURANCE and amount > 0)
        if self.failWrite then error("mock write failure") end
        self.endurance = self.endurance + amount
        return true
    end
    return subject
end

local function elapse(hours)
    now = now + hours
    tick()
end

clients, servers = false, false
ISEatFoodAction.complete, ISEatFoodAction.eat = baseComplete, baseEat
SandboxVars = { FoodEffects = recoveryOptions }
loadFile(adapter)
local eater = recoveryPlayer()
localPlayers = { eater }
now = 10
recoveryOptions.CarbohydrateMinutesPerGram = math.huge
assert(ISEatFoodAction.complete(portion(eater)) == true and eater.data == nil)
recoveryOptions.CarbohydrateMinutesPerGram = 1
eater.food = newFood()
eater.food.protein = 0
local firstBite = portion(eater)
assert(ISEatFoodAction.complete(firstBite) == true)
near(eater.data[carbKey].deadline, 10 + 5 / 60)
ISEatFoodAction.complete(firstBite)
near(eater.data[carbKey].deadline, 10 + 5 / 60)
assert(eater.scalar == 1)
tick()
elapse(0.01)
near(eater.endurance, 0.5)
eater.seated = true
elapse(0.01)
elapse(0.01)
near(eater.endurance, 0.505)
eater.moving = true
elapse(0.01)
eater.moving = false
elapse(0.01)
near(eater.endurance, 0.505)
eater.food = newFood()
recoveryOptions.CarbohydrateEndurancePerHour = 1
assert(ISEatFoodAction.complete(portion(eater, 1)) == true)
near(eater.data[carbKey].deadline, now + 15 / 60)
assert(eater.data[carbKey].rate == 0.5 and eater.food == nil)
elapse(0.01)
near(eater.endurance, 0.51)
elapse(0.02)
near(eater.endurance, 0.51)
eater.endurance = 0.999
elapse(0.01)
near(eater.endurance, 1)
elapse(0.01)
near(eater.endurance, 1)
eater.endurance = 0.5
elapse(0.01)
near(eater.endurance, 0.5)
local savedCarbs = eater.data[carbKey]
local reloaded = recoveryPlayer()
reloaded.seated, reloaded.data = true, { [carbKey] = savedCarbs }
localPlayers = { reloaded }
elapse(0.01)
near(reloaded.endurance, 0.5)
elapse(0.01)
near(reloaded.endurance, 0.505)
now = savedCarbs.deadline
tick()
assert(reloaded.data[carbKey] == nil)
near(reloaded.endurance, 0.505)

local interrupted = recoveryPlayer()
localPlayers = { interrupted }
interrupted.food.burnt = true
local interruptedBite = portion(interrupted, 0.5)
interruptedBite:eat(interrupted.food, 0)
assert(interrupted.data == nil)
portion(interrupted, 0.5):eat(interrupted.food, 0.5)
near(interrupted.data[carbKey].deadline, now + 1 / 60)
interrupted.seated, interrupted.failWrite = true, true
tick()
elapse(0.005)
assert(interrupted.data[carbKey] == nil)
near(interrupted.endurance, 0.5)

ISEatFoodAction.complete, ISEatFoodAction.eat = baseComplete, baseEat
servers, clients = true, false
local host, guest = recoveryPlayer(), recoveryPlayer()
host.onlineId, guest.onlineId = 15, 16
host.seated, guest.seated = true, true
online = { host, guest }
loadFile(serverAdapter)
serverStarted()
assert(ISEatFoodAction.complete(portion(host)) == true and host.data == nil)
host.food = newFood()
host.food.protein = 0
recoveryOptions.ServerCarbohydrateRecoveryExperiment = true
ISEatFoodAction.complete(portion(host))
assert(packets[#packets].target == host and packets[#packets].state.deadline == nil)
near(packets[#packets].state.carbohydrateDeadline, host.data[carbKey].deadline)
tick()
elapse(0.01)
near(host.endurance, 0.51)
near(guest.endurance, 0.5)
local savedHost = host.data[carbKey]
online = { guest }
elapse(0.01)
online = { host, guest }
elapse(0.01)
assert(host.data[carbKey] == savedHost)
assert(packets[#packets].target == host and packets[#packets].state.carbohydrateDeadline == savedHost.deadline)
near(host.endurance, 0.51)
elapse(0.01)
near(host.endurance, 0.52)
local future = recoveryPlayer()
local futureRecord = { version = 2, deadline = now + 0.05, rate = 0.5 }
future.onlineId, future.seated, future.data = 17, true, { [carbKey] = futureRecord }
online = { host, guest, future }
tick()
assert(future.data[carbKey] == futureRecord)
ISEatFoodAction.complete(portion(future))
assert(future.data[carbKey] == futureRecord)
near(future.endurance, 0.5)

recoveryOptions.ServerCarbohydrateRecoveryExperiment = false
elapse(0.01)
assert(host.data[carbKey] == nil)
assert(packets[#packets].target == host and packets[#packets].state.carbohydrateDeadline == nil)
near(host.endurance, 0.52)

local dormant = recoveryPlayer()
local dormantRecord = { version = 1, deadline = now + 0.1, rate = 0.5 }
dormant.onlineId, dormant.seated, dormant.data = 18, true, { [carbKey] = dormantRecord }
online = { dormant }
elapse(0.01)
assert(dormant.data[carbKey] == dormantRecord)
near(dormant.endurance, 0.5)
recoveryOptions.ServerCarbohydrateRecoveryExperiment = true
elapse(0.01)
near(dormant.endurance, 0.5)
elapse(0.01)
near(dormant.endurance, 0.505)
death(dormant)
assert(dormant.data[carbKey] == nil)

recoveryOptions.ExperimentalCarbohydrateRecovery = false
local optedOut = recoveryPlayer()
optedOut.onlineId = 19
online = { optedOut }
assert(ISEatFoodAction.complete(portion(optedOut)) == true and optedOut.data == nil)
recoveryOptions.ExperimentalCarbohydrateRecovery = true

recoveryOptions.ExperimentalProteinCapacity = true
recoveryOptions.DedicatedProteinCapacityExperiment = true
recoveryOptions.ProteinMinutesPerGram = 1
recoveryOptions.ProteinDurationCapMinutes = 15
recoveryOptions.ProteinCapacityMultiplier = 1.25
local both = recoveryPlayer()
both.onlineId, both.food.protein = 20, 24
online = { both }
ISEatFoodAction.complete(portion(both))
local bothState = packets[#packets].state
assert(packets[#packets].target == both and both.scalar == 1.25)
near(bothState.deadline, now + 6 / 60)
near(bothState.carbohydrateDeadline, now + 5 / 60)
serverCommand("FoodEffects", "requestProteinCapacityState", both, { request = 33 })
assert(packets[#packets].target == both and packets[#packets].state.request == 33)
assert(packets[#packets].state.deadline == bothState.deadline and
    packets[#packets].state.carbohydrateDeadline == bothState.carbohydrateDeadline)
now = bothState.carbohydrateDeadline
tick()
assert(packets[#packets].state.deadline == bothState.deadline and packets[#packets].state.carbohydrateDeadline == nil)
now = bothState.deadline
tick()
assert(packets[#packets].state.deadline == nil and packets[#packets].state.carbohydrateDeadline == nil)

clients, servers = true, false
local clientOnly = recoveryPlayer()
assert(ISEatFoodAction.complete(portion(clientOnly)) == true and clientOnly.data == nil)
print("FoodEffects carbohydrate recovery tests passed")
return true
