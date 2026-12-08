require "FoodEffectsDiagnostics/Config"
if FoodEffectsDiagnosticsConfig.proteinCapacityTrace ~= true or (isClient() and not isServer()) then return end

require "FoodEffectsDiagnostics/Diagnostics"
local loaded, Effect = pcall(require, "FoodEffects/ProteinEffect")
local D = FoodEffectsDiagnostics
if not loaded or type(Effect) ~= "table" then
    D.log("experiment=protein-capacity outcome=unavailable reason=foodeffects-module-missing")
    return
end

local function number(value)
    if Effect.isFinite(value) then return string.format("%.9g", value) end
    return "-"
end

Effect.observer = function(outcome, reason, food, fraction, grams, now, previous, deadline, baseline, consumption, boundary)
    local readItemType, itemType = pcall(D.call, food, "getFullType")
    if not readItemType or type(itemType) ~= "string" or not itemType:match("^[%w_.%-]+$") then itemType = "-" end
    local previousMinutes, remainingMinutes
    if now and previous then previousMinutes = math.max(0, previous - now) * 60 end
    if now and deadline then remainingMinutes = math.max(0, deadline - now) * 60 end
    D.log(table.concat({
        "experiment=protein-capacity", "outcome=" .. outcome, "reason=" .. reason, "item=" .. itemType,
        "fraction=" .. number(fraction), "proteinGrams=" .. number(grams), "worldHours=" .. number(now),
        "previousDeadline=" .. number(previous), "deadline=" .. number(deadline),
        "previousMinutes=" .. number(previousMinutes), "remainingMinutes=" .. number(remainingMinutes),
        "baselineScalar=" .. number(baseline),
        "consumption=" .. (consumption or "-"),
        "boundary=" .. (boundary or "-"),
    }, " "))
end

D.log("experiment=protein-capacity outcome=listening")
