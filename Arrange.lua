local _, ns = ...

-- Theme Blizzard's live combat frames in place -----------------------------------
-- On the modern client, Blizzard's own frames are the only ones that stay accurate in
-- combat (addons can't read most auras then). Edit Mode owns positioning and sizing for
-- buffs/debuffs (top right by default), Cooldown Manager, Tracked Buffs, and swing
-- timers; we restyle their icons and bars in place without hooking or reparenting.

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

local trackedBarStyled = setmetatable({}, { __mode = "k" })

local function SkinTrackedBuffBars(viewer)
    if not viewer then return end
    for _, child in ipairs({ viewer:GetChildren() }) do
        local bar = child.Bar or (child:IsObjectType("StatusBar") and child)
        if bar and bar.SetStatusBarTexture then
            local fill = bar:GetStatusBarTexture()
            local curTex = fill and fill:GetTexture()
            if not fill or (curTex ~= ns.media.flat and (not SWING_FLAT_TEX_ID or curTex ~= SWING_FLAT_TEX_ID)) then
                bar:SetStatusBarTexture(ns.media.flat)
                fill = bar:GetStatusBarTexture()
                if fill and not SWING_FLAT_TEX_ID then SWING_FLAT_TEX_ID = fill:GetTexture() end
            end
            if not trackedBarStyled[bar] then
                trackedBarStyled[bar] = true
                local bg = CreateFrame("Frame", nil, bar)
                bg:SetPoint("TOPLEFT", bar, "TOPLEFT", -1, 1)
                bg:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 1, -1)
                bg:SetFrameLevel(math.max(0, (bar:GetFrameLevel() or 1) - 1))
                local border = bg:CreateTexture(nil, "BACKGROUND")
                border:SetAllPoints()
                border:SetTexture(ns.media.flat)
                border:SetVertexColor(t.border[1], t.border[2], t.border[3], 1)
                local inner = bg:CreateTexture(nil, "BORDER")
                inner:SetPoint("TOPLEFT", 1, -1)
                inner:SetPoint("BOTTOMRIGHT", -1, 1)
                inner:SetTexture(ns.media.flat)
                inner:SetVertexColor(t.bg[1], t.bg[2], t.bg[3], 0.90)
                if bar.BarBG then bar.BarBG:SetAlpha(0) end
                StyleFonts(bar, 0)
            end
        end
        local iconHolder = child.Icon
        if iconHolder then
            local tex = (iconHolder.IsObjectType and iconHolder:IsObjectType("Texture") and iconHolder)
                or iconHolder.Icon or iconHolder.icon
            if tex and tex.IsObjectType and tex:IsObjectType("Texture") then
                pcall(SkinIcon, iconHolder.IsObjectType and iconHolder:IsObjectType("Texture") and child or iconHolder, tex)
            end
        end
    end
end

function ns:InitArrange()
    if not TokyoNightUIDB.arrangeBlizzard then return end
    t = ns:GetTheme()
    local swings = FindSwingTimers()
    local rescannedSwings = false

    local function Tick()
        if EditModeManagerFrame and EditModeManagerFrame:IsShown() then return end

        if not rescannedSwings or #swings == 0 then
            swings = FindSwingTimers()
            if #swings > 0 then rescannedSwings = true end
        end

        -- Theme new icons/bars as Blizzard creates them, and include cooldown & tracked-buff
        -- viewers + swing timers in out-of-combat fade when combatFade is enabled.
        for _, viewer in ipairs({ EssentialCooldownViewer, UtilityCooldownViewer, BuffIconCooldownViewer }) do
            SkinChildren(viewer)
            if viewer and ns.RegisterFadeTarget then ns:RegisterFadeTarget(viewer) end
        end
        if BuffBarCooldownViewer then
            pcall(SkinTrackedBuffBars, BuffBarCooldownViewer)
            if ns.RegisterFadeTarget then ns:RegisterFadeTarget(BuffBarCooldownViewer) end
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
