if not isClient() then return end

local ProteinEffect = require "FoodEffects/ProteinEffect"
local CarbohydrateRecovery = require "FoodEffects/CarbohydrateRecovery"
local slots = {}
local retryMs = 5000
local requestNumber = 0

local function stateFor(player)
    local state = slots[player:getPlayerNum()]
    if isClient() and state and state.player == player and state.onlineId == player:getOnlineID() then
        return state
    end
end

function ProteinEffect.getActiveDeadline(player)
    local state = stateFor(player)
    return state and state.deadline
end

function CarbohydrateRecovery.getActiveDeadline(player)
    local state = stateFor(player)
    return state and state.carbohydrateDeadline
end

Events.OnTickEvenPaused.Add(function()
    if not isClient() then return end
    local count = getNumActivePlayers()
    local now = getTimestampMs()
    for slot in pairs(slots) do
        if slot >= count then slots[slot] = nil end
    end
    for slot = 0, count - 1 do
        local player = getSpecificPlayer(slot)
        local onlineId = player and not player:isDead() and player:getOnlineID()
        local state = slots[slot]
        if not onlineId or onlineId < 0 then
            slots[slot] = nil
        else
            if not state or state.player ~= player or state.onlineId ~= onlineId then
                requestNumber = requestNumber % 2147483647 + 1
                state = { player = player, onlineId = onlineId, request = requestNumber }
                slots[slot] = state
            end
            if not state.revision and (not state.sentAt or now < state.sentAt or now - state.sentAt >= retryMs) then
                state.sentAt = now
                pcall(sendClientCommand, player, "FoodEffects", "requestProteinCapacityState", { request = state.request })
            end
        end
    end
end)

local function validDeadline(deadline, now)
    return deadline == nil or (ProteinEffect.isFinite(now) and now >= 0 and ProteinEffect.isFinite(deadline) and
        deadline > now and deadline <= now + 1)
end

local function apply(state, snapshot)
    state.revision = snapshot.revision
    state.deadline = snapshot.deadline
    state.carbohydrateDeadline = snapshot.carbohydrateDeadline
end

Events.OnServerCommand.Add(function(module, command, args)
    if not isClient() or module ~= "FoodEffects" or command ~= "proteinCapacityState" or type(args) ~= "table" then return end
    local now, revision = args.worldAge, args.revision
    if not ProteinEffect.isFinite(revision) or revision < 1 or revision ~= math.floor(revision) then return end
    if not validDeadline(args.deadline, now) or not validDeadline(args.carbohydrateDeadline, now) then return end
    for slot, state in pairs(slots) do
        if state.onlineId == args.onlineId and state.player == getSpecificPlayer(slot) and
            state.onlineId == state.player:getOnlineID() then
            if state.revision then
                if revision > state.revision then apply(state, args) end
            elseif args.request == state.request then
                apply(state, args)
                if state.pending and state.pending.revision > revision then apply(state, state.pending) end
                state.pending = nil
            elseif args.request == nil and (not state.pending or revision > state.pending.revision) then
                -- Keep an update that arrived before this character's handshake reply.
                state.pending = { revision = revision, deadline = args.deadline,
                    carbohydrateDeadline = args.carbohydrateDeadline }
            end
            return
        end
    end
end)

Events.OnDisconnect.Add(function() slots = {} end)
Events.OnMainMenuEnter.Add(function() slots = {} end)
