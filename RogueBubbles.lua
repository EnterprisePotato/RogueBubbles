
--==================================================
-- RogueBubbles
-- WoW Forever 1.60.1
--==================================================

local ADDON_NAME = ...

--==================================================
-- CONFIGURATION
--==================================================

local MAX_POINTS = 5

local ICON_WIDTH  = 38
local ICON_HEIGHT = 38
local ICON_GAP    = 8

local ACTIVE_COLOR   = { 0.50, 0.68, 0.52, 1 } -- 활성: 밝은 세이지 그린
local INACTIVE_COLOR = { 0.045, 0.065, 0.050, 1 } -- 비활성: 더 어두운 블랙 그린
local BORDER_COLOR   = { 0.25, 0.31, 0.27, 1 } -- 테두리: 차분한 그레이 그린

local points = {}

--==================================================
-- MAIN FRAME
--==================================================

local frame = CreateFrame("Frame", "RogueBubblesFrame", UIParent)

frame:SetSize(
    MAX_POINTS * ICON_WIDTH + (MAX_POINTS - 1) * ICON_GAP,
    ICON_HEIGHT
)

frame:SetPoint("CENTER", UIParent, "CENTER", 0, -235)

frame:SetMovable(true)
frame:EnableMouse(true)
frame:RegisterForDrag("LeftButton")

frame:SetScript("OnDragStart", function(self)
    self:StartMoving()
end)

frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
end)

--==================================================
-- CREATE BUBBLES
--==================================================

for i = 1, MAX_POINTS do

    local bubble = CreateFrame("Frame", nil, frame)

    bubble:SetSize(ICON_WIDTH, ICON_HEIGHT)

    bubble:SetPoint(
        "LEFT",
        frame,
        "LEFT",
        (i - 1) * (ICON_WIDTH + ICON_GAP),
        0
    )

    -- Border
    local border = bubble:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetColorTexture(unpack(BORDER_COLOR))

    -- Inactive background
    local background = bubble:CreateTexture(nil, "ARTWORK")
    background:SetPoint("TOPLEFT", 2, -2)
    background:SetPoint("BOTTOMRIGHT", -2, 2)
    background:SetColorTexture(unpack(INACTIVE_COLOR))

    -- Active overlay
    local active = bubble:CreateTexture(nil, "OVERLAY")
    active:SetPoint("TOPLEFT", 2, -2)
    active:SetPoint("BOTTOMRIGHT", -2, 2)
    active:SetColorTexture(unpack(ACTIVE_COLOR))
    active:Hide()

    points[i] = {
        frame = bubble,
        background = background,
        active = active,
    }

end

--==================================================
-- UPDATE POINTS
--==================================================

local function SetPoints(value)

    for i = 1, MAX_POINTS do

        if i <= value then
            points[i].active:Show()
        else
            points[i].active:Hide()
        end

    end

end

local function ClearPoints()
    SetPoints(0)
end

--==================================================
-- SECRET VALUE CHECK
--==================================================

local function IsSecret(value)

    if value == nil then
        return false
    end

    if issecretvalue then
        return issecretvalue(value)
    end

    return false
end

--==================================================
-- GET COMBO POINTS
--==================================================

local function UpdateComboPoints()

    local comboPoints = 0

    if UnitExists("target") and not UnitIsDeadOrGhost("target") then

        comboPoints = GetComboPoints("player", "target")

        if IsSecret(comboPoints) or type(comboPoints) ~= "number" then
            comboPoints = 0
        end

    end

    comboPoints = math.max(0, math.min(MAX_POINTS, comboPoints))

    SetPoints(comboPoints)

end

--==================================================
-- VISIBILITY
--==================================================

local function UpdateVisibility()

    -- Attackable target
    local canAttack =
        UnitExists("target")
        and UnitCanAttack("player", "target")
        and not UnitIsDeadOrGhost("target")

    -- Inside instance
    local inInstance = IsInInstance()

    -- Player combat
    local inCombat = UnitAffectingCombat("player")

    -- Combo points
    local comboPoints = 0

    if UnitExists("target") and not UnitIsDeadOrGhost("target") then

        comboPoints = GetComboPoints("player", "target")

        if IsSecret(comboPoints) or type(comboPoints) ~= "number" then
            comboPoints = 0
        end

    end

    local hasPoints = comboPoints > 0

    -- OR conditions
    if canAttack or inInstance or inCombat or hasPoints then
        frame:Show()
    else
        frame:Hide()
    end

end

--==================================================
-- UPDATE ALL
--==================================================

local function UpdateAll()

    UpdateComboPoints()
    UpdateVisibility()

end

--==================================================
-- EVENTS
--==================================================

local eventFrame = CreateFrame("Frame")

eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:RegisterEvent("PLAYER_TARGET_CHANGED")
eventFrame:RegisterEvent("COMBO_TARGET_CHANGED")
eventFrame:RegisterEvent("UNIT_POWER_UPDATE")
eventFrame:RegisterEvent("UNIT_MAXPOWER")
eventFrame:RegisterEvent("UNIT_FLAGS")
eventFrame:RegisterEvent("PLAYER_REGEN_DISABLED")
eventFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
eventFrame:RegisterEvent("ZONE_CHANGED")
eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
eventFrame:RegisterEvent("ZONE_CHANGED_INDOORS")

eventFrame:SetScript("OnEvent", function(self, event, ...)

    if event == "UNIT_POWER_UPDATE" then

        local unit, powerType = ...

        if unit ~= "player" then
            return
        end

        if powerType ~= "COMBO_POINTS" then
            return
        end

    elseif event == "UNIT_MAXPOWER" then

        local unit = ...

        if unit ~= "player" then
            return
        end

    elseif event == "UNIT_FLAGS" then

        local unit = ...

        if unit ~= "target" then
            return
        end

    end

    UpdateAll()

end)

--==================================================
-- SLASH COMMAND
--==================================================

SLASH_ROGUEBUBBLES1 = "/rb"

SlashCmdList["ROGUEBUBBLES"] = function(msg)

    if msg == "hide" then

        frame:Hide()

    elseif msg == "show" then

        frame:Show()

    else

        UpdateAll()

        print("|cffccaa66RogueBubbles|r")
        print("/rb show - Show")
        print("/rb hide - Hide")

    end

end

--==================================================
-- INITIALIZATION
--==================================================

local _, playerClass = UnitClass("player")

if playerClass ~= "ROGUE" then
    frame:Hide()
    eventFrame:UnregisterAllEvents()
    return
end

UpdateAll()

print("|cffccaa66RogueBubbles loaded.|r")
