if isClient() or isServer() then return end

local ProteinEffect = require "FoodEffects/ProteinEffect"
local CarbohydrateRecovery = require "FoodEffects/CarbohydrateRecovery"
local Runtime = require "FoodEffects/ProteinCapacityRuntime"
ProteinEffect.getActiveDeadline, CarbohydrateRecovery.getActiveDeadline = Runtime.start(false)
