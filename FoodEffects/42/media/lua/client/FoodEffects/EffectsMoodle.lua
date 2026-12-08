if isServer() then return end

local modID = "MoodleFramework"
local mods = getActivatedMods()
if not mods:contains(modID) and not mods:contains("\\" .. modID) then return end

if not pcall(require, "MF_ISMoodle") then return end
local framework = MF
local name = "FoodEffects"
local positiveValue, neutralValue = 0.65, 0.5
local good, level = 1, 1
local shown = {}
local failed = {}
local Moodle = {}

if type(framework) ~= "table" or type(framework.createMoodle) ~= "function" or
    type(framework.getMoodle) ~= "function" or not pcall(framework.createMoodle, name) then return end

local function update(slot, description)
    local moodle = framework.getMoodle(name, slot)
    local previous = shown[slot]
    if not description then
        if previous and previous.moodle == moodle then moodle:setValue(neutralValue) end
        shown[slot] = nil
        return true
    end
    if not moodle or type(moodle.setValue) ~= "function" or type(moodle.setDescription) ~= "function" or
        type(moodle.getGoodBadNeutral) ~= "function" or type(moodle.getLevel) ~= "function" then
        return false
    end

    local firstDisplay = not previous or previous.moodle ~= moodle
    if firstDisplay or previous.description ~= description then
        shown[slot] = { moodle = moodle, description = description }
        moodle:setDescription(good, level, description)
        if firstDisplay or moodle:getGoodBadNeutral() ~= good then moodle:setValue(positiveValue) end
        if moodle:getGoodBadNeutral() ~= good or moodle:getLevel() ~= level then
            moodle:setValue(neutralValue)
            shown[slot] = nil
            return false
        end
    end
    return true
end

function Moodle.update(slot, description)
    if failed[slot] then return false end
    local ok, handled = pcall(update, slot, description)
    if ok then return handled end
    local previous = shown[slot]
    if previous then pcall(previous.moodle.setValue, previous.moodle, neutralValue) end
    shown[slot] = nil
    failed[slot] = true
    print("[FoodEffects] Moodle Framework display failed. Using the countdown panel.")
    return false
end

return Moodle
