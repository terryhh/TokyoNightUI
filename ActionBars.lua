local _, ns = ...

local function SkinButton(btn)
    if not btn or btn.tokyoButtonSkinned then return end
    btn.tokyoButtonSkinned = true

    local t = ns:GetTheme()
    local name = btn:GetName()
    local icon = btn.icon or (name and _G[name .. "Icon"])
    local border = btn.Border or (name and _G[name .. "Border"])
    local normal = btn.NormalTexture or (name and _G[name .. "NormalTexture"])
    local hotkey = btn.HotKey or (name and _G[name .. "HotKey"])
    local count = btn.Count or (name and _G[name .. "Count"])

    ns:ApplyBackdrop(btn, t.bg, t.border)

    if icon then
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    end
    if normal then normal:SetAlpha(0) end
    if border then border:SetAlpha(0) end

    if hotkey then
        hotkey:SetFont(ns.media.font, 10, "OUTLINE")
        hotkey:ClearAllPoints()
        hotkey:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
        hotkey:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])
    end
    if count then
        count:SetFont(ns.media.font, 11, "OUTLINE")
        count:ClearAllPoints()
        count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
        count:SetTextColor(t.text[1], t.text[2], t.text[3])
    end
end

-- Built at init so missing frames (e.g. MicroMenuContainer on older clients)
-- don't leave nil holes that cut ipairs short.
local fadeTargets = {}

function ns:UpdateCombatVisibility()
    local inCombat = UnitAffectingCombat("player")
    local shouldFade = TokyoNightUIDB and TokyoNightUIDB.combatFade and not inCombat
    local idle = (TokyoNightUIDB and TokyoNightUIDB.idleOpacity) or 0.18

    for _, bar in ipairs(fadeTargets) do
        if bar then
            ns:FadeFrame(bar, shouldFade and idle or 1.0, 0.25)
        end
    end

    if ns.unitFrames and ns.unitFrames.player then
        ns:FadeFrame(ns.unitFrames.player, shouldFade and 0.65 or 1.0, 0.25)
    end
end

function ns:InitActionBars()
    for _, name in ipairs({ "MultiBarRight", "MultiBarLeft", "MicroMenuContainer", "BagsBar", "MainMenuBarBackpackButton" }) do
        if _G[name] then table.insert(fadeTargets, _G[name]) end
    end

    local prefixes = {
        "ActionButton",
        "MultiBarBottomLeftButton",
        "MultiBarBottomRightButton",
        "MultiBarRightButton",
        "MultiBarLeftButton",
        "PetActionButton",
        "StanceButton",
    }

    for _, prefix in ipairs(prefixes) do
        for i = 1, 12 do
            local btn = _G[prefix .. i]
            if btn then SkinButton(btn) end
        end
    end

    for _, bar in ipairs(fadeTargets) do
        if bar then
            bar:HookScript("OnEnter", function(self) ns:FadeFrame(self, 1.0, 0.12) end)
            bar:HookScript("OnLeave", function(self)
                if not self:IsMouseOver() then ns:UpdateCombatVisibility() end
            end)
        end
    end

    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:SetScript("OnEvent", function()
        ns:UpdateCombatVisibility()
    end)
end
