-- OnlyCombatBars
-- On EllesmereUI friendly nameplates (players, NPCs and pets), the health bar is
-- only visible while that unit is in combat or is your target. Otherwise only the
-- name shows.
--
-- Requires EllesmereUI friendly plates in full mode ("name only" turned OFF), and
-- "Show Friendly NPCs" ON for NPCs/pets; otherwise there is no health bar to fade.
--
-- Only touches alpha: SetAlpha is allowed in combat, unlike the nameplate CVars.

-- Friendly nameplate units currently on screen, so a target change can recheck them.
local units = {}

-- EllesmereUI parents its friendly frame to Blizzard's nameplate and keeps the
-- unit on it; .health/.hpText are its health bar and % text.
local function FindEUIPlate(unit)
    local nameplate = C_NamePlate.GetNamePlateForUnit(unit)
    if not nameplate then return end
    for _, child in ipairs({ nameplate:GetChildren() }) do
        if child.unit == unit and child.health and child.hpText then
            return child
        end
    end
end

local function Update(unit)
    -- EllesmereUI's enemy plates use the same field names; leave anything attackable
    -- alone (the same friendly/enemy split EllesmereUI itself uses).
    if UnitCanAttack("player", unit) then return end
    local plate = FindEUIPlate(unit)
    if not plate then return end
    if UnitIsUnit(unit, "target") then
        plate.health:SetAlpha(1)
        return
    end
    -- FromBoolean: works even if the client hands us the combat flag as a secret value.
    plate.health:SetAlphaFromBoolean(UnitAffectingCombat(unit), 1, 0)
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
frame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
frame:RegisterEvent("PLAYER_TARGET_CHANGED")
frame:RegisterEvent("UNIT_FLAGS") -- fires when a unit enters or leaves combat
frame:SetScript("OnEvent", function(_, event, unit)
    if event == "NAME_PLATE_UNIT_ADDED" then
        units[unit] = true
        -- EllesmereUI builds its plate on this same event; wait a frame so it exists.
        C_Timer.After(0, function() Update(unit) end)
    elseif event == "NAME_PLATE_UNIT_REMOVED" then
        units[unit] = nil
    elseif event == "PLAYER_TARGET_CHANGED" then
        -- Both the old and the new target need a recheck; there are only a few plates.
        for u in pairs(units) do Update(u) end
    elseif units[unit] then
        Update(unit)
    end
end)

-- Diagnostics: /ocb lists what the addon sees on each nameplate on screen.
SLASH_ONLYCOMBATBARS1 = "/ocb"
SlashCmdList.ONLYCOMBATBARS = function()
    for unit in pairs(units) do
        local plate = FindEUIPlate(unit)
        print(("OCB %s | %s | attackable=%s combat=%s target=%s | plate=%s alpha=%s"):format(
            unit, UnitName(unit) or "?",
            tostring(UnitCanAttack("player", unit)),
            tostring(UnitAffectingCombat(unit)),
            tostring(UnitIsUnit(unit, "target")),
            tostring(plate ~= nil),
            plate and tostring(plate.health:GetAlpha()) or "-"))
    end
end
