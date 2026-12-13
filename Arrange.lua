local _, ns = ...

-- Arrange & theme Blizzard's live combat frames ----------------------------------
-- On the modern client, Blizzard's own frames are the only ones that stay accurate in
-- combat (addons can't read most auras then). So instead of replacing them, we place
-- them into the TokyoNightUI layout and restyle their icons:
--   top centre:    placed by us (buffs and debuffs, centred under the statusline).
--   cooldowns, swing timers, pet/stance bars: restyled only; you place and size them
--                  in Edit Mode. Tracked buffs hidden: buffs live in one place, top centre.
--   top centre:    your buffs (larger) under the statusline, debuffs on you below them
-- Everything runs from one light poll in our own frame. We never hook or reparent
-- Blizzard frames; that's what tainted Edit Mode before. Paused while Edit Mode is open.

local G
local t

local function Mono(fs)
    if not fs or not fs.GetFont then return end
    local _, size = fs:GetFont()
    fs:SetFont(ns.media.mono, size or 12, "OUTLINE")
end

local function StyleFonts(frame, depth)
    if not frame or depth > 2 then return end
    for _, r in ipairs({ frame:GetRegions() }) do
        if r:IsObjectType("FontString") then Mono(r) end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        StyleFonts(child, depth + 1)
    end
end

local function BorderFrame(owner, inset)
    local b = CreateFrame("Frame", nil, owner, "BackdropTemplate")
    b:SetPoint("TOPLEFT", owner, "TOPLEFT", -inset, inset)
    b:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", inset, -inset)
    b:SetFrameLevel(math.max(0, owner:GetFrameLevel() - 1))
    b:SetBackdrop({ bgFile = ns.media.flat })
    b:SetBackdropColor(t.border[1], t.border[2], t.border[3], 1)
    return b
end

local function LooksLikeArt(tex)
    local atlas = tex.GetAtlas and tex:GetAtlas()
    if atlas and type(atlas) == "string" then
        local a = atlas:lower()
        return a:find("border") or a:find("overlay") or a:find("frame") or a:find("ring") or a:find("shadow")
    end
    return false
end

-- Square, cropped icon with a 1px Moon border and mono timers.
local function SkinIcon(btn, icon)
    if btn.tokyoIconSkinned then return end
    btn.tokyoIconSkinned = true
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    if icon.GetNumMaskTextures then
        for i = icon:GetNumMaskTextures(), 1, -1 do
            local m = icon:GetMaskTexture(i)
            if m then icon:RemoveMaskTexture(m) end
        end
    end
    for _, r in ipairs({ btn:GetRegions() }) do
        if r ~= icon and r:IsObjectType("Texture") and LooksLikeArt(r) then r:SetAlpha(0) end
    end
    local holder = icon:GetParent() == btn and btn or icon:GetParent()
    BorderFrame(holder, 1)
    StyleFonts(btn, 0)
end

local function SkinChildren(container)
    if not container then return end
    for _, child in ipairs({ container:GetChildren() }) do
        local icon = child.Icon or child.icon
        if icon and icon.IsObjectType and icon:IsObjectType("Texture") then
            pcall(SkinIcon, child, icon)
        elseif child.GetChildren then
            for _, grand in ipairs({ child:GetChildren() }) do
                local gi = grand.Icon or grand.icon
                if gi and gi.IsObjectType and gi:IsObjectType("Texture") then pcall(SkinIcon, grand, gi) end
            end
        end
    end
end

-- Slim, flat TokyoNight bars for Blizzard's native swing timers (main hand, off hand,
-- ranged). Edit Mode still owns their position and scale; we strip Blizzard's bulky
-- chrome, slim the bar height, apply a 1px Moon border, and use compact JetBrains Mono.
local SWING_HEIGHT = 15
local SWING_MAX_WIDTH = 210
local SWING_FONT_SIZE = 12
local SWING_FLAT_TEX_ID

local function SwingColor(root)
    local name = ((root.GetName and root:GetName()) or root.systemNameString or ""):lower()
    if name:find("ranged") or name:find("wand") or name:find("shoot") then
        return t.cyan
    elseif name:find("off") then
        return t.secondary
    end
    return t.accent
end

local function SkinSwingBar(root, frame, depth, color)
    if not frame or depth > 4 then return end
    -- Never touch Blizzard's Edit Mode selection box or our own backdrop frame.
    if frame == root.Selection or frame == root.tokyoBg then return end

    if frame:IsObjectType("StatusBar") then
        local fill = frame:GetStatusBarTexture()
        local curTex = fill and fill:GetTexture()
        if not fill or (curTex ~= ns.media.flat and (not SWING_FLAT_TEX_ID or curTex ~= SWING_FLAT_TEX_ID)) then
            frame:SetStatusBarTexture(ns.media.flat)
            fill = frame:GetStatusBarTexture()
            if fill and not SWING_FLAT_TEX_ID then SWING_FLAT_TEX_ID = fill:GetTexture() end
        end
        frame:SetStatusBarColor(color[1], color[2], color[3])

        for _, r in ipairs({ frame:GetRegions() }) do
            if r:IsObjectType("Texture") and r ~= fill then
                r:SetAlpha(0)
            elseif r:IsObjectType("FontString") then
                r:SetFont(ns.media.mono, SWING_FONT_SIZE, "OUTLINE")
                r:SetShadowOffset(1, -1)
                r:SetShadowColor(0, 0, 0, 0.9)
                r:SetTextColor(t.text[1], t.text[2], t.text[3])
            end
        end

        if not InCombatLockdown() then
            local h = frame:GetHeight()
            if h and not ns:IsSecret(h) and math.abs(h - SWING_HEIGHT) > 1 then frame:SetHeight(SWING_HEIGHT) end
            local w = frame:GetWidth()
            if w and not ns:IsSecret(w) and w > SWING_MAX_WIDTH + 1 then frame:SetWidth(SWING_MAX_WIDTH) end
        end

        if not frame.tokyoBg then
            ns:ApplyBackdrop(frame, t.bg, t.border)
        end
        if frame.tokyoBg then
            frame.tokyoBg:SetFrameLevel(math.max(0, frame:GetFrameLevel() - 1))
        end
    else
        local icon = frame.Icon or frame.icon
        for _, r in ipairs({ frame:GetRegions() }) do
            if r:IsObjectType("Texture") then
                if r == icon then
                    r:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                else
                    r:SetAlpha(0)
                end
            elseif r:IsObjectType("FontString") then
                r:SetFont(ns.media.mono, SWING_FONT_SIZE, "OUTLINE")
                r:SetShadowOffset(1, -1)
                r:SetShadowColor(0, 0, 0, 0.9)
                r:SetTextColor(t.text[1], t.text[2], t.text[3])
            end
        end
    end

    for _, child in ipairs({ frame:GetChildren() }) do
        if child ~= frame.tokyoBg then
            SkinSwingBar(root, child, depth + 1, color)
        end
    end
end

local function RestyleSwingTimer(sw)
    if not sw then return end
    if not InCombatLockdown() then
        local h = sw:GetHeight()
        if h and not ns:IsSecret(h) and math.abs(h - SWING_HEIGHT) > 2 then sw:SetHeight(SWING_HEIGHT) end
        local w = sw:GetWidth()
        if w and not ns:IsSecret(w) and w > SWING_MAX_WIDTH + 2 then sw:SetWidth(SWING_MAX_WIDTH) end
    end
    SkinSwingBar(sw, sw, 0, SwingColor(sw))
end

-- Fit a frame into a box and anchor it, touching it only on change. `scale` sets a
-- preferred size (default 1); the box can only shrink it from there.
local function Place(frame, point, rel, relPoint, x, y, maxW, maxH, scale)
    if not frame or not frame:IsShown() then return end
    if frame:IsProtected() and InCombatLockdown() then return end
    local w, h = frame:GetWidth(), frame:GetHeight()
    local s = scale or 1
    if maxW and w and not ns:IsSecret(w) and w > 0 then s = math.min(s, maxW / w) end
    if maxH and h and not ns:IsSecret(h) and h > 0 then s = math.min(s, maxH / h) end
    s = math.max(s, 0.3)
    if math.abs(frame:GetScale() - s) > 0.01 then frame:SetScale(s) end
    local wx, wy = x / s, y / s
    local p, r, rp, cx, cy = frame:GetPoint(1)
    if frame:GetNumPoints() ~= 1 or p ~= point or r ~= rel or rp ~= relPoint
        or math.abs((cx or 0) - wx) > 0.5 or math.abs((cy or 0) - wy) > 0.5 then
        frame:ClearAllPoints()
        frame:SetPoint(point, rel, relPoint, wx, wy)
    end
end

-- Every swing timer frame (main hand, ranged, off hand are separate Edit Mode frames).
local function LooksLikeSwingName(name)
    if type(name) ~= "string" then return false end
    local l = name:lower()
    if l:find("tokyonight") then return false end
    if l:find("swing") then return true end
    return (l:find("mainhand") or l:find("main hand") or l:find("offhand") or l:find("off hand") or l:find("ranged"))
        and (l:find("timer") or l:find("bar"))
end

local function FindSwingTimers()
    local found, seen = {}, {}
    local function Add(f)
        if f and not seen[f] then
            seen[f] = true
            table.insert(found, f)
        end
    end

    local systems = EditModeManagerFrame and EditModeManagerFrame.registeredSystemFrames
    if systems then
        local swingEnum
        for k, v in pairs(Enum.EditModeSystem) do
            if type(k) == "string" and k:lower():find("swing") then swingEnum = v end
        end
        for _, f in ipairs(systems) do
            local name = (f.GetName and f:GetName()) or f.systemNameString or ""
            if (swingEnum and f.system == swingEnum) or LooksLikeSwingName(name) or LooksLikeSwingName(f.systemNameString) then
                Add(f)
            end
        end
    end

    -- Fallback scan: top-level frames named like a swing timer that Edit Mode didn't list.
    for name, v in pairs(_G) do
        if LooksLikeSwingName(name) and type(v) == "table" and v.IsObjectType and not seen[v] then
            local ok, isFrame = pcall(v.IsObjectType, v, "Frame")
            if ok and isFrame and v:GetParent() == UIParent then
                Add(v)
            end
        end
    end
    return found
end

-- Blizzard lays aura icons out from the frame's right edge, so the frame's own centre
-- isn't the icons' centre. Measure the visible icons and shift so they sit centred.
local function IconsCentreOffset(frame)
    local container = frame.AuraContainer or frame
    local minL, maxR
    local uiScale = UIParent:GetEffectiveScale()
    for _, c in ipairs({ container:GetChildren() }) do
        if c:IsShown() and (c.Icon or c.icon) then
            local l, r = c:GetLeft(), c:GetRight()
            if l and r then
                local k = c:GetEffectiveScale() / uiScale
                l, r = l * k, r * k
                minL = minL and math.min(minL, l) or l
                maxR = maxR and math.max(maxR, r) or r
            end
        end
    end
    if not minL then return 0 end
    return (minL + maxR) / 2 - UIParent:GetWidth() / 2
end

local function CentredX(frame)
    if not frame or not frame:IsShown() then return 0 end
    local _, _, _, cx = frame:GetPoint(1)
    local current = (cx or 0) * frame:GetScale()
    return current - IconsCentreOffset(frame)
end

-- Actual distance from UIParent TOP to the bottom of the lowest visible aura icon
-- (including its timer text). BuffFrame's own height is its full multi-row Edit Mode
-- box, which would otherwise push DebuffFrame way down toward the centre of the screen.
local function IconsBottomOffset(frame)
    if not frame or not frame:IsShown() then return nil end
    local uiTop = UIParent:GetTop()
    if not uiTop then return nil end
    local container = frame.AuraContainer or frame
    local uiScale = UIParent:GetEffectiveScale()
    local minB
    for _, c in ipairs({ container:GetChildren() }) do
        if c:IsShown() and (c.Icon or c.icon) then
            local k = c:GetEffectiveScale() / uiScale
            local b = c:GetBottom()
            if b then
                b = b * k
                minB = minB and math.min(minB, b) or b
            end
            local dur = c.Duration or c.duration
            if dur and dur:IsShown() then
                local db = dur:GetBottom()
                if db then
                    db = db * k
                    minB = minB and math.min(minB, db) or db
                end
            end
        end
    end
    if not minB then return nil end
    return uiTop - minB
end

function ns:InitArrange()
    if not TokyoNightUIDB.arrangeBlizzard then return end
    t = ns:GetTheme()
    G = ns.GAP
    local swings = FindSwingTimers()
    local rescannedSwings = false
    -- Buffs live in one place (top centre); Blizzard's tracked-buff rows would repeat them.
    ns:KeepHidden(BuffIconCooldownViewer)
    ns:KeepHidden(BuffBarCooldownViewer)

    local function Tick()
        if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end

        if not rescannedSwings or #swings == 0 then
            swings = FindSwingTimers()
            if #swings > 0 then rescannedSwings = true end
        end

        -- Cooldown Manager rows: restyled only. You place and size them in Edit Mode.
        -- Swing timers: restyled only. You place and size them in Edit Mode.

        -- Top centre, under the statusline: your buffs, with debuffs tucked right below them.
        local topY = -(ns.BUFFS_TOP or 32)
        -- Only while they're still at Blizzard's default spot: once you move them in Edit
        -- Mode, they're yours and we leave them alone.
        local function AtDefault(f)
            if not f or not f.IsInDefaultPosition then return true end
            local ok, isDefault = pcall(f.IsInDefaultPosition, f)
            return not ok or isDefault
        end
        if BuffFrame and BuffFrame:IsShown() and AtDefault(BuffFrame) then
            Place(BuffFrame, "TOP", UIParent, "TOP", CentredX(BuffFrame), topY, 640, nil, 1.2)
        end
        if DebuffFrame and DebuffFrame:IsShown() and AtDefault(DebuffFrame) then
            local debuffY = topY
            if BuffFrame and BuffFrame:IsShown() and AtDefault(BuffFrame) then
                local bottom = IconsBottomOffset(BuffFrame)
                if bottom then debuffY = -(bottom + 2 * G) end
            end
            Place(DebuffFrame, "TOP", UIParent, "TOP", CentredX(DebuffFrame), debuffY, 640, nil, 1.2)
        end

        -- Theme new icons as Blizzard creates them, and include cooldown viewers + swing
        -- timers in out-of-combat fade when combatFade is enabled.
        for _, viewer in ipairs({ EssentialCooldownViewer, UtilityCooldownViewer }) do
            SkinChildren(viewer)
            if viewer and ns.RegisterFadeTarget then ns:RegisterFadeTarget(viewer) end
        end
        SkinChildren(BuffFrame and (BuffFrame.AuraContainer or BuffFrame))
        SkinChildren(DebuffFrame and (DebuffFrame.AuraContainer or DebuffFrame))
        for _, sw in ipairs(swings) do
            pcall(RestyleSwingTimer, sw)
            if ns.RegisterFadeTarget then ns:RegisterFadeTarget(sw) end
        end
    end

    local driver = CreateFrame("Frame")
    local acc = 1
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.5 then return end
        acc = 0
        local ok, err = pcall(Tick)
        if not ok and not driver.warned then
            driver.warned = true
            ns:Print("Arranging Blizzard frames failed: " .. tostring(err))
        end
    end)
end
