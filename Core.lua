local addonName, ns = ...

ns.version = (C_AddOns and C_AddOns.GetAddOnMetadata(addonName, "Version")) or "dev"
if ns.version:find("@", 1, true) then ns.version = "dev" end

ns.GetItemInfo = C_Item.GetItemInfo
ns.GetCoinText = C_CurrencyInfo.GetCoinTextureString

function ns:IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) or false
end

ns.GAP = 3
ns.BUFFS_TOP = 6 + 20 + 6 -- Blizzard buffs: just under the statusline

-- Unit text: white with a thin outline, readable on the dimmed bar colours.
function ns:StyleUnitText(fs, size)
    fs:SetFont(ns.media.font, size, "OUTLINE")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.8)
    local t = ns:GetTheme()
    fs:SetTextColor(t.text[1], t.text[2], t.text[3])
end

-- Health fills are lightly dimmed so bright pastels stay calm under outlined text
-- without mixing navy into warm colours (which turns yellow/orange into brown).
ns.BAR_BLEND = 0.78
function ns:BarColor(r, g, b)
    local a = ns.BAR_BLEND
    return r * a, g * a, b * a
end

-- Close a window with Esc. Deliberately NOT via UISpecialFrames: Blizzard reads that list
-- when Esc opens the game menu, and an addon frame in it taints the menu, which then
-- breaks Edit Mode ("secret value ... tainted by TokyoNightUI").
-- Uses a separate non-protected listener frame (never EnableKeyboard on the window itself,
-- which breaks movement when the window contains SecureActionButtonTemplate children like
-- bag item slots) and disables itself automatically during combat lockdown.
function ns:CloseOnEscape(frame)
    local esc = CreateFrame("Frame", nil, UIParent)
    esc:Hide()
    esc:EnableKeyboard(true)
    esc:SetPropagateKeyboardInput(true)
    esc:RegisterEvent("PLAYER_REGEN_DISABLED")
    esc:RegisterEvent("PLAYER_REGEN_ENABLED")

    esc:SetScript("OnEvent", function(self, event)
        if event == "PLAYER_REGEN_DISABLED" then
            self:Hide()
        elseif event == "PLAYER_REGEN_ENABLED" and frame:IsShown() then
            self:SetPropagateKeyboardInput(true)
            self:Show()
        end
    end)

    esc:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown() then return end
        if key == "ESCAPE" then
            self:SetPropagateKeyboardInput(false)
            self:Hide()
            frame:Hide()
        else
            self:SetPropagateKeyboardInput(true)
        end
    end)

    frame:HookScript("OnShow", function()
        if not InCombatLockdown() then
            esc:SetPropagateKeyboardInput(true)
            esc:Show()
        end
    end)
    frame:HookScript("OnHide", function()
        esc:Hide()
    end)
end

-- Keep a (non-protected) Blizzard frame hidden without moving it or hooking it.
--   * Reparenting Edit Mode frames breaks Edit Mode's own layout code.
--   * Alpha alone gets undone by Blizzard's fade animations.
--   * HookScript on a Blizzard frame makes Blizzard's own handler run tainted, which
--     leaks into Edit Mode ("secret value ... tainted by TokyoNightUI").
-- So a tiny poll in our own code hides them again whenever Blizzard shows them, except
-- while Edit Mode is open (it shows its frames so they can be placed).
local keptHidden = {}
local keptAlpha = {}
local hider = CreateFrame("Frame")
hider:Hide()
local hiderElapsed = 0
hider:SetScript("OnUpdate", function(_, elapsed)
    hiderElapsed = hiderElapsed + elapsed
    if hiderElapsed < 0.25 then return end
    hiderElapsed = 0
    local inEditMode = EditModeManagerFrame and EditModeManagerFrame:IsShown()
    for _, f in ipairs(keptAlpha) do
        local target = inEditMode and 1 or 0
        if f:GetAlpha() ~= target then f:SetAlpha(target) end
    end
    if inEditMode then return end
    for _, f in ipairs(keptHidden) do
        if f:IsShown() then f:Hide() end
    end
end)

function ns:KeepHidden(frame)
    if not frame then return end
    if frame:IsProtected() then
        frame:SetAlpha(0)
        for _, f in ipairs(keptAlpha) do
            if f == frame then return end
        end
        table.insert(keptAlpha, frame)
        hider:Show()
        return
    end
    frame:Hide()
    for _, f in ipairs(keptHidden) do
        if f == frame then return end
    end
    table.insert(keptHidden, frame)
    hider:Show()
end

-- A 1px border drawn behind a frame (outset), for restyling Blizzard frames without
-- touching their own textures or scripts. Safe to call once per frame.
function ns:AddBorder(owner, color)
    local c = color or ns:GetTheme().border
    local b = CreateFrame("Frame", nil, owner, "BackdropTemplate")
    b:SetPoint("TOPLEFT", owner, "TOPLEFT", -1, 1)
    b:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", 1, -1)
    b:SetFrameLevel(math.max(0, owner:GetFrameLevel() - 1))
    b:SetBackdrop({ bgFile = ns.media.flat })
    b:SetBackdropColor(c[1], c[2], c[3], c[4] or 1)
    return b
end

ns.PREFIX = "|cff7aa2f7TokyoNightUI:|r "
function ns:Print(msg)
    print(ns.PREFIX .. tostring(msg))
end

ns.themes = {
    -- TokyoNight Moon (folke/tokyonight.nvim), the default.
    -- Slightly enriched blue channel so panels stay unmistakably Moon navy over game lighting.
    moon = {
        name = "TokyoNight Moon",
        bg = { 0.09, 0.12, 0.22, 0.94 },        -- deep Moon midnight-navy
        bgAlt = { 0.11, 0.15, 0.27, 0.97 },     -- Moon indigo panel
        highlight = { 0.16, 0.21, 0.37, 1.0 },  -- Moon indigo highlight
        border = { 0.27, 0.37, 0.62, 1.0 },     -- Moon blue-indigo border
        accent = { 0.51, 0.67, 1.00, 1.0 },     -- #82aaff blue
        secondary = { 0.75, 0.60, 1.00, 1.0 },  -- #c099ff magenta
        cyan = { 0.53, 0.88, 0.99, 1.0 },       -- #86e1fc cyan
        green = { 0.76, 0.91, 0.55, 1.0 },      -- #c3e88d green
        amber = { 1.00, 0.78, 0.47, 1.0 },      -- #ffc777 amber
        yellow = { 0.96, 0.92, 0.52, 1.0 },     -- #f5eb85 soft pastel yellow (Rogue)
        red = { 1.00, 0.46, 0.50, 1.0 },        -- #ff757f red
        orange = { 1.00, 0.59, 0.42, 1.0 },     -- #ff966c orange
        tan = { 0.78, 0.62, 0.46, 1.0 },        -- #c79e75 tan (Warrior)
        teal = { 0.31, 0.84, 0.75, 1.0 },       -- #4fd6be teal
        pink = { 0.99, 0.65, 0.92, 1.0 },       -- #fca7ea purple
        red1 = { 0.77, 0.23, 0.33, 1.0 },       -- #c53b53 red1
        blue1 = { 0.40, 0.74, 1.00, 1.0 },      -- #65bcff blue1
        text = { 0.78, 0.83, 0.96, 1.0 },       -- #c8d3f5 fg
        textMuted = { 0.39, 0.43, 0.65, 1.0 },  -- #636da6 comment
        dark = { 0.11, 0.12, 0.17, 1.0 },       -- #1b1d2b, text on coloured segments
        classColors = true,
    },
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
        yellow = { 0.93, 0.89, 0.50, 1.0 },     -- #ede380 soft pastel yellow (Rogue)
        red = { 0.97, 0.46, 0.56, 1.0 },        -- #f7768e (Tokyo Red)
        text = { 0.75, 0.79, 0.96, 1.0 },       -- #c0caf5 (Tokyo Foreground)
        textMuted = { 0.34, 0.37, 0.54, 1.0 },  -- #565f89 (Tokyo Comment)
        highlight = { 0.16, 0.18, 0.26, 1.0 },  -- #292e42
        orange = { 1.00, 0.62, 0.39, 1.0 },     -- #ff9e64
        tan = { 0.75, 0.60, 0.44, 1.0 },        -- #bf9970 (Warrior)
        teal = { 0.45, 0.85, 0.79, 1.0 },       -- #73daca
        pink = { 1.00, 0.00, 0.49, 1.0 },       -- #ff007c
        red1 = { 0.86, 0.29, 0.29, 1.0 },       -- #db4b4b
        blue1 = { 0.16, 0.76, 0.87, 1.0 },      -- #2ac3de
        dark = { 0.09, 0.09, 0.12, 1.0 },       -- #16161e
        classColors = true,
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
    theme = "moon",
    panelOpacity = 0.70,
    styleChat = true,
    chatTimestamps = true,
    chatFadeBackdrop = false,
    chatFontSize = 13,
    combatFade = false,
    idleOpacity = 0.18,
    hideMinimapHeader = true,
    fadeMinimapButtons = true,
    showNameplates = true,
    showGroupFrames = true,
    showAllInOneBag = true,
    hideMenuAndBags = true,
    styleTooltips = true,
    autoCompareGear = true,
    autoSellJunk = true,
    autoRepair = true,
    useGuildRepair = true,
    fastLoot = true,
    afkDim = true,
    gridSnap = 8,
    arrangeBlizzard = true,
    customFonts = true,
    tokyoClassColors = true,
    locked = true,
    positions = {},
}

-- Bundled Blizzard Edit Mode preset string for TokyoNightUI (WoW: Forever).
ns.EDIT_MODE_PRESET = [[5 0 59 0 0 1 8 6 MicroMenuContainer -4.5 -4.0 -1 ##$$%/&('%)#+#,$ 0 1 1 7 7 UIParent 0.0 0.0 -1 ##$$%/&('%(#,$ 0 2 0 0 2 MultiBarBottomLeft 4.0 0.0 -1 ##$$%/&('%(#,$ 0 3 1 5 5 UIParent -5.0 -77.0 -1 #$$$%/&('%(#,$ 0 4 1 5 5 UIParent -5.0 -77.0 -1 #$$$%/&('%(#,$ 0 5 1 1 4 UIParent 0.0 0.0 -1 ##$$%/&('%(#,$ 0 6 1 1 4 UIParent 0.0 -50.0 -1 ##$$%/&('%(#,$ 0 7 1 1 4 UIParent 0.0 -100.0 -1 ##$$%/&('%(#,$ 0 10 1 7 7 UIParent 0.0 -4.0 -1 ##$$&('% 0 11 0 7 1 MultiBarBottomLeft 24.1 4.0 -1 ##$$&('%,# 0 12 1 7 7 UIParent 0.0 -4.0 -1 ##$$&('% 1 -1 1 4 4 UIParent 0.0 0.0 -1 ##$#%# 2 -1 1 2 2 UIParent 0.0 0.0 -1 ##$#%(&( 3 0 1 8 7 UIParent -300.0 250.0 -1 $#3# 3 1 1 6 7 UIParent 300.0 250.0 -1 %#3# 3 2 1 6 7 UIParent 520.0 265.0 -1 %#&#3# 3 3 1 0 2 CompactRaidFrameManager 0.0 -7.0 -1 '#(#)#-=.+/#1$3#5#6(7-7$8(9( 3 4 1 0 2 CompactRaidFrameManager 0.0 -5.0 -1 ,#-=.+/#0#1#2(3#5#6(7-7$8(9( 3 5 1 5 5 UIParent 0.0 0.0 -1 &#*$3# 3 6 1 5 5 UIParent 0.0 0.0 -1 -=.+/#4$5#6(7-7$8(9( 3 7 1 4 4 UIParent 0.0 0.0 -1 3# 4 -1 1 7 7 UIParent 0.0 -4.0 -1 # 5 -1 1 7 7 UIParent 0.0 -4.0 -1 # 6 0 1 2 2 UIParent -255.0 -10.0 -1 ##$#%#&.(()( 6 1 1 2 2 UIParent -270.0 -155.0 -1 ##$#%#'+(()(-$ 6 2 1 1 1 UIParent 0.0 -25.0 -1 ##$#%$&.(()(+#,-,$ 7 -1 1 7 7 UIParent 0.0 -4.0 -1 # 8 -1 0 7 7 UIParent -668.1 34.0 -1 #'$L%%&' 9 -1 0 3 3 UIParent 24.6 -253.4 -1 # 10 -1 1 0 0 UIParent 16.0 -116.0 -1 # 11 -1 1 8 8 UIParent -9.0 85.0 -1 # 12 -1 1 2 2 UIParent -110.0 -275.0 -1 #K$#%# 13 -1 1 7 7 UIParent 116.5 6.0 -1 ##$#%) 14 -1 1 6 8 MicroMenuContainer 7.0 -4.0 -1 ##$#%( 15 0 1 7 7 UIParent 0.0 0.0 -1 &- 15 1 1 7 7 UIParent 0.0 17.0 -1 &- 16 -1 1 5 5 UIParent 0.0 0.0 -1 #( 17 -1 1 1 1 UIParent 0.0 -100.0 -1 ## 18 -1 1 5 5 UIParent 0.0 0.0 -1 #- 19 -1 1 7 7 UIParent 0.0 0.0 -1 ## 20 0 0 4 4 UIParent 300.0 -438.9 -1 ##$/%$&$'%(-($)#+$,$-$ 20 1 0 4 4 UIParent 0.0 -442.7 -1 ##$*%$&('%(-($)#+$,$-$ 20 2 1 7 7 UIParent 0.0 370.0 -1 ##$$%$&('((-($)#+#,$-$ 20 3 1 7 7 UIParent 420.0 430.0 -1 #$$$%#&('((-($)#*#+$,$-$.-.$ 21 -1 1 7 7 UIParent -410.0 380.0 -1 ##%#&#'((()#*-*$+#,&-#.#/(0#1# 22 0 1 8 7 UIParent -457.0 336.0 -1 #$$$%#&('((#)U*$+%,$-#.#/U0% 22 1 1 1 1 UIParent 0.0 -40.0 -1 &('()U*#+% 22 2 1 1 1 UIParent 0.0 -90.0 -1 &('()U*#+% 22 3 1 1 1 UIParent 0.0 -130.0 -1 &('()U*#+% 23 -1 1 0 0 UIParent 0.0 0.0 -1 ##$#%$&7&%'7(%)U+$,$-$.(/U 24 -1 1 1 1 UIParent 0.0 -182.0 -1 # 25 -1 1 5 7 UIParent -28.0 128.0 -1 # 26 0 1 5 3 MainActionBar 30.0 5.0 -1 #$ 26 1 1 3 5 BagsBar -30.0 5.0 -1 #$ 27 -1 1 4 4 Minimap -68.0 -68.0 -1 #- 28 -1 1 4 4 UIParent 0.0 0.0 -1 #( 29 0 0 0 6 SwingTimerRangedFrame 0.0 -4.0 -1 #($U%$&D&%'2($)$ 29 1 0 0 6 SwingTimerMainHandFrame 0.0 -4.0 -1 #($U%$&D&%'2($)$ 29 2 0 4 4 UIParent 0.0 -238.1 -1 #($U%$&D&%'2($)$]]

local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"
ns.media = {
    flat = "Interface\\Buttons\\WHITE8X8",
    bar = "Interface\\Buttons\\WHITE8X8", -- flat fill, matches the glass-panel look
    -- JetBrains Mono everywhere: the terminal / neovim feel. Replaced with the game font
    -- at load if TokyoNight fonts are switched off.
    font = MEDIA .. "JetBrainsMono-SemiBold.ttf",
    mono = MEDIA .. "JetBrainsMono-SemiBold.ttf",
}

-- Optional LibSharedMedia-3.0 registration so Details!, BigWigs, Questie, Plater, etc.
-- automatically pick up TokyoNight Mono and TokyoNight Flat when LSM is installed.
local function RegisterSharedMedia()
    local LSM = LibStub and LibStub("LibSharedMedia-3.0", true)
    if not LSM then return end
    local western = LSM.LOCALE_BIT_western or 128
    LSM:Register("font", "TokyoNight Mono", MEDIA .. "JetBrainsMono-SemiBold.ttf", western)
    LSM:Register("statusbar", "TokyoNight Flat", ns.media.flat)
    LSM:Register("background", "TokyoNight Flat", ns.media.flat)
    LSM:Register("border", "TokyoNight Flat", ns.media.flat)
end

-- Classes and power types mapped onto theme colour keys, so they follow the theme.
ns.classPalette = {
    WARRIOR = "tan", PALADIN = "pink", HUNTER = "green", ROGUE = "yellow", PRIEST = "text",
    SHAMAN = "blue1", MAGE = "cyan", WARLOCK = "secondary", DRUID = "orange", DEATHKNIGHT = "red",
    MONK = "teal", DEMONHUNTER = "secondary", EVOKER = "teal",
}
ns.powerPalette = {
    MANA = "accent", RAGE = "red", ENERGY = "amber", FOCUS = "orange", RUNIC_POWER = "cyan",
    INSANITY = "secondary", FURY = "secondary", MAELSTROM = "blue1",
}

function ns:GetClassColor(classFile)
    if not classFile then return nil end
    local t = ns:GetTheme()
    if TokyoNightUIDB and TokyoNightUIDB.tokyoClassColors and t.classColors and ns.classPalette[classFile] then
        local c = t[ns.classPalette[classFile]]
        return c[1], c[2], c[3]
    end
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[classFile]
    if c then return c.r, c.g, c.b end
end

function ns:GetPowerColor(token)
    local key = token and ns.powerPalette[token]
    if key then
        local c = ns:GetTheme()[key]
        return c[1], c[2], c[3]
    end
    local pc = token and PowerBarColor and PowerBarColor[token]
    if pc then return pc.r, pc.g, pc.b end
    local t = ns:GetTheme()
    return t.accent[1], t.accent[2], t.accent[3]
end

function ns:GetTheme()
    local key = (TokyoNightUIDB and TokyoNightUIDB.theme) or "moon"
    local t = ns.themes[key] or ns.themes.moon
    -- Fill keys the non-TokyoNight themes don't define.
    t.highlight = t.highlight or t.bgAlt
    t.orange = t.orange or t.amber
    t.yellow = t.yellow or { 0.96, 0.92, 0.52, 1.0 }
    t.tan = t.tan or { 0.78, 0.62, 0.46, 1.0 }
    t.teal = t.teal or t.cyan
    t.pink = t.pink or t.secondary
    t.red1 = t.red1 or t.red
    t.blue1 = t.blue1 or t.accent
    t.dark = t.dark or { 0.05, 0.05, 0.07, 1 }
    return t
end

local BACKDROP = {
    bgFile = "Interface\\Buttons\\WHITE8X8",
    edgeFile = "Interface\\Buttons\\WHITE8X8",
    tile = false,
    edgeSize = 1,
    insets = { left = 0, right = 0, top = 0, bottom = 0 },
}

local trackedPanels = setmetatable({}, { __mode = "k" })

function ns:GetPanelOpacity()
    local a = (TokyoNightUIDB and TokyoNightUIDB.panelOpacity) or 0.70
    return math.max(0.40, math.min(1.0, a))
end

function ns:RefreshPanelOpacity()
    local baseAlpha = ns:GetPanelOpacity()
    for target, info in pairs(trackedPanels) do
        if target and target.SetBackdropColor then
            local a = info.isAlt and math.min(1.0, baseAlpha + 0.03) or baseAlpha
            target:SetBackdropColor(info.r, info.g, info.b, a)
        end
    end
    if ns.RefreshTooltipOpacity then
        pcall(ns.RefreshTooltipOpacity)
    end
end

-- Frames created with BackdropTemplate are styled directly. Anything else (Blizzard
-- frames) gets a child backdrop beneath it, so we never write into Blizzard's tables.
function ns:ApplyBackdrop(frame, bgOverride, borderOverride)
    if not frame then return end
    local target = frame
    if not frame.SetBackdrop then
        target = frame.tokyoBg
        if not target then
            target = CreateFrame("Frame", nil, frame, "BackdropTemplate")
            target:SetAllPoints(frame)
            target:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
            frame.tokyoBg = target
        end
    end
    target:SetBackdrop(BACKDROP)
    local t = ns:GetTheme()
    local bg = bgOverride or t.bg
    local border = borderOverride or t.border
    local rawAlpha = bg[4]
    local alpha = rawAlpha or 0.92
    -- Track translucent UI panels (not 0-alpha frames, move overlays, or solid highlight buttons)
    -- so the live panel opacity slider updates chat, bags, statusline, XP bar, dock and /tnui.
    if bg ~= t.highlight and (rawAlpha == nil or rawAlpha >= 0.70) then
        local isAlt = (bg == t.bgAlt)
        trackedPanels[target] = { r = bg[1], g = bg[2], b = bg[3], isAlt = isAlt }
        local baseAlpha = ns:GetPanelOpacity()
        alpha = isAlt and math.min(1.0, baseAlpha + 0.03) or baseAlpha
    end
    target:SetBackdropColor(bg[1], bg[2], bg[3], alpha)
    target:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1.0)
    return target
end

function ns:SetBorderColor(frame, r, g, b, a)
    local target = frame.tokyoBg or frame
    if target.SetBackdropBorderColor then
        target:SetBackdropBorderColor(r, g, b, a or 1)
    end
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
    local r, g, b = ns:GetClassColor(classFile)
    if r then return r, g, b end
    local t = ns:GetTheme()
    return t.accent[1], t.accent[2], t.accent[3]
end

function ns:GetUnitColor(unit)
    local t = ns:GetTheme()
    if not UnitExists(unit) then return 0.34, 0.37, 0.54 end
    if UnitIsPlayer(unit) then
        local _, classFile = UnitClass(unit)
        if ns:IsSecret(classFile) then classFile = nil end
        local r, g, b = ns:GetClassColor(classFile)
        if r then return r, g, b end
    end
    if UnitIsTapDenied(unit) then return 0.34, 0.37, 0.54 end
    local reaction = UnitReaction(unit, "player")
    if reaction and not ns:IsSecret(reaction) then
        if reaction >= 5 then return t.green[1], t.green[2], t.green[3]
        elseif reaction == 4 then return t.amber[1], t.amber[2], t.amber[3]
        else return t.red[1], t.red[2], t.red[3] end
    end
    return t.accent[1], t.accent[2], t.accent[3]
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
    -- Same feel as Blizzard's Edit Mode selection boxes, in the theme's blue.
    ns:ApplyBackdrop(overlay, { t.accent[1], t.accent[2], t.accent[3], 0.30 }, t.accent)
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

-- Move mode: show a drag box on every TokyoNightUI element. Opened together with
-- Blizzard's Edit Mode (via its isolated EventRegistry callbacks, so Edit Mode itself
-- isn't tainted), or on its own with /tnui unlock.
function ns:SetMoveMode(unlocked, quiet)
    if InCombatLockdown() then
        if not quiet then ns:Print("Cannot move frames during combat.") end
        return
    end
    TokyoNightUIDB.locked = not unlocked
    for _, f in pairs(ns.movableFrames or {}) do
        if not unlocked then
            if f.moveOverlay then f.moveOverlay:Hide() end
            if f.tokyoShownForMove then f:Hide() end
            f.tokyoShownForMove = nil
        else
            if f.moveOverlay then f.moveOverlay:Show() end
            if not f:IsShown() then
                f.tokyoShownForMove = true
                f:Show()
            end
        end
    end
    if not quiet then
        if unlocked then
            ns:Print("Frames unlocked (8px grid snap). Drag them, then |cff7dcfff/tnui unlock|r again to lock.")
        else
            ns:Print("Layout locked and saved.")
        end
    end
end

function ns:ToggleMoveMode()
    ns:SetMoveMode(TokyoNightUIDB.locked)
end

if EventRegistry then
    EventRegistry:RegisterCallback("EditMode.Enter", function() ns:SetMoveMode(true, true) end, ns)
    EventRegistry:RegisterCallback("EditMode.Exit", function() ns:SetMoveMode(false, true) end, ns)
end

function ns:SellJunk()
    local total = 0
    local maxBag = (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) or 5
    for bag = 0, maxBag do
        local slots = C_Container.GetContainerNumSlots(bag) or 0
        for slot = 1, slots do
            local info = C_Container.GetContainerItemInfo(bag, slot)
            if info and info.quality == Enum.ItemQuality.Poor and not info.hasNoValue and not info.isLocked then
                local sellPrice = select(11, ns.GetItemInfo(info.itemID))
                if sellPrice and sellPrice > 0 then
                    total = total + sellPrice * (info.stackCount or 1)
                end
                C_Container.UseContainerItem(bag, slot)
            end
        end
    end
    if total > 0 then
        ns:Print("Sold grey junk for " .. ns.GetCoinText(total))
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
            ns:Print("Repaired gear for " .. ns.GetCoinText(cost) .. " (guild bank)")
            return
        end
    end
    if GetMoney() >= cost then
        RepairAllItems(false)
        ns:Print("Repaired gear for " .. ns.GetCoinText(cost))
    else
        ns:Print("Not enough gold to repair (" .. ns.GetCoinText(cost) .. " needed).")
    end
end

local bootFrame = CreateFrame("Frame")
bootFrame:RegisterEvent("ADDON_LOADED")
bootFrame:RegisterEvent("PLAYER_LOGIN")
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
        if not TokyoNightUIDB.customFonts then
            ns.media.font = STANDARD_TEXT_FONT
            ns.media.mono = STANDARD_TEXT_FONT
        end
        -- One-time: Moon became the default theme in 2.3.0.
        if not TokyoNightUIDB.migratedMoon then
            TokyoNightUIDB.migratedMoon = true
            if TokyoNightUIDB.theme == "tokyonight" then TokyoNightUIDB.theme = "moon" end
        end
        -- One-time: Blizzard's Edit Mode owns action bar layout; don't unexpectedly
        -- dim side bars out of combat unless the user turns combatFade on.
        if not TokyoNightUIDB.migratedNativeBars then
            TokyoNightUIDB.migratedNativeBars = true
            TokyoNightUIDB.combatFade = false
        end
        if not TokyoNightUIDB.migratedOpacity70 then
            TokyoNightUIDB.migratedOpacity70 = true
            if TokyoNightUIDB.panelOpacity == 0.92 then
                TokyoNightUIDB.panelOpacity = 0.70
            end
        end
        -- Always start locked; a stale "unlocked" flag would leave drag overlays hidden but active.
        TokyoNightUIDB.locked = true
        pcall(RegisterSharedMedia)

        local modules = {
            "InitChat", "InitUnitFrames", "InitGroupFrames", "InitNameplates",
            "InitActionBars", "InitBags", "InitTooltips", "InitHUD", "InitArrange",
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
    elseif event == "PLAYER_LOGIN" then
        self:UnregisterEvent("PLAYER_LOGIN")
        pcall(RegisterSharedMedia)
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

-- Control Center -----------------------------------------------------------------
-- Flat Moon-styled panel. Only options that do something on this client are shown.

local function FlatButton(parent, text, width, height, onClick)
    local t = ns:GetTheme()
    local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
    b:SetSize(width, height or 22)
    ns:ApplyBackdrop(b, t.highlight, t.border)
    local fs = b:CreateFontString(nil, "OVERLAY")
    fs:SetFont(ns.media.font, 11, "")
    fs:SetPoint("CENTER")
    fs:SetText(text)
    fs:SetTextColor(t.text[1], t.text[2], t.text[3])
    b.label = fs
    b:SetScript("OnEnter", function(self) self:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1) end)
    b:SetScript("OnLeave", function(self)
        if not self.selected then self:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1) end
    end)
    b:SetScript("OnClick", onClick)
    return b
end

local function FlatToggle(parent, label, key, onChange)
    local t = ns:GetTheme()
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(190, 18)
    local box = CreateFrame("Frame", nil, row, "BackdropTemplate")
    box:SetSize(12, 12)
    box:SetPoint("LEFT", 0, 0)
    ns:ApplyBackdrop(box, t.bgAlt, t.border)
    local fill = box:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMRIGHT", -2, 2)
    fill:SetTexture(ns.media.flat)
    fill:SetVertexColor(t.accent[1], t.accent[2], t.accent[3])
    local fs = row:CreateFontString(nil, "OVERLAY")
    fs:SetFont(ns.media.font, 11, "")
    fs:SetPoint("LEFT", box, "RIGHT", 7, 0)
    fs:SetText(label)
    local function Refresh()
        local on = TokyoNightUIDB[key] and true or false
        fill:SetShown(on)
        local c = on and t.text or t.textMuted
        fs:SetTextColor(c[1], c[2], c[3])
    end
    row:SetScript("OnClick", function()
        TokyoNightUIDB[key] = not TokyoNightUIDB[key]
        Refresh()
        if onChange then onChange() end
    end)
    row:SetScript("OnEnter", function() box:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1) end)
    row:SetScript("OnLeave", function() box:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1) end)
    Refresh()
    return row
end

local function OpenConfigPanel()
    if ns.configPanel then
        ns.configPanel:Show()
        return
    end
    local t = ns:GetTheme()
    local W = 440
    local f = CreateFrame("Frame", "TokyoNightUIConfigPanel", UIParent, "BackdropTemplate")
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    ns:ApplyBackdrop(f, t.bg, t.border)
    ns:CloseOnEscape(f)

    -- Title bar: one coloured segment, like the statusline.
    local titleSeg = f:CreateTexture(nil, "ARTWORK")
    titleSeg:SetTexture(ns.media.flat)
    titleSeg:SetVertexColor(t.accent[1], t.accent[2], t.accent[3])
    titleSeg:SetPoint("TOPLEFT", 1, -1)
    titleSeg:SetSize(118, 22)
    local title = f:CreateFontString(nil, "OVERLAY")
    title:SetFont(ns.media.font, 12, "")
    title:SetPoint("LEFT", titleSeg, "LEFT", 8, 0)
    title:SetText("TokyoNightUI")
    title:SetTextColor(t.dark[1], t.dark[2], t.dark[3])
    local ver = f:CreateFontString(nil, "OVERLAY")
    ver:SetFont(ns.media.font, 11, "")
    ver:SetPoint("LEFT", titleSeg, "RIGHT", 8, 0)
    ver:SetText(ns.version)
    ver:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])
    local close = FlatButton(f, "x", 22, 22, function() f:Hide() end)
    close:SetPoint("TOPRIGHT", -1, -1)

    local y = -34
    local function Heading(text)
        local h = f:CreateFontString(nil, "OVERLAY")
        h:SetFont(ns.media.font, 11, "")
        h:SetPoint("TOPLEFT", 14, y)
        h:SetText(text)
        h:SetTextColor(t.secondary[1], t.secondary[2], t.secondary[3])
        y = y - 20
    end

    Heading("theme")
    local themeButtons = {}
    local themeKeys = { "moon", "tokyonight", "obsidian", "daybreak" }
    for idx, tKey in ipairs(themeKeys) do
        local label = ns.themes[tKey].name:gsub("^TokyoNight ", ""):gsub(" Glass", ""):gsub("Warm ", "")
        local btn = FlatButton(f, label:lower(), 98, 22, function(self)
            TokyoNightUIDB.theme = tKey
            for _, other in ipairs(themeButtons) do
                other.selected = (other == self)
                local c = other.selected and t.accent or t.border
                other:SetBackdropBorderColor(c[1], c[2], c[3], 1)
            end
            ns:Print("Theme set to " .. ns.themes[tKey].name .. ". Reload UI to apply.")
        end)
        btn:SetPoint("TOPLEFT", 14 + (idx - 1) * 104, y)
        btn.selected = (TokyoNightUIDB.theme == tKey)
        if btn.selected then btn:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1) end
        themeButtons[idx] = btn
    end
    y = y - 34

    -- Live panel opacity slider (40% - 100%, updates panels immediately without reload).
    local opLabel = f:CreateFontString(nil, "OVERLAY")
    opLabel:SetFont(ns.media.font, 11, "")
    opLabel:SetPoint("TOPLEFT", 14, y - 3)
    opLabel:SetText("panel opacity")
    opLabel:SetTextColor(t.text[1], t.text[2], t.text[3])

    local opVal = f:CreateFontString(nil, "OVERLAY")
    opVal:SetFont(ns.media.mono, 11, "")
    opVal:SetPoint("TOPRIGHT", -14, y - 3)
    opVal:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])

    local slider = CreateFrame("Slider", nil, f, "BackdropTemplate")
    slider:SetSize(250, 14)
    slider:SetPoint("TOPLEFT", 124, y - 2)
    slider:SetOrientation("HORIZONTAL")
    slider:SetMinMaxValues(0.40, 1.00)
    slider:SetValueStep(0.02)
    slider:SetObeyStepOnDrag(true)
    slider:SetBackdrop(BACKDROP)
    slider:SetBackdropColor(t.bgAlt[1], t.bgAlt[2], t.bgAlt[3], 0.95)
    slider:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1)

    local sFill = slider:CreateTexture(nil, "ARTWORK")
    sFill:SetTexture(ns.media.flat)
    sFill:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], 0.65)
    sFill:SetPoint("TOPLEFT", 1, -1)
    sFill:SetPoint("BOTTOMLEFT", 1, 1)

    local thumb = slider:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(ns.media.flat)
    thumb:SetVertexColor(t.cyan[1], t.cyan[2], t.cyan[3], 1)
    thumb:SetSize(8, 12)
    slider:SetThumbTexture(thumb)

    local function SyncSlider(val)
        val = math.max(0.40, math.min(1.00, val))
        local pct = (val - 0.40) / 0.60
        sFill:SetWidth(math.max(1, math.floor(pct * (slider:GetWidth() - 2) + 0.5)))
        opVal:SetText(string.format("%d%%", math.floor(val * 100 + 0.5)))
    end
    slider:SetScript("OnValueChanged", function(_, val)
        val = math.floor(val * 50 + 0.5) / 50
        TokyoNightUIDB.panelOpacity = val
        SyncSlider(val)
        ns:RefreshPanelOpacity()
    end)
    local initOp = ns:GetPanelOpacity()
    slider:SetValue(initOp)
    SyncSlider(initOp)
    y = y - 28

    -- Two columns of toggles per section.
    local function Section(name, options)
        Heading(name)
        local shown = 0
        for _, opt in ipairs(options) do
            if opt.show == nil or opt.show then
                local col = shown % 2
                local row = math.floor(shown / 2)
                local toggle = FlatToggle(f, opt.label, opt.key, opt.onChange)
                toggle:SetPoint("TOPLEFT", 14 + col * 210, y - row * 22)
                shown = shown + 1
            end
        end
        y = y - math.ceil(shown / 2) * 22 - 10
    end

    Section("layout", {
        { key = "arrangeBlizzard", label = "arrange cooldowns & buffs" },
        { key = "showAllInOneBag", label = "all-in-one bag" },
        { key = "hideMenuAndBags", label = "hide bags & menu bar" },
        { key = "showGroupFrames", label = "themed party & raid" },
        { key = "hideMinimapHeader", label = "clean minimap header" },
        { key = "fadeMinimapButtons", label = "fade minimap buttons" },
        { key = "combatFade", label = "fade bars out of combat" },
    })
    Section("look", {
        { key = "customFonts", label = "jetbrains mono font" },
        { key = "tokyoClassColors", label = "theme class colours" },
        { key = "styleTooltips", label = "themed tooltips" },
        { key = "styleChat", label = "themed chat" },
        { key = "chatTimestamps", label = "chat timestamps" },
        { key = "chatFadeBackdrop", label = "fade idle chat box" },
        { key = "showNameplates", label = "themed nameplates" },
    })
    Section("combat", {
        { key = "autoCompareGear", label = "auto gear compare" },
        { key = "afkDim", label = "afk screen" },
    })
    Section("quality of life", {
        { key = "autoSellJunk", label = "sell grey items" },
        { key = "autoRepair", label = "auto repair" },
        { key = "useGuildRepair", label = "guild bank repair" },
        { key = "fastLoot", label = "fast loot" },
    })

    local note = f:CreateFontString(nil, "OVERLAY")
    note:SetFont(ns.media.font, 10, "")
    note:SetPoint("TOPLEFT", 14, y - 2)
    note:SetText("changes apply after reload")
    note:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])
    y = y - 22

    local unlockBtn = FlatButton(f, "move", 98, 22, function() ns:ToggleMoveMode() end)
    unlockBtn:SetPoint("TOPLEFT", 14, y)
    local layoutBtn = FlatButton(f, "edit mode", 98, 22, function() ns:OpenLayoutModal() end)
    layoutBtn:SetPoint("TOPLEFT", 118, y)
    local resetBtn = FlatButton(f, "reset", 98, 22, function()
        if InCombatLockdown() then return end
        TokyoNightUIDB.positions = {}
        ReloadUI()
    end)
    resetBtn:SetPoint("TOPLEFT", 222, y)
    local reloadBtn = FlatButton(f, "reload", 100, 22, ReloadUI)
    reloadBtn:SetPoint("TOPLEFT", 326, y)
    reloadBtn:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1)
    reloadBtn.selected = true

    f:SetSize(W, -y + 36)
    ns.configPanel = f
end

-- Edit Mode Layout Export / Preset Copy Modal ------------------------------------
local function ExportActiveEditModeLayout()
    if not C_EditMode or not C_EditMode.GetLayouts or not C_EditMode.ConvertLayoutInfoToString then
        return nil, "Edit Mode export API is unavailable on this client."
    end
    local layouts = C_EditMode.GetLayouts()
    if not layouts or not layouts.layouts then
        return nil, "No Edit Mode layouts found."
    end
    local idx = layouts.activeLayout or 1
    -- Blizzard indices 1..2 are Modern/Classic presets; custom layouts start at 3.
    local presetCount = (Enum and Enum.EditModePresetLayout and 2) or 2
    local info = layouts.layouts[idx - presetCount] or layouts.layouts[1]
    if not info then
        return nil, "Create a custom Edit Mode layout first (Esc -> Edit Mode -> New Layout)."
    end
    local ok, str = pcall(C_EditMode.ConvertLayoutInfoToString, info)
    if not ok or type(str) ~= "string" or str == "" then
        return nil, "Could not serialize active Edit Mode layout."
    end
    return str, info.layoutName
end

function ns:OpenLayoutModal()
    local t = ns:GetTheme()
    local m = ns.layoutModal
    if not m then
        m = CreateFrame("Frame", "TokyoNightLayoutModal", UIParent, "BackdropTemplate")
        m:SetSize(460, 236)
        m:SetPoint("CENTER")
        m:SetFrameStrata("FULLSCREEN_DIALOG")
        m:SetMovable(true)
        m:EnableMouse(true)
        m:RegisterForDrag("LeftButton")
        m:SetScript("OnDragStart", m.StartMoving)
        m:SetScript("OnDragStop", m.StopMovingOrSizing)
        ns:ApplyBackdrop(m, t.bg, t.accent)
        ns:CloseOnEscape(m)

        local seg = m:CreateTexture(nil, "ARTWORK")
        seg:SetTexture(ns.media.flat)
        seg:SetVertexColor(t.accent[1], t.accent[2], t.accent[3])
        seg:SetPoint("TOPLEFT", 1, -1)
        seg:SetSize(134, 22)
        local title = m:CreateFontString(nil, "OVERLAY")
        title:SetFont(ns.media.font, 11, "")
        title:SetPoint("LEFT", seg, "LEFT", 8, 0)
        title:SetText("Edit Mode Layout")
        title:SetTextColor(t.dark[1], t.dark[2], t.dark[3])

        local close = FlatButton(m, "x", 22, 22, function() m:Hide() end)
        close:SetPoint("TOPRIGHT", -1, -1)

        local sub = m:CreateFontString(nil, "OVERLAY")
        sub:SetFont(ns.media.font, 10, "")
        sub:SetPoint("TOPLEFT", 14, -32)
        sub:SetPoint("TOPRIGHT", -14, -32)
        sub:SetJustifyH("LEFT")
        sub:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])
        m.sub = sub

        local boxFrame = CreateFrame("Frame", nil, m, "BackdropTemplate")
        boxFrame:SetPoint("TOPLEFT", 14, -52)
        boxFrame:SetPoint("BOTTOMRIGHT", -14, 44)
        boxFrame:SetClipsChildren(true)
        ns:ApplyBackdrop(boxFrame, t.bgAlt, t.border)

        local scroll = CreateFrame("ScrollFrame", nil, boxFrame)
        scroll:SetPoint("TOPLEFT", 8, -8)
        scroll:SetPoint("BOTTOMRIGHT", -8, 8)
        scroll:EnableMouseWheel(true)
        scroll:SetScript("OnMouseWheel", function(self, delta)
            local cur = self:GetVerticalScroll() or 0
            local maxScroll = math.max(0, self:GetVerticalScrollRange() or 0)
            self:SetVerticalScroll(math.max(0, math.min(maxScroll, cur - delta * 28)))
        end)

        local eb = CreateFrame("EditBox", nil, scroll)
        eb:SetWidth(414)
        eb:SetMultiLine(true)
        eb:SetFont(ns.media.mono, 10, "")
        eb:SetTextColor(t.text[1], t.text[2], t.text[3])
        eb:SetAutoFocus(false)
        eb:SetScript("OnEscapePressed", function() m:Hide() end)
        scroll:SetScrollChild(eb)
        m.eb = eb
        m.scroll = scroll

        local function ShowText(str, msg)
            eb:SetText(str or "")
            scroll:SetVerticalScroll(0)
            eb:SetFocus()
            eb:HighlightText()
            sub:SetText(msg or "Ctrl+C / Cmd+C to copy -> Esc -> Edit Mode -> Layout -> Import")
        end
        m.ShowText = ShowText

        local presetBtn = FlatButton(m, "recommended preset", 160, 22, function()
            if ns.EDIT_MODE_PRESET and ns.EDIT_MODE_PRESET ~= "" then
                ShowText(ns.EDIT_MODE_PRESET, "Ctrl+C / Cmd+C -> Esc -> Edit Mode -> Layout -> Import")
            else
                local str, nameOrErr = ExportActiveEditModeLayout()
                if str then
                    ShowText(str, "Exported your layout (" .. tostring(nameOrErr or "Active") .. ") — paste into Core.lua EDIT_MODE_PRESET to bundle")
                else
                    ShowText("", nameOrErr)
                end
            end
        end)
        presetBtn:SetPoint("BOTTOMLEFT", 14, 12)

        local exportBtn = FlatButton(m, "export my layout", 148, 22, function()
            local str, nameOrErr = ExportActiveEditModeLayout()
            if str then
                ShowText(str, "Exported active layout (" .. tostring(nameOrErr or "Active") .. ") — Ctrl+C / Cmd+C to copy")
            else
                ShowText("", nameOrErr)
            end
        end)
        exportBtn:SetPoint("LEFT", presetBtn, "RIGHT", 6, 0)

        local selectBtn = FlatButton(m, "select all", 112, 22, function()
            eb:SetFocus()
            eb:HighlightText()
        end)
        selectBtn:SetPoint("BOTTOMRIGHT", -14, 12)
        selectBtn:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1)
        selectBtn.selected = true

        ns.layoutModal = m
    end

    m:Show()
    if ns.EDIT_MODE_PRESET and ns.EDIT_MODE_PRESET ~= "" then
        m.ShowText(ns.EDIT_MODE_PRESET, "Ctrl+C / Cmd+C -> Esc -> Edit Mode -> Layout -> Import")
    else
        local str, nameOrErr = ExportActiveEditModeLayout()
        if str then
            m.ShowText(str, "Active layout (" .. tostring(nameOrErr or "Custom") .. ") — Ctrl+C / Cmd+C to copy or share")
        else
            m.ShowText("", nameOrErr)
        end
    end
end

SLASH_TOKYONIGHTUI1 = "/tnui"
SLASH_TOKYONIGHTUI2 = "/tokyonightui"
SlashCmdList["TOKYONIGHTUI"] = function(msg)
    msg = strtrim(msg or ""):lower()
    if msg == "unlock" or msg == "lock" or msg == "move" then
        ns:ToggleMoveMode()
    elseif msg == "bags" or msg == "bag" then
        if ns.ToggleBags then ns:ToggleBags() elseif ToggleAllBags then ToggleAllBags() end
    elseif msg == "layout" or msg == "editmode" or msg == "export" then
        ns:OpenLayoutModal()
    elseif msg == "inspect" then
        local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
        local f = foci and foci[1]
        if not f then
            ns:Print("Nothing under the mouse. Hover a frame and type /tnui inspect again.")
            return
        end
        ns:Print("Frame under mouse (innermost first):")
        local depth = 0
        while f and f ~= UIParent and depth < 8 do
            local name = (f.GetName and f:GetName()) or "(unnamed)"
            local kind = f.GetObjectType and f:GetObjectType() or "?"
            print(string.format("  |cff7dcfff%s|r  |cff565f89%s|r", name, kind))
            f = f.GetParent and f:GetParent()
            depth = depth + 1
        end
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
