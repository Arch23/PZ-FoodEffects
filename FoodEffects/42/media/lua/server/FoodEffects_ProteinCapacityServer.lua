if not isServer() then return end

local Runtime = require "FoodEffects/ProteinCapacityRuntime"
local ProteinEffect = require "FoodEffects/ProteinEffect"
local revision = 0

local function activeDeadline(deadline, now)
    if ProteinEffect.isFinite(now) and now >= 0 and deadline and deadline > now and deadline <= now + 1 then
        return deadline
    end
end

local function publish(player, deadline, carbohydrateDeadline, request)
    local onlineId = player:getOnlineID()
    if onlineId < 0 or getPlayerByOnlineID(onlineId) ~= player then return end
    local now = getGameTime():getWorldAgeHours()
    deadline = activeDeadline(deadline, now)
    carbohydrateDeadline = activeDeadline(carbohydrateDeadline, now)
    revision = revision + 1
    pcall(sendServerCommand, player, "FoodEffects", "proteinCapacityState", {
        onlineId = onlineId, deadline = deadline, carbohydrateDeadline = carbohydrateDeadline,
        worldAge = (deadline or carbohydrateDeadline) and now, revision = revision, request = request,
    })
end

local getActiveDeadline, getCarbohydrateDeadline = Runtime.start(true, publish)

Events.OnClientCommand.Add(function(module, command, player, args)
    if module ~= "FoodEffects" or command ~= "requestProteinCapacityState" or not player or type(args) ~= "table" then return end
    local request = args.request
    if not ProteinEffect.isFinite(request) or request < 1 or request > 2147483647 or request ~= math.floor(request) then return end
    publish(player, getActiveDeadline(player), getCarbohydrateDeadline(player), request)
end)
