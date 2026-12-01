local addonName, ns = ...

local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.version = (GetMeta and GetMeta(addonName, "Version")) or "dev"
if ns.version:find("@", 1, true) then ns.version = "dev" end

ns.PREFIX = "|cff7aa2f7TokyoNightUI:|r "
function ns:Print(msg)
    print(ns.PREFIX .. tostring(msg))
end

ns.themes = {
    tokyonight = {
        name = "TokyoNight Storm",
        bg = { 0.10, 0.11, 0.15, 0.92 },        -- #1a1b26
        bgAlt = { 0.14, 0.16, 0.23, 0.96 },     -- #24283b
        border = { 0.25, 0.28, 0.41, 1.0 },     -- #414868
        accent = { 0.48, 0.64, 0.97, 1.0 },     -- #7aa2f7 (Tokyo Blue)
        secondary = { 0.73, 0.60, 0.97, 1.0 },  -- #bb9af7 (Tokyo Purple)
        cyan = { 0.49, 0.81, 1.00, 1.0 },       -- #7dcfff (Tokyo Cyan)
        green = { 0.62, 0.81, 0.42, 1.0 },      -- #9ece6a (Tokyo Green)
        amber = { 0.88, 0.69, 0.41, 1.0 },      -- #e0af68 (Tokyo Amber)
        red = { 0.97, 0.46, 0.56, 1.0 },        -- #f7768e (Tokyo Red)
        text = { 0.75, 0.79, 0.96, 1.0 },       -- #c0caf5 (Tokyo Foreground)
        textMuted = { 0.34, 0.37, 0.54, 1.0 },  -- #565f89 (Tokyo Comment)
    },
    obsidian = {
        name = "Obsidian Glass",
        bg = { 0.05, 0.06, 0.08, 0.90 },
        bgAlt = { 0.09, 0.11, 0.15, 0.95 },
        border = { 0.20, 0.25, 0.34, 1.0 },
        accent = { 0.22, 0.74, 0.97, 1.0 },
        secondary = { 0.55, 0.75, 0.98, 1.0 },
        cyan = { 0.22, 0.74, 0.97, 1.0 },
        green = { 0.20, 0.83, 0.60, 1.0 },
        amber = { 0.96, 0.65, 0.15, 1.0 },
        red = { 0.92, 0.28, 0.25, 1.0 },
        text = { 0.96, 0.97, 0.99, 1.0 },
        textMuted = { 0.60, 0.66, 0.75, 1.0 },
    },
    daybreak = {
        name = "Warm Daybreak",
        bg = { 0.14, 0.12, 0.11, 0.90 },
        bgAlt = { 0.20, 0.17, 0.15, 0.95 },
        border = { 0.42, 0.35, 0.29, 1.0 },
        accent = { 0.96, 0.62, 0.25, 1.0 },
        secondary = { 0.92, 0.48, 0.35, 1.0 },
        cyan = { 0.96, 0.75, 0.40, 1.0 },
        green = { 0.45, 0.78, 0.52, 1.0 },
        amber = { 0.96, 0.62, 0.25, 1.0 },
        red = { 0.88, 0.32, 0.28, 1.0 },
        text = { 0.98, 0.95, 0.90, 1.0 },
        textMuted = { 0.76, 0.70, 0.63, 1.0 },
    }
}

local defaults = {
    theme = "tokyonight",
    styleChat = true,
    chatTimestamps = true,
    chatFontSize = 13,
    combatFade = true,
    idleOpacity = 0.18,
    showNameplates = true,
    showGroupFrames = true,
    showAuras = true,
    showAllInOneBag = true,
    styleTooltips = true,
    autoCompareGear = true,
    showCooldownHUD = true,
    showSwingTimer = true,
    autoSellJunk = true,
    autoRepair = true,
    useGuildRepair = true,
    fastLoot = true,
    afkDim = true,
    gridSnap = 8,
    locked = true,
    positions = {},
}

ns.media = {
    flat = "Interface\\Buttons\\WHITE8X8",
    bar = "Interface\\TargetingFrame\\UI-StatusBar",
    font = STANDARD_TEXT_FONT,
}

function ns:GetTheme()
    local key = (TokyoNightUIDB and TokyoNightUIDB.theme) or "tokyonight"
    return ns.themes[key] or ns.themes.tokyonight
end

function ns:ApplyBackdrop(frame, bgOverride, borderOverride)
    if not frame then return end
    if not frame.SetBackdrop then
        Mixin(frame, BackdropTemplateMixin)
        -- BackdropTemplate wires OnSizeChanged itself; a manual Mixin does not,
        -- so the backdrop would never resize with the frame.
        frame:HookScript("OnSizeChanged", frame.OnBackdropSizeChanged)
    end
    if frame.NineSlice then
        frame.NineSlice:SetAlpha(0)
    end
    frame:SetBackdrop({
        bgFile = ns.media.flat,
        edgeFile = ns.media.flat,
        tile = false,
        edgeSize = 1,
        insets = { left = 0, right = 0, top = 0, bottom = 0 }
    })
    local t = ns:GetTheme()
    local bg = bgOverride or t.bg
    local border = borderOverride or t.border
    frame:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.92)
    frame:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1.0)
    frame.tokyoStyled = true
end

function ns:GetQualityColor(quality)
    local t = ns:GetTheme()
    if quality == 2 then return t.green[1], t.green[2], t.green[3]
    elseif quality == 3 then return t.accent[1], t.accent[2], t.accent[3]
    elseif quality == 4 then return t.secondary[1], t.secondary[2], t.secondary[3]
    elseif quality == 5 then return t.amber[1], t.amber[2], t.amber[3]
    elseif quality == 0 then return t.textMuted[1], t.textMuted[2], t.textMuted[3]
    end
    return t.border[1], t.border[2], t.border[3]
end

function ns:GetPlayerClassColor()
    local _, classFile = UnitClass("player")
    if classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] then
        local c = RAID_CLASS_COLORS[classFile]
        return c.r, c.g, c.b
    end
    local t = ns:GetTheme()
    return t.accent[1], t.accent[2], t.accent[3]
end

function ns:GetUnitColor(unit)
    local t = ns:GetTheme()
    if not UnitExists(unit) then return 0.34, 0.37, 0.54 end
    if UnitIsPlayer(unit) then
        local _, classFile = UnitClass(unit)
        if classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile] then
            local c = RAID_CLASS_COLORS[classFile]
            return c.r, c.g, c.b
        end
    end
    if UnitIsTapDenied(unit) then return 0.34, 0.37, 0.54 end
    local reaction = UnitReaction(unit, "player")
    if reaction then
        if reaction >= 5 then return t.green[1], t.green[2], t.green[3]
        elseif reaction == 4 then return t.amber[1], t.amber[2], t.amber[3]
        else return t.red[1], t.red[2], t.red[3] end
    end
    return t.accent[1], t.accent[2], t.accent[3]
end

function ns:FormatShortValue(val)
    if not val then return "" end
    local ok, result = pcall(function()
        if val >= 1000000 then
            return string.format("%.1fm", val / 1000000)
        elseif val >= 1000 then
            return string.format("%.1fk", val / 1000)
        end
        return tostring(val)
    end)
    return ok and result or ""
end

-- Alpha-only fader. Blizzard's UIFrameFade calls frame:Show(), which raises
-- ADDON_ACTION_BLOCKED on protected frames (action bars, unit buttons) in combat.
local fading = {}
local fadeDriver = CreateFrame("Frame")
fadeDriver:Hide()
fadeDriver:SetScript("OnUpdate", function(self, elapsed)
    local active = false
    for frame, info in pairs(fading) do
        info.t = info.t + elapsed
        local p = math.min(1, info.t / info.dur)
        frame:SetAlpha(info.from + (info.to - info.from) * p)
        if p >= 1 then
            fading[frame] = nil
        else
            active = true
        end
    end
    if not active then self:Hide() end
end)

function ns:FadeFrame(frame, targetAlpha, duration)
    if not frame then return end
    local current = frame:GetAlpha()
    if math.abs(current - targetAlpha) < 0.02 then
        fading[frame] = nil
        frame:SetAlpha(targetAlpha)
        return
    end
    fading[frame] = { from = current, to = targetAlpha, t = 0, dur = duration or 0.25 }
    fadeDriver:Show()
end

function ns:MakeMovable(frame, key, displayName)
    local t = ns:GetTheme()
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)

    -- The overlay owns dragging, so holder frames that don't take mouse input
    -- (aura rows, raid grid, cast bar) can still be moved.
    local overlay = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    overlay:SetAllPoints(frame)
    overlay:SetFrameStrata("DIALOG")
    overlay:EnableMouse(true)
    overlay:RegisterForDrag("LeftButton")
    ns:ApplyBackdrop(overlay, { t.accent[1], t.accent[2], t.accent[3], 0.25 }, t.accent)
    overlay:Hide()

    local label = overlay:CreateFontString(nil, "OVERLAY")
    label:SetFont(ns.media.font, 11, "OUTLINE")
    label:SetPoint("CENTER")
    label:SetText(displayName or key)
    label:SetTextColor(t.text[1], t.text[2], t.text[3])

    frame.moveOverlay = overlay

    overlay:SetScript("OnDragStart", function()
        if not InCombatLockdown() and not TokyoNightUIDB.locked then
            frame:StartMoving()
        end
    end)

    overlay:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        if InCombatLockdown() then return end
        local snap = TokyoNightUIDB.gridSnap or 8
        local point, _, relPoint, x, y = frame:GetPoint()
        if snap > 1 then
            x = math.floor((x / snap) + 0.5) * snap
            y = math.floor((y / snap) + 0.5) * snap
        end
        frame:ClearAllPoints()
        frame:SetPoint(point, UIParent, relPoint, x, y)
        TokyoNightUIDB.positions[key] = { point = point, relPoint = relPoint, x = x, y = y }
    end)

    ns.movableFrames = ns.movableFrames or {}
    ns.movableFrames[key] = frame
end

function ns:RestorePosition(frame, key, defPoint, defRelFrame, defRelPoint, defX, defY)
    frame:ClearAllPoints()
    local saved = TokyoNightUIDB and TokyoNightUIDB.positions and TokyoNightUIDB.positions[key]
    if saved and saved.point then
        frame:SetPoint(saved.point, UIParent, saved.relPoint or saved.point, saved.x or 0, saved.y or 0)
    else
        frame:SetPoint(defPoint, defRelFrame or UIParent, defRelPoint or defPoint, defX or 0, defY or 0)
    end
end

function ns:ToggleMoveMode()
    if InCombatLockdown() then
        ns:Print("Cannot unlock frames during combat.")
        return
    end
    TokyoNightUIDB.locked = not TokyoNightUIDB.locked
    local locked = TokyoNightUIDB.locked
    for _, f in pairs(ns.movableFrames or {}) do
        if locked then
            if f.moveOverlay then f.moveOverlay:Hide() end
            if f.tokyoUnitWatch then
                RegisterUnitWatch(f)
            elseif f.tokyoShownForMove then
                f:Hide()
            end
            f.tokyoShownForMove = nil
        else
            if f.moveOverlay then f.moveOverlay:Show() end
            -- Show empty frames (no target, no pet, cast bar idle) so they can be placed.
            if f.tokyoUnitWatch then
                UnregisterUnitWatch(f)
                f:Show()
            elseif not f:IsShown() then
                f.tokyoShownForMove = true
                f:Show()
            end
        end
    end
    if locked then
        ns:Print("Layout locked and saved.")
    else
        ns:Print("Layout unlocked (8px grid snap). Drag frames, then type |cff7dcfff/tnui unlock|r to lock.")
    end
end

function ns:SellJunk()
    local total = 0
    for bag = 0, 4 do
        local slots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.quality == Enum.ItemQuality.Poor and not info.hasNoValue and not info.isLocked then
                local sellPrice = select(11, GetItemInfo(info.itemID))
                if sellPrice and sellPrice > 0 then
                    total = total + sellPrice * (info.stackCount or 1)
                end
                C_Container.UseContainerItem(bag, slot)
            end
        end
    end
    if total > 0 then
        ns:Print("Sold grey junk for " .. GetCoinTextureString(total))
    end
end

local function AutoRepair()
    if not CanMerchantRepair() then return end
    local cost, canRepair = GetRepairAllCost()
    if not canRepair or cost <= 0 then return end
    if TokyoNightUIDB.useGuildRepair and IsInGuild() and CanGuildBankRepair and CanGuildBankRepair() then
        local guildMoney = GetGuildBankWithdrawMoney()
        if guildMoney == -1 or guildMoney >= cost then
            RepairAllItems(true)
            ns:Print("Repaired gear for " .. GetCoinTextureString(cost) .. " (guild bank)")
            return
        end
    end
    if GetMoney() >= cost then
        RepairAllItems(false)
        ns:Print("Repaired gear for " .. GetCoinTextureString(cost))
    else
        ns:Print("Not enough gold to repair (" .. GetCoinTextureString(cost) .. " needed).")
    end
end

local bootFrame = CreateFrame("Frame")
bootFrame:RegisterEvent("ADDON_LOADED")
bootFrame:RegisterEvent("MERCHANT_SHOW")
bootFrame:RegisterEvent("LOOT_READY")

bootFrame:SetScript("OnEvent", function(self, event, arg1)
    if event == "ADDON_LOADED" and arg1 == addonName then
        self:UnregisterEvent("ADDON_LOADED")
        TokyoNightUIDB = TokyoNightUIDB or {}
        for k, v in pairs(defaults) do
            if TokyoNightUIDB[k] == nil then
                TokyoNightUIDB[k] = v
            end
        end
        TokyoNightUIDB.positions = TokyoNightUIDB.positions or {}
        -- Always start locked; a stale "unlocked" flag would leave drag overlays hidden but active.
        TokyoNightUIDB.locked = true

        local modules = {
            "InitChat", "InitUnitFrames", "InitAuras", "InitGroupFrames", "InitNameplates",
            "InitActionBars", "InitCooldowns", "InitBags", "InitTooltips", "InitHUD",
        }
        for _, fn in ipairs(modules) do
            if ns[fn] then
                local ok, err = pcall(ns[fn], ns)
                if not ok then
                    ns:Print("|cfff7768e" .. fn .. " failed:|r " .. tostring(err))
                end
            end
        end

        print("|cff7aa2f7TokyoNight|r|cffbb9af7UI|r |cff9ece6a" .. ns.version .. "|r loaded. Type |cff7dcfff/tnui|r for settings or |cff7dcfff/tnui unlock|r to move.")
    elseif event == "MERCHANT_SHOW" then
        if TokyoNightUIDB.autoSellJunk then ns:SellJunk() end
        if TokyoNightUIDB.autoRepair then AutoRepair() end
    elseif event == "LOOT_READY" then
        if TokyoNightUIDB.fastLoot and GetCVarBool("autoLootDefault") ~= IsModifiedClick("AUTOLOOTTOGGLE") then
            for i = GetNumLootItems(), 1, -1 do
                LootSlot(i)
            end
        end
    end
end)

local function OpenConfigPanel()
    if ns.configPanel then
        ns.configPanel:Show()
        return
    end
    local t = ns:GetTheme()
    local f = CreateFrame("Frame", "TokyoNightUIConfigPanel", UIParent, "BackdropTemplate")
    f:SetSize(440, 616)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    ns:ApplyBackdrop(f, t.bg, t.accent)
    tinsert(UISpecialFrames, "TokyoNightUIConfigPanel")

    local header = f:CreateFontString(nil, "OVERLAY")
    header:SetFont(ns.media.font, 15, "OUTLINE")
    header:SetPoint("TOPLEFT", 16, -14)
    header:SetText("|cff7aa2f7TokyoNight|r|cffbb9af7UI|r — Control Center")

    local sub = f:CreateFontString(nil, "OVERLAY")
    sub:SetFont(ns.media.font, 11, "")
    sub:SetPoint("TOPLEFT", 16, -34)
    sub:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])
    sub:SetText("TokyoNight Storm • One-Bag • Central Auras • Raid Grid • Auto-Compare")

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -4, -4)

    local themeLbl = f:CreateFontString(nil, "OVERLAY")
    themeLbl:SetFont(ns.media.font, 12, "OUTLINE")
    themeLbl:SetPoint("TOPLEFT", 16, -60)
    themeLbl:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])
    themeLbl:SetText("Visual Theme:")

    local themeKeys = { "tokyonight", "obsidian", "daybreak" }
    for idx, tKey in ipairs(themeKeys) do
        local btn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        btn:SetSize(128, 24)
        btn:SetPoint("TOPLEFT", 16 + ((idx - 1) * 136), -78)
        btn:SetText(ns.themes[tKey].name)
        btn:SetScript("OnClick", function()
            TokyoNightUIDB.theme = tKey
            ns:Print("Theme switched to " .. ns.themes[tKey].name .. ". Click |cff7dcfffReload UI|r to apply.")
        end)
    end

    local toggles = {
        { key = "showAllInOneBag", label = "Unified All-in-One Bag with Search & Quality Borders" },
        { key = "showAuras", label = "Centralized Player Buffs & Target Debuffs above frames" },
        { key = "showGroupFrames", label = "Unified Party & 10/25/40-Man Raid Grid" },
        { key = "styleTooltips", label = "TokyoNight Mouseover Tooltips (Quests, Units & Items)" },
        { key = "autoCompareGear", label = "Auto-Compare Equipped Gear on Hover (no Shift needed)" },
        { key = "styleChat", label = "TokyoNight Chat Frame, EditBox & Channel Colors" },
        { key = "combatFade", label = "Dynamic Combat Fade (hide clutter until combat)" },
        { key = "showCooldownHUD", label = "Center Cooldown Tracker" },
        { key = "showSwingTimer", label = "Auto-Attack / Shoot Swing Timer" },
        { key = "showNameplates", label = "TokyoNight Nameplates" },
        { key = "chatTimestamps", label = "Chat Timestamps" },
        { key = "afkDim", label = "Cinematic AFK Screen" },
        { key = "autoSellJunk", label = "Auto-sell grey items at vendors" },
        { key = "autoRepair", label = "Auto-repair at vendors (guild bank first)" },
        { key = "fastLoot", label = "Fast auto-loot" },
    }

    for i, opt in ipairs(toggles) do
        local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
        cb:SetPoint("TOPLEFT", 14, -112 - ((i - 1) * 28))
        cb:SetChecked(TokyoNightUIDB[opt.key])
        cb.text:SetText(opt.label)
        cb.text:SetTextColor(t.text[1], t.text[2], t.text[3])
        cb.text:SetFont(ns.media.font, 12, "")
        cb:SetScript("OnClick", function(self)
            TokyoNightUIDB[opt.key] = self:GetChecked()
            if ns.UpdateCombatVisibility then ns:UpdateCombatVisibility() end
        end)
    end

    local note = f:CreateFontString(nil, "OVERLAY")
    note:SetFont(ns.media.font, 10, "")
    note:SetPoint("BOTTOMLEFT", 16, 52)
    note:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])
    note:SetText("Module and theme changes take effect after Reload UI.")

    local reloadBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    reloadBtn:SetSize(96, 22)
    reloadBtn:SetPoint("BOTTOMRIGHT", -16, 48)
    reloadBtn:SetText("Reload UI")
    reloadBtn:SetScript("OnClick", ReloadUI)

    local unlockBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    unlockBtn:SetSize(128, 28)
    unlockBtn:SetPoint("BOTTOMLEFT", 16, 16)
    unlockBtn:SetText("Unlock / Lock Grid")
    unlockBtn:SetScript("OnClick", function() ns:ToggleMoveMode() end)

    local testBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    testBtn:SetSize(128, 28)
    testBtn:SetPoint("BOTTOM", 0, 16)
    testBtn:SetText("Preview Cast/HUD")
    testBtn:SetScript("OnClick", function()
        if ns.TriggerPreview then ns:TriggerPreview() end
    end)

    local resetBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    resetBtn:SetSize(128, 28)
    resetBtn:SetPoint("BOTTOMRIGHT", -16, 16)
    resetBtn:SetText("Reset Layout")
    resetBtn:SetScript("OnClick", function()
        if InCombatLockdown() then return end
        TokyoNightUIDB.positions = {}
        ReloadUI()
    end)

    ns.configPanel = f
end

SLASH_TOKYONIGHTUI1 = "/tnui"
SLASH_TOKYONIGHTUI2 = "/tokyonightui"
SlashCmdList["TOKYONIGHTUI"] = function(msg)
    msg = strtrim(msg or ""):lower()
    if msg == "unlock" or msg == "lock" or msg == "move" then
        ns:ToggleMoveMode()
    elseif msg == "test" or msg == "preview" then
        if ns.TriggerPreview then ns:TriggerPreview() end
    elseif msg == "bags" or msg == "bag" then
        if ns.ToggleBags then ns:ToggleBags() end
    elseif msg == "version" then
        ns:Print("Version " .. ns.version)
    elseif msg == "reset" then
        if not InCombatLockdown() then
            TokyoNightUIDB.positions = {}
            ReloadUI()
        end
    else
        OpenConfigPanel()
    end
end
