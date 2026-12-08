local ProteinEffect = {}
local maxDurationMinutes = 60

function ProteinEffect.isFinite(value)
    return type(value) == "number" and value == value and value > -math.huge and value < math.huge
end

local function inRange(value, minimum, maximum)
    return ProteinEffect.isFinite(value) and value >= minimum and value <= maximum
end

local function validMultiplier(value)
    return inRange(value, 1.01, 1.50)
end

function ProteinEffect.settings(options)
    if type(options) ~= "table" or options.ExperimentalProteinCapacity ~= true then return nil end
    if not inRange(options.ProteinMinutesPerGram, 0.01, 10) or
        not inRange(options.ProteinDurationCapMinutes, 1, maxDurationMinutes) or
        not validMultiplier(options.ProteinCapacityMultiplier) then
        return nil
    end
    return options
end

function ProteinEffect.canResume(record, now)
    return type(record) == "table" and record.version == 1 and validMultiplier(record.multiplier) and
        ProteinEffect.isFinite(now) and now >= 0 and ProteinEffect.isFinite(record.deadline) and
        record.deadline > now and record.deadline <= now + maxDurationMinutes / 60
end

function ProteinEffect.deadline(now, expiresAt, grams, options)
    if not ProteinEffect.isFinite(now) or now < 0 or not ProteinEffect.isFinite(grams) or grams <= 0 then
        return nil
    end
    if expiresAt ~= nil and not ProteinEffect.isFinite(expiresAt) then return nil end

    local remaining = math.max(0, (expiresAt or now) - now)
    local cap = options.ProteinDurationCapMinutes / 60
    local contribution = grams * (options.ProteinMinutesPerGram / 60)
    local deadline = now + math.min(cap, remaining + contribution)
    if deadline > now then return deadline end
end

return ProteinEffect
