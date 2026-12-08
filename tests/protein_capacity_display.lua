-- From the repository root: lua tests/protein_capacity_display.lua
local root = "FoodEffects/42/media/lua/"
local effect = dofile(root .. "shared/FoodEffects/ProteinEffect.lua")
local display = root .. "client/FoodEffects_Display.lua"
local moodleAdapter = root .. "client/FoodEffects/EffectsMoodle.lua"
local recovery = {}
local now, client, server = 8, false, false
local players, viewWidth = {}, 600
local visible, added, removed, tick = {}, 0, 0, nil
local frameworkEnabled, frameworksLoaded = false, 0

function isClient() return client end
function isServer() return server end
function getNumActivePlayers() return #players end
function getSpecificPlayer(slot) return players[slot + 1] end
function getPlayerScreenWidth() return viewWidth end
function getPlayerScreenHeight() return 400 end
function getPlayerScreenLeft(slot) return viewWidth * slot end
function getPlayerScreenTop() return 0 end
function getGameTime() return { getWorldAgeHours = function() return now end } end
function getText(key, label, time)
    if key == "UI_FoodEffects_Title" then return "FoodEffects" end
    if key == "UI_FoodEffects_ProteinCapacity" then return "Protein capacity" end
    if key == "UI_FoodEffects_CarbohydrateRecovery" then return "Carbohydrate recovery" end
    assert(key == "UI_FoodEffects_EffectTime")
    return label .. " " .. time
end
function getTextManager()
    return { MeasureStringX = function(_, _, text) return #text * 7 end, getFontHeight = function() return 12 end }
end
function require(name)
    if name == "FoodEffects/ProteinEffect" then return effect end
    if name == "FoodEffects/CarbohydrateRecovery" then return recovery end
    if name == "FoodEffects/EffectsMoodle" then return dofile(moodleAdapter) end
    if name == "MF_ISMoodle" then
        assert(frameworkEnabled)
        frameworksLoaded = frameworksLoaded + 1
        return
    end
    assert(name == "ISUI/ISPanel")
end
function getActivatedMods()
    return { contains = function(_, id) return frameworkEnabled and id == "\\MoodleFramework" end }
end

UIFont = { Small = "Small" }
Events = { OnTickEvenPaused = { Add = function(handler) tick = handler end } }
ISPanel = {}
function ISPanel:derive()
    return setmetatable({}, { __index = self })
end
function ISPanel:new(x, y, width, height)
    return setmetatable({ x = x, y = y, width = width, height = height }, { __index = self })
end
function ISPanel:initialise() end
function ISPanel:setX(x) self.x = x end
function ISPanel:setY(y) self.y = y end
function ISPanel:setWantMouseEvents(want) self.wantMouse = want end
function ISPanel:setVisible(shown) self.shown = shown end
function ISPanel:addToUIManager()
    assert(self.entry.lines[1] ~= nil and self.wantMouse == false)
    visible[self.player] = self
    added = added + 1
end
function ISPanel:removeFromUIManager()
    assert(self.shown == false)
    visible[self.player] = nil
    removed = removed + 1
end
function ISPanel:drawText() end

server = true
dofile(display)
assert(tick == nil)
server = false
dofile(display)

local first = { isDead = function(self) return self.dead == true end }
local second = { isDead = first.isDead }
players = { first, second }
tick()
assert(added == 0)

local deadlines = { [first] = 8.25 }
function effect.getActiveDeadline(player) return deadlines[player] end
tick()
local panel = visible[first]
assert(panel and panel.shown and panel.title == "FoodEffects")
assert(panel.entry.lines[1] == "Protein capacity 15:00" and visible[second] == nil)
panel:render()
now = 8.125
tick()
assert(panel.entry.lines[1] == "Protein capacity 07:30" and added == 1)
deadlines[first] = 8.375
tick()
assert(panel.entry.lines[1] == "Protein capacity 15:00" and added == 1)

deadlines[second] = 8.625
tick()
assert(visible[second].entry.lines[1] == "Protein capacity 30:00" and visible[second].x > viewWidth)
local carbs = { [first] = 8.5 }
function recovery.getActiveDeadline(player) return carbs[player] end
tick()
local combined = visible[first]
assert(combined.height > panel.height and combined.entry.lines[1] == "Protein capacity 15:00")
assert(combined.entry.lines[2] == "Carbohydrate recovery 22:30")
now = 8.375
tick()
assert(visible[first].entry.lines[1] == "Carbohydrate recovery 07:30" and visible[second] ~= nil)
assert(#visible[first].entry.lines == 1 and visible[first].height < combined.height)
carbs[first] = nil

viewWidth = 10
tick()
assert(visible[second] == nil)
viewWidth = 700
tick()
assert(visible[second].x > viewWidth)
second.dead = true
tick()
assert(visible[second] == nil)

-- Restarting the UI from an existing deadline shows only its remaining time.
local reloaded = { isDead = first.isDead }
deadlines[reloaded] = 8.625
players = { reloaded }
now = 8.5
tick()
assert(visible[reloaded].entry.lines[1] == "Protein capacity 07:30")
players = {}
tick()
assert(visible[reloaded] == nil and added == removed)

local moodles = {}
local registered
MF = {
    createMoodle = function(name) registered = name end,
    getMoodle = function(name, slot)
        assert(name == registered)
        return moodles[slot]
    end,
}
local function newMoodle()
    return {
        value = 0.5,
        setValue = function(self, value) self.value = value end,
        getGoodBadNeutral = function(self) return self.value == 0.65 and 1 or 0 end,
        getLevel = function(self) return self.value == 0.65 and 1 or 0 end,
        setDescription = function(self, good, level, description)
            assert(good == 1 and level == 1)
            self.description = description
        end,
    }
end

frameworkEnabled = true
dofile(display)
assert(frameworksLoaded == 1 and registered == "FoodEffects")
players = { first, reloaded }
deadlines[first] = 8.75
deadlines[reloaded] = 8.625
moodles[0] = newMoodle()
tick()
assert(moodles[0].value == 0.65 and moodles[0].description == "Protein capacity 15:00")
assert(visible[first] == nil and visible[reloaded] ~= nil)
carbs[first] = 8.8125
tick()
assert(moodles[0].description == "Protein capacity 15:00\nCarbohydrate recovery 18:45")

moodles[1] = newMoodle()
now = 8.5625
tick()
assert(moodles[0].description == "Protein capacity 11:15\nCarbohydrate recovery 15:00")
assert(visible[reloaded] == nil and moodles[1].value == 0.65)
assert(moodles[1].description == "Protein capacity 03:45")

local recreatedMoodle = newMoodle()
moodles[0] = recreatedMoodle
tick()
assert(recreatedMoodle.value == 0.65 and recreatedMoodle.description == "Protein capacity 11:15\nCarbohydrate recovery 15:00")

players = { first }
tick()
assert(moodles[1].value == 0.5)
now = 8.75
tick()
assert(moodles[0].value == 0.65 and moodles[0].description == "Carbohydrate recovery 03:45")
now = 8.8125
tick()
assert(moodles[0].value == 0.5 and visible[first] == nil)

deadlines[first] = now + 0.25
moodles[0].setValue = function() end
tick()
assert(visible[first].entry.lines[1] == "Protein capacity 15:00" and moodles[0].value == 0.5)

moodles[0] = newMoodle()
moodles[0].setDescription = function() error("framework tooltip failure") end
tick()
assert(visible[first].entry.lines[1] == "Protein capacity 15:00" and moodles[0].value == 0.5)

players = {}
tick()
local onServerCommand, disconnect
Events.OnServerCommand = { Add = function(handler) onServerCommand = handler end }
Events.OnDisconnect = { Add = function(handler) disconnect = handler end }
Events.OnMainMenuEnter = { Add = function() end }
local requested = {}
local tokens = {}
local timestamp = 0
function getTimestampMs() return timestamp end
function sendClientCommand(player, module, command, args)
    assert(module == "FoodEffects" and command == "requestProteinCapacityState")
    assert(type(args.request) == "number")
    requested[#requested + 1] = player
    tokens[player] = args.request
end
local function getOnlineID(self) return self.onlineId end
local function getPlayerNum(self) return self.slot end
first.getOnlineID, first.getPlayerNum, first.onlineId, first.slot = getOnlineID, getPlayerNum, 7, 0
reloaded.getOnlineID, reloaded.getPlayerNum, reloaded.onlineId, reloaded.slot = getOnlineID, getPlayerNum, 8, 1
client, frameworkEnabled = true, false
players = { first, reloaded }
dofile(root .. "client/FoodEffects_ProteinCapacityClient.lua")
local poll = tick
dofile(display)
poll()
assert(#requested == 2 and requested[1] == first and requested[2] == reloaded)
timestamp = 5000
poll()
assert(#requested == 4)
local function project(id, worldAge, deadline, revision, request, carbDeadline)
    onServerCommand("FoodEffects", "proteinCapacityState", {
        onlineId = id, worldAge = worldAge, deadline = deadline, revision = revision, request = request,
        carbohydrateDeadline = carbDeadline,
    })
end
project(99, now, now + 0.25, 1)
project(7, now, now + 2, 2)
tick()
assert(visible[first] == nil and visible[reloaded] == nil)
project(7, now, now + 0.25, 5, nil, now + 0.125)
tick()
assert(visible[first] == nil)
project(7, now, now + 0.25, 4, tokens[first])
project(7, now, nil, 3)
tick()
assert(visible[first].entry.lines[1] == "Protein capacity 15:00" and visible[reloaded] == nil)
assert(visible[first].entry.lines[2] == "Carbohydrate recovery 07:30")
project(7, now, nil, 6, nil, now + 0.125)
tick()
assert(#visible[first].entry.lines == 1 and visible[first].entry.lines[1] == "Carbohydrate recovery 07:30")
project(7, nil, nil, 7)
tick()
assert(visible[first] == nil)
project(8, now, now + 0.25, 6, tokens[reloaded])
tick()
assert(visible[reloaded] ~= nil)
local replaced = { isDead = first.isDead, getOnlineID = getOnlineID, getPlayerNum = getPlayerNum, onlineId = 8, slot = 1 }
players[2] = replaced
poll()
project(8, now, now + 0.25, 7, tokens[reloaded])
tick()
assert(visible[replaced] == nil and visible[reloaded] == nil)
project(8, now, now + 0.25, 8, tokens[replaced])
tick()
assert(visible[replaced] ~= nil)
disconnect()
tick()
assert(visible[first] == nil and visible[replaced] == nil)

return true
