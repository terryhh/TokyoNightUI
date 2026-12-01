local _, ns = ...

local function HideRegion(region)
    if region then
        region:SetAlpha(0)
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

    ns:ApplyBackdrop(btn, t.bg, t.border)

    -- Strip Blizzard's frame art. Modern buttons add SlotArt/SlotBackground and a
    -- rounded IconMask; classic ones use NormalTexture/Border.
    HideRegion(btn.NormalTexture or btn:GetNormalTexture())
    HideRegion(btn.Border or (name and _G[name .. "Border"]))
    HideRegion(btn.SlotArt)
    HideRegion(btn.SlotBackground)
    HideRegion(btn.RightDivider)
    HideRegion(btn.BottomDivider)
    HideRegion(name and _G[name .. "FloatingBG"])

    if icon then
        if btn.IconMask and icon.RemoveMaskTexture then
            icon:RemoveMaskTexture(btn.IconMask)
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
        hotkey:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -2, -2)
        hotkey:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])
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
end

-- Bar decorations (gryphons, border, background) on the main bar.
local function StripBarArt()
    for _, bar in ipairs({ MainActionBar, MainMenuBar }) do
        if bar then
            HideRegion(bar.EndCaps)
            HideRegion(bar.BorderArt)
            HideRegion(bar.Background)
            HideRegion(bar.ActionBarPageNumber)
        end
    end
    -- Classic art frames
    HideRegion(MainMenuBarArtFrame and MainMenuBarArtFrame.LeftEndCap)
    HideRegion(MainMenuBarArtFrame and MainMenuBarArtFrame.RightEndCap)
    HideRegion(MainMenuBarArtFrameBackground)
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
            local keepShown = bar:IsVisible() and bar:IsMouseOver(4, -4, -4, 4)
            ns:FadeFrame(bar, (shouldFade and not keepShown) and idle or 1.0, 0.25)
        end
    end

end

-- Bar blocks ------------------------------------------------------------------
-- Blizzard's own buttons are reparented into gap-free blocks we position, the way
-- Dominos does it. Keybinds keep working because bindings target buttons by name.
-- Layout only happens out of combat; anything requested in combat waits for it.

local blocks = {}


-- spec: { name, key, label, groups = { {prefix, count}... }, size, gap,
--         vertical (groups become columns), showGrid, point = {p, x, y} }
local function LayoutBlock(b)
    if InCombatLockdown() then
        b.pendingLayout = true
        return
    end
    b.pendingLayout = nil
    local spec = b.spec
    local size, gap = spec.size, spec.gap
    local longest = 0
    for _, g in ipairs(spec.groups) do longest = math.max(longest, g[2]) end
    local n = #spec.groups
    local cols = spec.columns or longest
    local along = cols * size + (cols - 1) * gap
    local across = n * size + (n - 1) * gap
    if spec.vertical then b:SetSize(across, along) else b:SetSize(along, across) end

    for gi, g in ipairs(spec.groups) do
        local start = g[3] or 1
        for i = 1, g[2] do
            local btn = _G[g[1] .. (start + i - 1)]
            if btn then
                btn:SetParent(b)
                btn:SetScale(1)
                btn:SetSize(size, size)
                btn:ClearAllPoints()
                local a = ((spec.colOffset or 0) + i - 1) * (size + gap)
                local c = (gi - 1) * (size + gap)
                if spec.vertical then
                    btn:SetPoint("TOPRIGHT", b, "TOPRIGHT", -c, -a)
                elseif spec.alignRight then
                    btn:SetPoint("TOPRIGHT", b, "TOPRIGHT", -((g[2] - i) * (size + gap)), -c)
                else
                    btn:SetPoint("TOPLEFT", b, "TOPLEFT", a, -c)
                end
                if spec.showGrid then
                    -- Keep empty slots visible so the block stays a solid rectangle. Set the
                    -- secure attribute directly; calling Blizzard's SetShowGrid from addon
                    -- code taints the button.
                    local grid = btn:GetAttribute("showgrid") or 0
                    if bit and bit.bor then grid = bit.bor(grid, 1) else grid = math.max(grid, 1) end
                    btn:SetAttribute("showgrid", grid)
                    btn:Show()
                end
            end
        end
    end
end

local function BuildBlock(spec)
    local b = CreateFrame("Frame", spec.name, UIParent, "SecureHandlerStateTemplate")
    b.spec = spec
    -- Empty tiles that fill out a short row (e.g. 10 pet buttons on a 12-column grid),
    -- styled like empty action slots. Plain frames of ours, so no secure concerns.
    if spec.placeholders then
        local t = ns:GetTheme()
        for _, col in ipairs(spec.placeholders) do
            local ph = CreateFrame("Frame", nil, b, "BackdropTemplate")
            ph:SetSize(spec.size, spec.size)
            ph:SetPoint("TOPLEFT", b, "TOPLEFT", (col - 1) * (spec.size + spec.gap), 0)
            ns:ApplyBackdrop(ph, t.bg, t.border)
        end
    end
    ns:RestorePosition(b, spec.key, spec.point[1], UIParent, spec.relPoint or spec.point[1], spec.point[2], spec.point[3])
    ns:MakeMovable(b, spec.key, spec.label)
    if spec.visibility then
        RegisterStateDriver(b, "visibility", spec.visibility)
    end
    LayoutBlock(b)
    blocks[#blocks + 1] = b
    return b
end

local function RelayoutAll()
    for _, b in ipairs(blocks) do LayoutBlock(b) end
end


-- Dock ------------------------------------------------------------------------
-- A small TokyoNight dock at the bottom right: [bag + free slots] [menu]. The menu
-- button shows/hides Blizzard's own micro menu, left where Edit Mode places it.
local dock, microButtons

-- Older clients list micro buttons in MICRO_BUTTONS; modern ones only parent them to
-- MicroMenu (ordered by layoutIndex). Captured once, before we reparent them.
local function CollectMicroButtons()
    if microButtons then return microButtons end
    microButtons = {}
    if MICRO_BUTTONS then
        for _, name in ipairs(MICRO_BUTTONS) do
            if _G[name] then table.insert(microButtons, _G[name]) end
        end
    elseif MicroMenu then
        for _, child in ipairs({ MicroMenu:GetChildren() }) do
            if child:IsObjectType("Button") then table.insert(microButtons, child) end
        end
        table.sort(microButtons, function(a, b) return (a.layoutIndex or 0) < (b.layoutIndex or 0) end)
    end
    return microButtons
end

-- The micro menu stays Blizzard's (placed with Edit Mode); the dock's menu button
-- just shows or hides it. Moving its buttons breaks Blizzard's own menu layout.
local microShown = false
local function SetMicroMenuShown(show)
    microShown = show
    if not MicroMenuContainer then return end
    MicroMenuContainer:SetAlpha(show and 1 or 0)
    for _, btn in ipairs(CollectMicroButtons()) do
        btn:EnableMouse(show)
    end
end

local function FreeBagSlots()
    local free, total = 0, 0
    if not C_Container then return 0, 0 end
    for bag = 0, 4 do
        free = free + (C_Container.GetContainerNumFreeSlots(bag) or 0)
        total = total + (C_Container.GetContainerNumSlots(bag) or 0)
    end
    return free, total
end

local function MakeDockButton(parent, size)
    local t = ns:GetTheme()
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(size, size)
    ns:ApplyBackdrop(b, t.bgAlt, t.border)
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1) end)
    b:HookScript("OnLeave", function(self) self:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1) end)
    return b
end

local function BuildDock()
    local t = ns:GetTheme()
    dock = CreateFrame("Frame", "TokyoNightDock", UIParent, "BackdropTemplate")
    dock:SetSize(2 * 30 + 3 * 4, 38)
    ns:ApplyBackdrop(dock, t.bg, t.border)
    ns:RestorePosition(dock, "Dock", "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -6, 6)
    ns:MakeMovable(dock, "Dock", "Dock")

    -- Bag button: icon + free-slot count; opens the all-in-one bag.
    local bag = MakeDockButton(dock, 30)
    bag:SetPoint("LEFT", dock, "LEFT", 4, 0)
    local icon = bag:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local freeText = bag:CreateFontString(nil, "OVERLAY")
    ns:StyleNumberText(freeText, 10)
    freeText:SetPoint("BOTTOMRIGHT", -1, 1)
    bag:SetScript("OnClick", function()
        if ns.ToggleBags then ns:ToggleBags() elseif ToggleAllBags then ToggleAllBags() end
    end)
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
        SetMicroMenuShown(not microShown)
    end)
    menu:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine("Game Menu", t.text[1], t.text[2], t.text[3])
        GameTooltip:AddLine("Shows Blizzard's menu buttons (character, spellbook, talents...). Place them with Edit Mode.", t.textMuted[1], t.textMuted[2], t.textMuted[3], true)
        GameTooltip:Show()
    end)
    menu:HookScript("OnLeave", function() GameTooltip:Hide() end)

    SetMicroMenuShown(false)
    -- Edit Mode needs the menu visible to place it; restore our state afterwards.
    -- (EventRegistry callbacks run isolated, so they don't taint Edit Mode itself.)
    if EventRegistry then
        EventRegistry:RegisterCallback("EditMode.Enter", function()
            if MicroMenuContainer then MicroMenuContainer:SetAlpha(1) end
        end, dock)
        EventRegistry:RegisterCallback("EditMode.Exit", function() SetMicroMenuShown(microShown) end, dock)
    end

    -- The dock's bag button replaces the backpack button.
    -- Blizzard's bag bar is replaced by the dock (bag slots live in the bag window).
    ns:KeepHidden(BagsBar)
    ns:KeepHidden(MainMenuBarBackpackButton)
end

local function BuildAllBlocks()
    local size = TokyoNightUIDB.barButtonSize or 34
    local gap = TokyoNightUIDB.barSpacing or 2
    local small = math.floor(size * 0.76 + 0.5)
    local L = ns.layout

    -- Two 3x12 sets side by side, a small split between them:
    --   left:  bar 3 / bar 2 / bar 1 (top to bottom)    right: bar 6 / bar 5 / bar 4
    local sep = L.blockSep
    BuildBlock({
        name = "TokyoNightActionBlock", key = "ActionBlock", label = "Bars 1-3",
        groups = { { "MultiBarBottomRightButton", 12 }, { "MultiBarBottomLeftButton", 12 }, { "ActionButton", 12 } },
        size = size, gap = gap, showGrid = true,
        point = { "BOTTOMRIGHT", -sep / 2, L.bars[3] }, relPoint = "BOTTOM",
    })
    BuildBlock({
        name = "TokyoNightActionBlock2", key = "ActionBlock2", label = "Bars 4-6",
        groups = { { "MultiBar5Button", 12 }, { "MultiBarLeftButton", 12 }, { "MultiBarRightButton", 12 } },
        size = size, gap = gap, showGrid = true,
        point = { "BOTTOMLEFT", sep / 2, L.bars[3] }, relPoint = "BOTTOM",
    })
    -- No paging driver: with no "actionpage" set by us, Blizzard's buttons work out the
    -- page themselves (stances, vehicles, Shift+number) and refresh on their own events.
    -- Setting it from addon code tainted the buttons' cooldown updates in combat.
    local mainHeight = 3 * size + 2 * gap

    -- Pet and stance bars stay Blizzard's (placed and sized in Edit Mode); their
    -- buttons are restyled above with the rest.

    -- Bars 7-8 (if switched on) become 3x4 wings outside the two sets.
    local extra = {}
    for i = 6, 7 do
        local bar = _G["MultiBar" .. i]
        if bar and bar:IsShown() then table.insert(extra, "MultiBar" .. i .. "Button") end
    end
    local wingWidth = 4 * size + 3 * gap
    for idx, prefix in ipairs(extra) do
        local left = (idx % 2 == 1)
        local ring = math.floor((idx - 1) / 2)
        local offset = L.barsEdge + gap + ring * (wingWidth + gap)
        BuildBlock({
            name = "TokyoNightWing" .. idx, key = "Wing" .. idx, label = "Bar " .. (idx + 6),
            groups = { { prefix, 4, 1 }, { prefix, 4, 5 }, { prefix, 4, 9 } },
            size = size, gap = gap, showGrid = true,
            point = { left and "BOTTOMRIGHT" or "BOTTOMLEFT", left and -offset or offset, L.bars[3] },
            relPoint = "BOTTOM",
        })
    end

    -- The emptied Blizzard bar frames stay where Edit Mode keeps them (their art is
    -- stripped, so they're invisible); moving them breaks Edit Mode.

    -- Edit Mode re-anchors buttons onto its bars when it lays them out; put them back.
    for _, bar in ipairs({ MainActionBar, MainMenuBar, MultiBarBottomLeft, MultiBarBottomRight,
                           MultiBarRight, MultiBarLeft, MultiBar5, MultiBar6, MultiBar7, StanceBar, PetActionBar }) do
        if bar and bar.UpdateGridLayout then
            hooksecurefunc(bar, "UpdateGridLayout", RelayoutAll)
        end
    end

    local ok, err = pcall(BuildDock)
    if not ok then ns:Print("Dock failed: " .. tostring(err)) end

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", function()
        for _, b in ipairs(blocks) do
            if b.pendingLayout then LayoutBlock(b) end
        end
    end)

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

    local function Build()
        local ok, err = pcall(BuildAllBlocks)
        if not ok then ns:Print("Action bar layout failed: " .. tostring(err)) end
        ns:UpdateCombatVisibility()
    end

    if TokyoNightUIDB.manageActionBars then
        if InCombatLockdown() then
            ns:Print("Action bars will be set up after combat.")
            local wait = CreateFrame("Frame")
            wait:RegisterEvent("PLAYER_REGEN_ENABLED")
            wait:SetScript("OnEvent", function(self)
                self:UnregisterAllEvents()
                Build()
            end)
        else
            Build()
        end
    else
        for _, name in ipairs({ "MultiBarRight", "MultiBarLeft", "MicroMenuContainer", "BagsBar" }) do
            if _G[name] then table.insert(fadeTargets, _G[name]) end
        end
    end

    local watcher = CreateFrame("Frame")
    watcher:RegisterEvent("PLAYER_REGEN_DISABLED")
    watcher:RegisterEvent("PLAYER_REGEN_ENABLED")
    watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
    watcher:SetScript("OnEvent", function()
        ns:UpdateCombatVisibility()
    end)

    -- Mouseover reveal. The buttons take the mouse, so the holder's own OnEnter never
    -- fires; poll IsMouseOver instead (cheap, 5x a second).
    local hovered = {}
    local acc = 0
    watcher:SetScript("OnUpdate", function(_, elapsed)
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
