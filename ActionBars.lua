local _, ns = ...

local function HideRegion(region)
    if region then
        region:SetAlpha(0)
    end
end

local HOTKEY_SUBS = {
    { "SHIFT%-", "S-" },
    { "CTRL%-", "C-" },
    { "ALT%-", "A-" },
    { "Mouse Button ", "M" },
    { "Middle Mouse", "M3" },
    { "Mouse Wheel Up", "MWU" },
    { "Mouse Wheel Down", "MWD" },
    { "Num Pad ", "N" },
    { "NumPad ", "N" },
    { "Spacebar", "Spc" },
    { "Backspace", "BS" },
    { "Delete", "Del" },
    { "Insert", "Ins" },
    { "Page Up", "PgU" },
    { "Page Down", "PgD" },
    { "Capslock", "Cap" },
    { "Escape", "Esc" },
}

local function ShortenHotkey(fs)
    if not fs then return end
    local text = fs:GetText()
    if type(text) ~= "string" or ns:IsSecret(text) or text == "" then return end
    local out = text
    for _, rule in ipairs(HOTKEY_SUBS) do
        out = out:gsub(rule[1], rule[2])
    end
    if out ~= text then
        fs:SetText(out)
    end
end

local cooldownFont
local cooldownFrames = {}

local function EnsureCooldownFont()
    if cooldownFont then return cooldownFont end
    cooldownFont = _G["TokyoNightCooldownFont"] or CreateFont("TokyoNightCooldownFont")
    cooldownFont:SetFont(ns.media.mono, 16, "OUTLINE")
    cooldownFont:SetShadowOffset(1, -1)
    cooldownFont:SetShadowColor(0, 0, 0, 1)
    cooldownFont:SetTextColor(1, 0.94, 0.55, 1)
    return cooldownFont
end

local function StyleCooldownRegions(cd)
    if not cd or cd.tokyoCDRegionsStyled then return end
    for _, r in ipairs({ cd:GetRegions() }) do
        if r:IsObjectType("FontString") then
            r:SetFont(ns.media.mono, 16, "OUTLINE")
            r:SetShadowOffset(1, -1)
            r:SetShadowColor(0, 0, 0, 1)
            r:SetTextColor(1, 0.94, 0.55, 1)
            cd.tokyoCDRegionsStyled = true
        end
    end
end

-- Visual-only restyle: we never move or resize Blizzard's secure buttons (Edit Mode owns
-- layout), so this can't cause combat taint.
local function SkinButton(btn)
    if not btn or btn.tokyoButtonSkinned then return end
    btn.tokyoButtonSkinned = true

    local t = ns:GetTheme()
    local name = btn:GetName()
    local icon = btn.icon or btn.Icon or (name and _G[name .. "Icon"])
    local hotkey = btn.HotKey or (name and _G[name .. "HotKey"])
    local count = btn.Count or (name and _G[name .. "Count"])
    local macro = btn.Name or (name and _G[name .. "Name"])

    ns:ApplyBackdrop(btn, t.bgAlt, t.border)

    HideRegion(btn.NormalTexture)
    HideRegion(btn.GetNormalTexture and btn:GetNormalTexture())
    HideRegion(btn.Border)
    HideRegion(name and _G[name .. "Border"])
    HideRegion(btn.SlotArt)
    HideRegion(btn.SlotBackground)
    HideRegion(btn.RightDivider)
    HideRegion(btn.BottomDivider)
    HideRegion(btn.FloatingBG)
    HideRegion(name and _G[name .. "FloatingBG"])

    if icon then
        if btn.IconMask and icon.RemoveMaskTexture then
            icon:RemoveMaskTexture(btn.IconMask)
        end
        if icon.GetNumMaskTextures and icon.RemoveMaskTexture then
            for i = icon:GetNumMaskTextures(), 1, -1 do
                local m = icon:GetMaskTexture(i)
                if m then icon:RemoveMaskTexture(m) end
            end
        end
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    end

    -- Flat hover/press/active states sized to the icon instead of Blizzard's oversized glows.
    local function Flat(tex, r, g, b, a)
        if not tex then return end
        tex:SetTexture(ns.media.flat)
        tex:SetVertexColor(r, g, b, a)
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    end
    Flat(btn:GetHighlightTexture(), t.text[1], t.text[2], t.text[3], 0.18)
    Flat(btn:GetPushedTexture(), t.accent[1], t.accent[2], t.accent[3], 0.35)
    if btn.GetCheckedTexture then
        Flat(btn:GetCheckedTexture(), t.accent[1], t.accent[2], t.accent[3], 0.30)
    end

    if hotkey then
        hotkey:SetFont(ns.media.mono, 9, "OUTLINE")
        hotkey:ClearAllPoints()
        hotkey:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -2)
        hotkey:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
        hotkey:SetJustifyH("RIGHT")
        hotkey:SetWordWrap(false)
        hotkey:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])
        ShortenHotkey(hotkey)
        if btn.UpdateHotkeys then
            hooksecurefunc(btn, "UpdateHotkeys", function(self)
                local hk = self.HotKey or (self:GetName() and _G[self:GetName() .. "HotKey"])
                if hk then ShortenHotkey(hk) end
            end)
        end
    end
    if count then
        count:SetFont(ns.media.mono, 10, "OUTLINE")
        count:ClearAllPoints()
        count:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -2, 2)
        count:SetTextColor(t.text[1], t.text[2], t.text[3])
    end
    if macro then
        macro:SetFont(ns.media.font, 9, "OUTLINE")
        macro:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])
    end
    local cd = btn.cooldown or (name and _G[name .. "Cooldown"])
    if cd then
        EnsureCooldownFont()
        if cd.SetCountdownFont then
            pcall(cd.SetCountdownFont, cd, "TokyoNightCooldownFont")
        end
        if cd.SetSwipeColor then
            pcall(cd.SetSwipeColor, cd, 0, 0, 0, 0.75)
        end
        StyleCooldownRegions(cd)
        table.insert(cooldownFrames, cd)
    end
end

-- Bar decorations (gryphons, border, background, dividers) on the main bar.
local function HidePool(pool)
    if not pool or not pool.EnumerateActive then return end
    for widget in pool:EnumerateActive() do
        widget:SetAlpha(0)
    end
end

local function StripBarDividers(bar)
    if not bar then return end
    HideRegion(bar.EndCaps)
    HideRegion(bar.BorderArt)
    HideRegion(bar.Background)
    HideRegion(bar.ActionBarPageNumber)
    HidePool(bar.HorizontalDividersPool)
    HidePool(bar.VerticalDividersPool)
    HidePool(bar.dividerPool)
    HidePool(bar.DividerPool)
    HidePool(bar.dividersPool)
    if type(bar.dividers) == "table" then
        for _, d in ipairs(bar.dividers) do HideRegion(d) end
    end
end

local function StripBarArt()
    if MainActionBar then
        StripBarDividers(MainActionBar)
        if MainActionBar.UpdateDividers then
            hooksecurefunc(MainActionBar, "UpdateDividers", StripBarDividers)
        end
        if MainActionBar.UpdateGridLayout then
            hooksecurefunc(MainActionBar, "UpdateGridLayout", StripBarDividers)
        end
    end
end

local fadeTargets = {}
local seenFade = {}

function ns:RegisterFadeTarget(frame)
    if not frame or seenFade[frame] then return end
    seenFade[frame] = true
    table.insert(fadeTargets, frame)
    if ns.UpdateCombatVisibility then
        ns:UpdateCombatVisibility()
    end
end

function ns:UpdateCombatVisibility()
    local inCombat = UnitAffectingCombat("player")
    local hasTarget = UnitExists("target")
    local inEditMode = EditModeManagerFrame and EditModeManagerFrame:IsShown()
    local shouldFade = TokyoNightUIDB and TokyoNightUIDB.combatFade and not inCombat and not hasTarget and not inEditMode
    local idle = (TokyoNightUIDB and TokyoNightUIDB.idleOpacity) or 0.18

    for _, bar in ipairs(fadeTargets) do
        if bar then
            local keepShown = bar:IsVisible() and bar:IsMouseOver(4, -4, -4, 4)
            ns:FadeFrame(bar, (shouldFade and not keepShown) and idle or 1.0, 0.25)
        end
    end
end

local function CollectMicroButtons()
    local buttons = {}
    if MicroMenu then
        for _, child in ipairs({ MicroMenu:GetChildren() }) do
            if child:IsObjectType("Button") then table.insert(buttons, child) end
        end
    end
    return buttons
end

local function FreeBagSlots()
    local free, total = 0, 0
    local maxBag = Enum.BagIndex.ReagentBag or 5
    for bag = 0, maxBag do
        free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0)
        total = total + (C_Container.GetContainerNumSlots(bag) or 0)
    end
    return free, total
end

local function MakeDockButton(parent, size, template)
    local t = ns:GetTheme()
    local b = CreateFrame("Button", nil, parent, template or "BackdropTemplate")
    b:SetSize(size, size)
    if not b.SetBackdrop then
        b:SetFrameLevel(parent:GetFrameLevel() + 2)
    end
    ns:ApplyBackdrop(b, t.bgAlt, t.border)
    b:SetScript("OnEnter", function(self) ns:SetBorderColor(self, t.accent[1], t.accent[2], t.accent[3], 1) end)
    b:HookScript("OnLeave", function(self) ns:SetBorderColor(self, t.border[1], t.border[2], t.border[3], 1) end)
    return b
end

-- Compact TokyoNight dock at bottom right: [bag + free slots] [menu].
-- Replaces Blizzard's bag bar and toggles Blizzard's micro menu on click.
local function BuildDock()
    local t = ns:GetTheme()
    local microButtons = CollectMicroButtons()
    local microShown = false

    local function SetMicroShown(show)
        microShown = show
        if MicroMenuContainer then MicroMenuContainer:SetAlpha(show and 1 or 0) end
        if MicroMenu then MicroMenu:SetAlpha(show and 1 or 0) end
        for _, btn in ipairs(microButtons) do
            btn:EnableMouse(show)
        end
    end

    local dock = CreateFrame("Frame", "TokyoNightDock", UIParent, "BackdropTemplate")
    dock:SetSize(2 * 30 + 3 * 4, 38)
    ns:ApplyBackdrop(dock, t.bg, t.border)
    ns:RestorePosition(dock, "Dock", "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -6, 6)
    ns:MakeMovable(dock, "Dock", "Dock")

    -- Bag button: icon + free-slot count; toggles the bag window (combat-safe when all-in-one bags are enabled).
    local useSecureBag = TokyoNightUIDB.showAllInOneBag
    local bag = MakeDockButton(dock, 30, useSecureBag and "SecureHandlerClickTemplate" or "BackdropTemplate")
    bag:SetPoint("LEFT", dock, "LEFT", 4, 0)
    local icon = bag:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local freeText = bag:CreateFontString(nil, "OVERLAY")
    freeText:SetFont(ns.media.mono, 10, "OUTLINE")
    freeText:SetShadowOffset(1, -1)
    freeText:SetShadowColor(0, 0, 0, 0.8)
    freeText:SetPoint("BOTTOMRIGHT", -1, 1)
    if useSecureBag then
        bag:RegisterForClicks("LeftButtonUp")
        ns.dockBagButton = bag
        if ns.BindSecureBagToggle then
            ns:BindSecureBagToggle(bag)
        end
    else
        bag:SetScript("OnClick", ToggleAllBags)
    end
    bag:HookScript("OnEnter", function(self)
        local free, total = FreeBagSlots()
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine("Bags", t.text[1], t.text[2], t.text[3])
        GameTooltip:AddDoubleLine("Free slots", free .. " / " .. total, t.textMuted[1], t.textMuted[2], t.textMuted[3], t.cyan[1], t.cyan[2], t.cyan[3])
        GameTooltip:Show()
    end)
    bag:HookScript("OnLeave", function() GameTooltip:Hide() end)
    local function UpdateFree()
        local free = FreeBagSlots()
        freeText:SetText(free)
        if free <= 2 then
            freeText:SetTextColor(t.red[1], t.red[2], t.red[3])
        else
            freeText:SetTextColor(1, 1, 1)
        end
    end
    bag:RegisterEvent("BAG_UPDATE_DELAYED")
    bag:RegisterEvent("PLAYER_ENTERING_WORLD")
    bag:SetScript("OnEvent", UpdateFree)
    UpdateFree()

    -- Menu button: three bars, toggles Blizzard's micro menu.
    local menu = MakeDockButton(dock, 30)
    menu:SetPoint("LEFT", bag, "RIGHT", 4, 0)
    for i = -1, 1 do
        local line = menu:CreateTexture(nil, "ARTWORK")
        line:SetTexture(ns.media.flat)
        line:SetVertexColor(t.accent[1], t.accent[2], t.accent[3])
        line:SetSize(14, 2)
        line:SetPoint("CENTER", 0, i * 5)
    end
    menu:SetScript("OnClick", function()
        SetMicroShown(not microShown)
    end)
    menu:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine("Game Menu", t.text[1], t.text[2], t.text[3])
        GameTooltip:AddLine("Shows Blizzard's menu buttons (character, spellbook, talents...). Place them with Edit Mode.", t.textMuted[1], t.textMuted[2], t.textMuted[3], true)
        GameTooltip:Show()
    end)
    menu:HookScript("OnLeave", function() GameTooltip:Hide() end)

    SetMicroShown(false)
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        if MicroMenuContainer then MicroMenuContainer:SetAlpha(1) end
        if MicroMenu then MicroMenu:SetAlpha(1) end
    end, dock)
    EventRegistry:RegisterCallback("EditMode.Exit", function() SetMicroShown(microShown) end, dock)

    ns:KeepHidden(BagsBar)
    ns:KeepHidden(BagBarExpandToggle)
    ns:KeepHidden(MainMenuBarBackpackButton)
end

function ns:InitActionBars()
    local prefixes = {
        "ActionButton",
        "MultiBarBottomLeftButton",
        "MultiBarBottomRightButton",
        "MultiBarRightButton",
        "MultiBarLeftButton",
        "MultiBar5Button",
        "MultiBar6Button",
        "MultiBar7Button",
        "PetActionButton",
        "StanceButton",
    }

    for _, prefix in ipairs(prefixes) do
        for i = 1, 12 do
            local btn = _G[prefix .. i]
            if btn then
                local ok, err = pcall(SkinButton, btn)
                if not ok then ns:Print("Action button skin failed (" .. prefix .. i .. "): " .. tostring(err)) break end
            end
        end
    end
    for _, name in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot",
                            "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot" }) do
        if _G[name] then pcall(SkinButton, _G[name]) end
    end
    pcall(StripBarArt)
    if TokyoNightUIDB.hideMenuAndBags then
        pcall(BuildDock)
    end

    -- Keep Blizzard's action bars, BagsBar, and MicroMenu untouched in layout so Edit Mode
    -- owns positioning, sizing, rows/columns, and drag-and-drop. Optional combat fade only adjusts alpha
    -- across all action bars (1-8, pet, stance, cooldown viewers) and reveals on combat, target, or mouseover.
    for _, bar in ipairs({
        MainActionBar,
        MultiBarBottomLeft,
        MultiBarBottomRight,
        MultiBarRight,
        MultiBarLeft,
        MultiBar5,
        MultiBar6,
        MultiBar7,
        MultiBar8,
        PetActionBar,
        StanceBar,
        PossessActionBar,
        TotemFrame,
        EssentialCooldownViewer,
        UtilityCooldownViewer,
        BuffIconCooldownViewer,
        BuffBarCooldownViewer,
    }) do
        if bar then ns:RegisterFadeTarget(bar) end
    end
    -- Catch any WoW: Forever Edit Mode totem / cooldown bars by system name.
    local function RegisterEditModeCombatBars()
        local systems = EditModeManagerFrame and EditModeManagerFrame.registeredSystemFrames
        if not systems then return end
        for _, f in ipairs(systems) do
            local name = ((f.GetName and f:GetName()) or f.systemNameString or ""):lower()
            local sysName = (f.systemNameString or ""):lower()
            if name:find("totem") or sysName:find("totem")
                or name:find("multicast") or sysName:find("multicast")
                or name:find("cooldownviewer") or sysName:find("cooldown") then
                ns:RegisterFadeTarget(f)
            end
        end
    end
    pcall(RegisterEditModeCombatBars)
    C_Timer.After(1, function() pcall(RegisterEditModeCombatBars) end)
    ns:UpdateCombatVisibility()

    EventRegistry:RegisterCallback("EditMode.Enter", function() ns:UpdateCombatVisibility() end, fadeTargets)
    EventRegistry:RegisterCallback("EditMode.Exit", function() ns:UpdateCombatVisibility() end, fadeTargets)

    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    watcher:RegisterEvent("PLAYER_TARGET_CHANGED")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:RegisterEvent("SPELL_UPDATE_COOLDOWN")
    watcher:RegisterEvent("BAG_UPDATE_COOLDOWN")
    watcher:SetScript("OnEvent", function(_, event)
        if event == "SPELL_UPDATE_COOLDOWN" or event == "BAG_UPDATE_COOLDOWN" then
            for _, cd in ipairs(cooldownFrames) do
                if not cd.tokyoCDRegionsStyled then
                    StyleCooldownRegions(cd)
                end
            end
            return
        end
        ns:UpdateCombatVisibility()
    end)

    -- Mouseover reveal. The buttons take the mouse, so the holder's own OnEnter never
    -- fires; poll IsMouseOver instead (cheap, 5x a second) only when combatFade is on.
    local hovered = {}
    local acc = 0
    watcher:SetScript("OnUpdate", function(_, elapsed)
        if not (TokyoNightUIDB and TokyoNightUIDB.combatFade) then return end
        acc = acc + elapsed
        if acc < 0.2 then return end
        acc = 0
        for _, bar in ipairs(fadeTargets) do
            local over = bar:IsVisible() and bar:IsMouseOver(4, -4, -4, 4)
            if over and not hovered[bar] then
                hovered[bar] = true
                ns:FadeFrame(bar, 1.0, 0.12)
            elseif not over and hovered[bar] then
                hovered[bar] = nil
                ns:UpdateCombatVisibility()
            end
        end
    end)
end
