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

-- Slim flat bars for Blizzard's swing timer.
local function SkinBars(frame, depth)
    if not frame or depth > 3 then return end
    if frame:IsObjectType("StatusBar") and not frame.tokyoBarSkinned then
        frame.tokyoBarSkinned = true
        local fill = frame:GetStatusBarTexture()
        for _, r in ipairs({ frame:GetRegions() }) do
            if r:IsObjectType("Texture") and r ~= fill then r:SetAlpha(0) end
        end
        frame:SetStatusBarTexture(ns.media.flat)
        frame:SetStatusBarColor(t.accent[1], t.accent[2], t.accent[3])
        -- Readable labels and times in the theme font.
        for _, fs in ipairs({ frame:GetRegions() }) do
            if fs:IsObjectType("FontString") then
                local _, size = fs:GetFont()
                fs:SetFont(ns.media.mono, math.max(size or 11, 11), "OUTLINE")
                fs:SetTextColor(t.text[1], t.text[2], t.text[3])
            end
        end
        local bg = BorderFrame(frame, 1)
        bg:SetBackdropColor(t.bg[1], t.bg[2], t.bg[3], 0.9)
    end
    for _, r in ipairs({ frame:GetRegions() }) do
        if r:IsObjectType("Texture") and LooksLikeArt(r) then
            r:SetAlpha(0)
        elseif r:IsObjectType("FontString") and not r.tokyoFont then
            r.tokyoFont = true
            local _, size = r:GetFont()
            r:SetFont(ns.media.mono, math.max(size or 11, 11), "OUTLINE")
            r:SetTextColor(t.text[1], t.text[2], t.text[3])
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do SkinBars(child, depth + 1) end
end

-- Fit a frame into a box and anchor it, touching it only on change. `scale` sets a
-- preferred size (default 1); the box can only shrink it from there.
local function Place(frame, point, rel, relPoint, x, y, maxW, maxH, scale)
    if not frame or not frame:IsShown() then return end
    if frame:IsProtected() and InCombatLockdown() then return end
    local w, h = frame:GetWidth(), frame:GetHeight()
    local s = scale or 1
    if maxW and w and w > 0 then s = math.min(s, maxW / w) end
    if maxH and h and h > 0 then s = math.min(s, maxH / h) end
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
local function FindSwingTimers()
    local found = {}
    local systems = EditModeManagerFrame and EditModeManagerFrame.registeredSystemFrames
    if not systems then return found end
    local swingEnum
    if Enum and Enum.EditModeSystem then
        for k, v in pairs(Enum.EditModeSystem) do
            if type(k) == "string" and k:lower():find("swing") then swingEnum = v end
        end
    end
    for _, f in ipairs(systems) do
        local name = (f.GetName and f:GetName()) or f.systemNameString or ""
        if (swingEnum and f.system == swingEnum) or (type(name) == "string" and name:lower():find("swing")) then
            table.insert(found, f)
        end
    end
    -- Fallback (one-time scan): top-level frames named like a swing timer that Edit Mode
    -- didn't list separately (e.g. the ranged bar).
    local seen = {}
    for _, f in ipairs(found) do seen[f] = true end
    for name, v in pairs(_G) do
        if type(name) == "string" and name:find("Swing") and not name:find("TokyoNight")
            and type(v) == "table" and v.IsObjectType and not seen[v] then
            local ok, isFrame = pcall(v.IsObjectType, v, "Frame")
            if ok and isFrame and v:GetParent() == UIParent then
                seen[v] = true
                table.insert(found, v)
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

function ns:InitArrange()
    if not ns.isModern or not TokyoNightUIDB.arrangeBlizzard then return end
    t = ns:GetTheme()
    G = ns.GAP
    local L = ns.layout
    local swings = FindSwingTimers()
    -- Buffs live in one place (top centre); Blizzard's tracked-buff rows would repeat them.
    ns:KeepHidden(BuffIconCooldownViewer)
    ns:KeepHidden(BuffBarCooldownViewer)

    local function Tick()
        if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end

        -- Cooldown Manager rows: restyled only. You place and size them in Edit Mode.
        -- Swing timers: restyled only. You place and size them in Edit Mode.

        -- Top centre, under the statusline: your buffs (larger), debuffs on you below them.
        local topY = -(L.buffsTop or 32)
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
        if BuffFrame and DebuffFrame and DebuffFrame:IsShown() and AtDefault(DebuffFrame) then
            local bh = BuffFrame:IsShown() and (BuffFrame:GetHeight() or 0) * BuffFrame:GetScale() or 0
            Place(DebuffFrame, "TOP", UIParent, "TOP", CentredX(DebuffFrame), topY - bh - 2 * G, 640, nil, 1.2)
        end

        -- Theme new icons as Blizzard creates them.
        for _, viewer in ipairs({ EssentialCooldownViewer, UtilityCooldownViewer }) do
            SkinChildren(viewer)
        end
        SkinChildren(BuffFrame and (BuffFrame.AuraContainer or BuffFrame))
        SkinChildren(DebuffFrame and (DebuffFrame.AuraContainer or DebuffFrame))
        for _, sw in ipairs(swings) do pcall(SkinBars, sw, 0) end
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
