require "FoodEffectsDiagnostics/Config"
if FoodEffectsDiagnosticsConfig.proteinCapacityTrace ~= true then return end

require "FoodEffectsDiagnostics/Diagnostics"
local D = FoodEffectsDiagnostics
local loaded, Effect = pcall(require, "FoodEffects/ProteinEffect")
if not loaded or type(Effect) ~= "table" then return end

local server = isServer()
local observed = {}
local sequence = 0
local lastSample
local intervalMs = 500
local settleMs = 3000

local function sample(player, now, present)
    if not player or D.call(player, "isDead") ~= false then return end
    present[player] = true
    local state = observed[player]
    if not state then
        sequence = sequence + 1
        state = { label = sequence }
        observed[player] = state
    end

    local scalar = D.call(player, "getMaxWeightDelta")
    local effective = D.call(player, "getMaxWeight")
    local godMode = D.call(player, "isGodMod")
    local deadline
    if not server and Effect.getActiveDeadline then
        local current = D.worldAgeHours()
        local candidate = Effect.getActiveDeadline(player)
        if Effect.isFinite(candidate) and Effect.isFinite(current) and candidate > current then deadline = candidate end
    end

    local phase
    if not state.sampled or state.scalar ~= scalar or state.effective ~= effective or
        state.godMode ~= godMode or state.deadline ~= deadline then
        phase = state.sampled and "change" or "initial"
        state.sampled = true
        state.scalar, state.effective, state.godMode, state.deadline = scalar, effective, godMode, deadline
        state.settleAt = now + settleMs
    elseif state.settleAt and now >= state.settleAt then
        phase = "settled"
        state.settleAt = nil
    end
    if phase then
        D.log("experiment=protein-capacity-value phase=" .. phase .. " samplePlayer=" .. state.label ..
            " worldHours=" .. tostring(D.worldAgeHours()) .. " scalar=" .. tostring(scalar) ..
            " effective=" .. tostring(effective) .. " godMode=" .. tostring(godMode) .. " deadline=" .. tostring(deadline))
    end
end

local function tick()
    if not server and not isClient() then return end
    local now = getTimestampMs()
    if lastSample and now >= lastSample and now - lastSample < intervalMs then return end
    lastSample = now

    local present = {}
    if server then
        local players = getOnlinePlayers()
        for slot = 0, players:size() - 1 do sample(players:get(slot), now, present) end
    else
        for slot = 0, getNumActivePlayers() - 1 do sample(getSpecificPlayer(slot), now, present) end
    end
    for player in pairs(observed) do
        if not present[player] then observed[player] = nil end
    end
end

if server then
    Events.OnTick.Add(tick)
else
    Events.OnTickEvenPaused.Add(tick)
    Events.OnDisconnect.Add(function()
        observed, lastSample = {}, nil
    end)
end
