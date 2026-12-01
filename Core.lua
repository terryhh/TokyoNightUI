local addonName, ns = ...

local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
ns.version = (GetMeta and GetMeta(addonName, "Version")) or "dev"
if ns.version:find("@", 1, true) then ns.version = "dev" end

-- WoW: Forever runs on the modern (12.x) client: Edit Mode, secret values in combat,
-- and a restricted combat log. Code paths below branch on these.
ns.isModern = (EditModeManagerFrame ~= nil) or (C_UnitAuras ~= nil and UnitAura == nil)
ns.hasSecrets = (issecretvalue ~= nil)

ns.GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
ns.GetCoinText = (C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString) or GetCoinTextureString

function ns:IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) or false
end

-- Hide a Blizzard frame by parking it under a hidden parent. Overriding OnShow on
-- protected/Edit Mode frames taints them and triggers "blocked" popups.
ns.hiddenParent = CreateFrame("Frame", "TokyoNightUIHiddenParent", UIParent)
ns.hiddenParent:Hide()
local pendingDisable = {}
function ns:DisableBlizzard(frame, keepEvents)
    if not frame then return end
    if InCombatLockdown() and frame:IsProtected() then
        pendingDisable[frame] = keepEvents or false
        return
    end
    if not keepEvents then frame:UnregisterAllEvents() end
    frame:Hide()
    frame:SetParent(ns.hiddenParent)
end

-- Show a (possibly secret) number as short text: 15.4k. Falls back to letting the
-- client format it when Lua can't compare the value.
function ns:SetValueText(fs, val)
    if val == nil then fs:SetText("") return end
    if not ns:IsSecret(val) then
        fs:SetText(ns:FormatShortValue(val))
        return
    end
    if AbbreviateNumbers and pcall(function() fs:SetText(AbbreviateNumbers(val)) end) then return end
    if AbbreviateLargeNumbers and pcall(function() fs:SetText(AbbreviateLargeNumbers(val)) end) then return end
    if not pcall(fs.SetText, fs, val) then fs:SetText("") end
end

-- Default layout: one compact cluster at the bottom centre, built around the
-- 3-row action bar block (BOTTOM, y=8, ~106px tall). All values are UIParent BOTTOM offsets.
ns.layout = {}

-- Everything aligns to the action bar cluster's grid, derived from the button size:
--   outer edges  = the outer edges of the bar 4/5 wings
--   unit stacks  = player | pet | buffs on the left, target | target-of-target | debuffs
--                  on the right, mirrored, same widths, one gap (G) throughout
--   centre gap   = left for Blizzard's Cooldown Manager, cast bar above it
ns.UNIT_W = 224   -- width of every frame in the two unit stacks (recomputed in ComputeLayout)
ns.GAP = 3        -- the one gap used between stacked pieces
function ns:ComputeLayout()
    local size = TokyoNightUIDB.barButtonSize or 34
    local gap = TokyoNightUIDB.barSpacing or 2
    local barsY = 8
    local blockW = 12 * size + 11 * gap
    local blockSep = 3 * gap                         -- the split between the two 3x12 sets
    local barsEdge = blockW + blockSep / 2           -- outer edge of the two sets
    local barsTop = barsY + 3 * size + 2 * gap
    local unitY = barsTop + gap + size + 6          -- above the pet/stance row (same grid)
    -- Centre gap fits 6 cooldown icons at button size, plus a little air. The unit
    -- frames fill the rest, so their outer edges line up with the bar sets' edges.
    local centreHalf = math.ceil((6 * size + 5 * gap) / 2) + 4 * gap
    local edge = barsEdge
    ns.UNIT_W = edge - centreHalf
    local G = ns.GAP
    local slimTop = unitY + 44 + G + 18 + G          -- top of pet / target-of-target rows
    -- Centre gap between the unit frames: your cast bar, with the target's cast bar
    -- (for interrupts) just above, together the height of a unit frame.
    local castH = 20
    local castY = unitY
    ns.layout = {
        edge = edge,
        centreHalf = centreHalf,
        bars = { "BOTTOM", 0, barsY },
        blockSep = blockSep,
        barsEdge = barsEdge,
        player = { "BOTTOMLEFT", -edge, unitY },
        target = { "BOTTOMRIGHT", edge, unitY },
        castBar = { "BOTTOM", 0, castY },
        castWidth = math.floor(centreHalf * 2 - 4 * G),
        targetCastY = castY + castH + G,
        buffsTop = 6 + 20 + 6,                       -- Blizzard buffs: just under the statusline
        focus = { "BOTTOMRIGHT", edge, slimTop },    -- target side, above target-of-target
        cooldowns = { "BOTTOM", 0, unitY },
    }
end

-- Unit text: white with a thin outline, readable on the dimmed bar colours.
function ns:StyleUnitText(fs, size)
    fs:SetFont(ns.media.font, size, "OUTLINE")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.8)
    local t = ns:GetTheme()
    fs:SetTextColor(t.text[1], t.text[2], t.text[3])
end

-- Health fills are blended toward the theme background, so bright pastels become calm,
-- navy-tinted tones and light text stays readable on them.
ns.BAR_DIM = 0.62
ns.BAR_BLEND = 0.55
function ns:BarColor(r, g, b)
    local bg, a = ns:GetTheme().bg, ns.BAR_BLEND
    return bg[1] + (r - bg[1]) * a, bg[2] + (g - bg[2]) * a, bg[3] + (b - bg[3]) * a
end

-- Close a window with Esc. Deliberately NOT via UISpecialFrames: Blizzard reads that list
-- when Esc opens the game menu, and an addon frame in it taints the menu, which then
-- breaks Edit Mode ("secret value ... tainted by TokyoNightUI").
function ns:CloseOnEscape(frame)
    frame:EnableKeyboard(true)
    frame:SetScript("OnKeyDown", function(self, key)
        if InCombatLockdown() then return end -- keyboard propagation is locked in combat
        if key == "ESCAPE" then
            self:SetPropagateKeyboardInput(false)
            self:Hide()
        else
            self:SetPropagateKeyboardInput(true)
        end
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
local hider = CreateFrame("Frame")
hider:Hide()
local hiderElapsed = 0
hider:SetScript("OnUpdate", function(_, elapsed)
    hiderElapsed = hiderElapsed + elapsed
    if hiderElapsed < 0.25 then return end
    hiderElapsed = 0
    if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end
    for _, f in ipairs(keptHidden) do
        if f:IsShown() then f:Hide() end
    end
end)

function ns:KeepHidden(frame)
    if not frame or frame:IsProtected() then return end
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
    moon = {
        name = "TokyoNight Moon",
        bg = { 0.12, 0.13, 0.19, 0.94 },        -- #1e2030 bg_dark
        bgAlt = { 0.13, 0.14, 0.21, 0.97 },     -- #222436 bg
        highlight = { 0.18, 0.20, 0.30, 1.0 },  -- #2f334d bg_highlight
        border = { 0.23, 0.26, 0.38, 1.0 },     -- #3b4261 fg_gutter
        accent = { 0.51, 0.67, 1.00, 1.0 },     -- #82aaff blue
        secondary = { 0.75, 0.60, 1.00, 1.0 },  -- #c099ff magenta
        cyan = { 0.53, 0.88, 0.99, 1.0 },       -- #86e1fc cyan
        green = { 0.76, 0.91, 0.55, 1.0 },      -- #c3e88d green
        amber = { 1.00, 0.78, 0.47, 1.0 },      -- #ffc777 yellow
        red = { 1.00, 0.46, 0.50, 1.0 },        -- #ff757f red
        orange = { 1.00, 0.59, 0.42, 1.0 },     -- #ff966c orange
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
        red = { 0.97, 0.46, 0.56, 1.0 },        -- #f7768e (Tokyo Red)
        text = { 0.75, 0.79, 0.96, 1.0 },       -- #c0caf5 (Tokyo Foreground)
        textMuted = { 0.34, 0.37, 0.54, 1.0 },  -- #565f89 (Tokyo Comment)
        highlight = { 0.16, 0.18, 0.26, 1.0 },  -- #292e42
        orange = { 1.00, 0.62, 0.39, 1.0 },     -- #ff9e64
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
    manageActionBars = true,
    arrangeBlizzard = true,
    customFonts = true,
    tokyoClassColors = true,
    barButtonSize = 34,
    barSpacing = 2,
    locked = true,
    positions = {},
}

local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"
ns.media = {
    flat = "Interface\\Buttons\\WHITE8X8",
    bar = "Interface\\Buttons\\WHITE8X8", -- flat fill, matches the glass-panel look
    -- JetBrains Mono everywhere: the terminal / neovim feel. Replaced with the game font
    -- at load if TokyoNight fonts are switched off.
    font = MEDIA .. "JetBrainsMono-SemiBold.ttf",
    mono = MEDIA .. "JetBrainsMono-SemiBold.ttf",
}

-- TokyoNight palette for classes and power types, used instead of Blizzard's colours
-- on TokyoNightUI frames when "TokyoNight class colours" is on.
local function hex(h)
    return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255 }
end
-- Classes and power types mapped onto theme colour keys, so they follow the theme.
ns.classPalette = {
    WARRIOR = "red1", PALADIN = "pink", HUNTER = "green", ROGUE = "amber", PRIEST = "text",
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

-- Numbers (health, timers, XP, FPS): monospaced so they don't jitter as they change.
function ns:StyleNumberText(fs, size)
    fs:SetFont(ns.media.mono, size, "OUTLINE")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.8)
    local t = ns:GetTheme()
    fs:SetTextColor(t.text[1], t.text[2], t.text[3])
end

function ns:GetTheme()
    local key = (TokyoNightUIDB and TokyoNightUIDB.theme) or "moon"
    local t = ns.themes[key] or ns.themes.moon
    -- Fill keys the non-TokyoNight themes don't define.
    t.highlight = t.highlight or t.bgAlt
    t.orange = t.orange or t.amber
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
    target:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 0.92)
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
    for bag = 0, 4 do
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
bootFrame:RegisterEvent("MERCHANT_SHOW")
bootFrame:RegisterEvent("LOOT_READY")
bootFrame:RegisterEvent("PLAYER_REGEN_ENABLED")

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
        -- One-time: the modern client blocks addon access to auras in combat, so the themed
        -- rows would go stale in long fights. Use Blizzard's live buff frame instead.
        if ns.isModern and not TokyoNightUIDB.migratedAuras then
            TokyoNightUIDB.migratedAuras = true
            TokyoNightUIDB.showAuras = false
        end
        -- One-time: Blizzard's Cooldown Manager covers this on modern clients.
        if ns.isModern and not TokyoNightUIDB.migratedCooldowns then
            TokyoNightUIDB.migratedCooldowns = true
            TokyoNightUIDB.showCooldownHUD = false
        end
        -- Always start locked; a stale "unlocked" flag would leave drag overlays hidden but active.
        TokyoNightUIDB.locked = true

        ns:ComputeLayout()
        local modules = {
            "InitChat", "InitUnitFrames", "InitAuras", "InitGroupFrames", "InitNameplates",
            "InitActionBars", "InitCooldowns", "InitBags", "InitTooltips", "InitHUD", "InitArrange",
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
    elseif event == "PLAYER_REGEN_ENABLED" then
        for frame, keepEvents in pairs(pendingDisable) do
            pendingDisable[frame] = nil
            ns:DisableBlizzard(frame, keepEvents)
        end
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

    local classic = not ns.isModern
    Section("layout", {
        { key = "manageActionBars", label = "action bar cluster" },
        { key = "arrangeBlizzard", label = "arrange cooldowns & buffs", show = ns.isModern },
        { key = "showAllInOneBag", label = "all-in-one bag" },
        { key = "showAuras", label = ns.isModern and "themed buffs (stale in combat)" or "buffs above frames" },
        { key = "showGroupFrames", label = "themed party & raid" },
        { key = "showCooldownHUD", label = "cooldown tracker", show = classic },
        { key = "combatFade", label = "fade bars out of combat", show = classic or not TokyoNightUIDB.manageActionBars },
    })
    Section("look", {
        { key = "customFonts", label = "jetbrains mono font" },
        { key = "tokyoClassColors", label = "theme class colours" },
        { key = "styleTooltips", label = "themed tooltips" },
        { key = "styleChat", label = "themed chat" },
        { key = "chatTimestamps", label = "chat timestamps" },
        { key = "showNameplates", label = "nameplate borders" },
    })
    Section("combat", {
        { key = "autoCompareGear", label = "auto gear compare" },
        { key = "showSwingTimer", label = "swing timer", show = classic },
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

    local unlockBtn = FlatButton(f, "move frames", 98, 22, function() ns:ToggleMoveMode() end)
    unlockBtn:SetPoint("TOPLEFT", 14, y)
    local testBtn = FlatButton(f, "test cast bar", 98, 22, function()
        if ns.TriggerPreview then ns:TriggerPreview() end
    end)
    testBtn:SetPoint("TOPLEFT", 118, y)
    local resetBtn = FlatButton(f, "reset layout", 98, 22, function()
        if InCombatLockdown() then return end
        TokyoNightUIDB.positions = {}
        ReloadUI()
    end)
    resetBtn:SetPoint("TOPLEFT", 222, y)
    local reloadBtn = FlatButton(f, "reload", 98, 22, ReloadUI)
    reloadBtn:SetPoint("TOPLEFT", 326, y)
    reloadBtn:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1)
    reloadBtn.selected = true

    f:SetSize(W, -y + 36)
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
