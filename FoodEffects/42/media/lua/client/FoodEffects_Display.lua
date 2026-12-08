if isServer() then return end

require "ISUI/ISPanel"
local ProteinEffect = require "FoodEffects/ProteinEffect"
local CarbohydrateRecovery = require "FoodEffects/CarbohydrateRecovery"
local Moodle = require "FoodEffects/EffectsMoodle"
local Panel = ISPanel:derive("FoodEffectsDisplay")
local panels = {}
local entries = {}
local previousPlayerCount = 0
local padding = 8
local screenMargin = 16

local function formatTime(seconds)
    return string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60)
end

function Panel:render()
    self:drawText(self.title, padding, padding, 0.81, 0.92, 0.78, 1, UIFont.Small)
    for index, line in ipairs(self.entry.lines) do
        self:drawText(line, padding, padding + index * self.lineHeight, 1, 1, 1, 1, UIFont.Small)
    end
end

local function removePanel(slot)
    local panel = panels[slot]
    if not panel then return end
    panel:setVisible(false)
    panel:removeFromUIManager()
    panels[slot] = nil
end

local function updatePanel(slot, player, entry)
    local panel = panels[slot]
    if not entry or (panel and (panel.player ~= player or panel.entry.height ~= entry.height or panel.entry.width ~= entry.width)) then
        removePanel(slot)
        if not entry then return end
        panel = nil
    end
    local width, height = entry.width, entry.height

    local viewportWidth, viewportHeight = getPlayerScreenWidth(slot), getPlayerScreenHeight(slot)
    if width + 2 * screenMargin > viewportWidth or height + 2 * screenMargin > viewportHeight then
        removePanel(slot)
        return
    end

    local x = getPlayerScreenLeft(slot) + math.floor((viewportWidth - width) / 2)
    local y = getPlayerScreenTop(slot) + screenMargin
    local created = panel == nil
    if created then
        panel = Panel:new(x, y, width, height)
        panel.player, panel.title, panel.lineHeight = player, entry.title, entry.lineHeight
        panel:initialise()
        panel:setWantMouseEvents(false)
        panels[slot] = panel
    end
    if panel.x ~= x then panel:setX(x) end
    if panel.y ~= y then panel:setY(y) end
    panel.entry = entry
    if created then
        panel:addToUIManager()
        panel:setVisible(true)
    end
end

local function secondsUntil(getDeadline, player, now)
    if not getDeadline then return end
    local deadline = getDeadline(player)
    if ProteinEffect.isFinite(deadline) and deadline > now then return math.ceil((deadline - now) * 3600) end
end

local function describe(slot, player, now)
    local protein, carbs
    if player and not player:isDead() and ProteinEffect.isFinite(now) and now >= 0 then
        protein = secondsUntil(ProteinEffect.getActiveDeadline, player, now)
        carbs = secondsUntil(CarbohydrateRecovery.getActiveDeadline, player, now)
    end
    if not protein and not carbs then
        entries[slot] = nil
        return
    end
    local previous = entries[slot]
    if previous and previous.protein == protein and previous.carbs == carbs then return previous end

    local title = getText("UI_FoodEffects_Title")
    local lines = {}
    local textManager = getTextManager()
    local width = textManager:MeasureStringX(UIFont.Small, title)
    local function add(key, seconds)
        if not seconds then return end
        local label = getText(key)
        lines[#lines + 1] = getText("UI_FoodEffects_EffectTime", label, formatTime(seconds))
        local sample = getText("UI_FoodEffects_EffectTime", label, "88:88")
        width = math.max(width, textManager:MeasureStringX(UIFont.Small, sample))
    end
    add("UI_FoodEffects_ProteinCapacity", protein)
    add("UI_FoodEffects_CarbohydrateRecovery", carbs)
    local lineHeight = textManager:getFontHeight(UIFont.Small)
    local entry = { protein = protein, carbs = carbs, title = title, lines = lines, lineHeight = lineHeight,
        width = width + 2 * padding, height = (#lines + 1) * lineHeight + 2 * padding,
        description = table.concat(lines, "\n") }
    entries[slot] = entry
    return entry
end

local function onTick()
    local playerCount = getNumActivePlayers()
    local time = getGameTime()
    local now = time and time:getWorldAgeHours()
    for slot = 0, math.max(playerCount, previousPlayerCount) - 1 do
        local player = slot < playerCount and getSpecificPlayer(slot)
        local entry = describe(slot, player, now)
        if type(Moodle) == "table" and Moodle.update(slot, entry and entry.description) then
            removePanel(slot)
        else
            updatePanel(slot, player, entry)
        end
    end
    previousPlayerCount = playerCount
end

Events.OnTickEvenPaused.Add(onTick)
