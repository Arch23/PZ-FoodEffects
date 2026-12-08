require "FoodEffectsDiagnostics/Config"
if FoodEffectsDiagnosticsConfig.enduranceRecoveryTrace ~= true then return end

require "FoodEffectsDiagnostics/Diagnostics"
local D = FoodEffectsDiagnostics
local server = isServer()
if server or not isClient() then
    local loaded, recovery = pcall(require, "FoodEffects/CarbohydrateRecovery")
    if loaded and type(recovery) == "table" then
        recovery.observer = function(event, now, deadline, grams, amount)
            D.log("experiment=carbohydrate-recovery event=" .. event .. " worldHours=" .. tostring(now) ..
                " deadline=" .. tostring(deadline) .. " carbohydrateGrams=" .. tostring(grams) ..
                " increment=" .. tostring(amount))
        end
    end
end
local observations = {}
local playerCount = 0
local lastSample
local intervalMs = 1000
local restSampleLimit = 10

local function sample(player, present)
    if not player or D.call(player, "isDead") ~= false then return end
    present[player] = true
    local state = observations[player]
    if not state then
        playerCount = playerCount + 1
        state = { label = playerCount, restingSamples = 0 }
        observations[player] = state
    end

    local sitting = D.call(player, "isSitting")
    local resting = D.call(player, "isResting")
    local asleep = D.call(player, "isAsleep")
    local moving = D.call(player, "isPlayerMoving")
    local postureChanged = not state.sampled or state.sitting ~= sitting or
        state.resting ~= resting or state.asleep ~= asleep
    local recovering = (sitting == true or resting == true) and asleep == false
    if not recovering then state.restingSamples = 0 end
    if not postureChanged and (not recovering or state.restingSamples >= restSampleLimit) then return end

    state.sampled = true
    state.sitting, state.resting, state.asleep = sitting, resting, asleep
    if recovering then state.restingSamples = state.restingSamples + 1 end
    local function readStat(stat)
        local ok, value = pcall(function() return player:getStats():get(stat) end)
        if ok then return value end
    end
    D.log("experiment=endurance-recovery phase=" .. (postureChanged and "posture" or "sample") ..
        " samplePlayer=" .. state.label .. " worldHours=" .. tostring(D.worldAgeHours()) ..
        " endurance=" .. tostring(readStat(CharacterStat.ENDURANCE)) ..
        " fatigue=" .. tostring(readStat(CharacterStat.FATIGUE)) .. " sitting=" .. tostring(sitting) ..
        " resting=" .. tostring(resting) .. " asleep=" .. tostring(asleep) .. " moving=" .. tostring(moving) ..
        " godMode=" .. tostring(D.call(player, "isGodMod")))
end

local function tick()
    local now = getTimestampMs()
    if lastSample and now >= lastSample and now - lastSample < intervalMs then return end
    lastSample = now
    local present = {}
    if server then
        local players = getOnlinePlayers()
        for index = 0, players:size() - 1 do sample(players:get(index), present) end
    else
        for index = 0, getNumActivePlayers() - 1 do sample(getSpecificPlayer(index), present) end
    end
    for player in pairs(observations) do
        if not present[player] then observations[player] = nil end
    end
end

Events.OnTick.Add(tick)
if not server then
    Events.OnDisconnect.Add(function()
        observations, lastSample = {}, nil
    end)
end
