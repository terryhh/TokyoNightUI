local _, ns = ...

-- Party & raid: restyle Blizzard's raid-style frames ------------------------------
-- Blizzard's CompactUnitFrames keep all the data that matters in dungeons and
-- battlegrounds (debuffs, dispel overlays, absorbs, heal prediction, private auras,
-- range, role, aggro) and stay accurate in combat. We only change their look.
--
-- Safe-restyle rules (see Arrange.lua): no hooks, no reparenting, no calling
-- Blizzard's Lua. A light poll re-applies the look, because Blizzard resets textures
-- and fonts whenever it sets a frame up (roster changes).
--
-- Health colour: Blizzard recolours the bar on every update, so instead of fighting
-- it we make the fill semi-transparent over a Moon navy background; class colours
-- blend toward the theme the same way TokyoNightUI's own bars do.

local t
local FILL_ALPHA = 0.62

local function Mono(fs, size)
    if not fs or not fs.SetFont then return end
    local _, cur = fs:GetFont()
    fs:SetFont(ns.media.mono, size or cur or 11, "")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.9)
end

local BORDER_KEYS = { "horizTopBorder", "horizBottomBorder", "vertLeftBorder", "vertRightBorder", "horizDivider" }

local function Restyle(f)
    if not f or not f.healthBar then return end

    -- One-time pieces (created out of combat only).
    if not f.tokyoBorder and not InCombatLockdown() then
        f.tokyoBorder = ns:AddBorder(f, t.border)
    end

    -- Re-applied every pass: Blizzard resets these when it sets the frame up.
    local hb = f.healthBar
    if hb:GetStatusBarTexture() and hb:GetStatusBarTexture():GetTexture() ~= ns.media.flat then
        hb:SetStatusBarTexture(ns.media.flat)
    end
    local fill = hb:GetStatusBarTexture()
    if fill then fill:SetAlpha(FILL_ALPHA) end

    if f.background then
        f.background:SetTexture(ns.media.flat)
        f.background:SetVertexColor(t.bg[1], t.bg[2], t.bg[3], 1)
    end

    if f.powerBar then
        local pb = f.powerBar
        if pb:GetStatusBarTexture() and pb:GetStatusBarTexture():GetTexture() ~= ns.media.flat then
            pb:SetStatusBarTexture(ns.media.flat)
        end
        if pb.background then
            pb.background:SetTexture(ns.media.flat)
            pb.background:SetVertexColor(t.dark[1], t.dark[2], t.dark[3], 1)
        end
    end

    for _, key in ipairs(BORDER_KEYS) do
        if f[key] then f[key]:SetAlpha(0) end
    end

    -- Your target: Moon blue outline instead of Blizzard's gold glow.
    if f.selectionHighlight then
        f.selectionHighlight:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], 1)
    end

    Mono(f.name, 11)
    Mono(f.statusText, 10)
    if f.name then f.name:SetTextColor(t.text[1], t.text[2], t.text[3]) end
end

-- Every place Blizzard keeps raid-style unit frames.
local function ForEachCompactFrame(fn)
    for i = 1, 5 do
        local f = _G["CompactPartyFrameMember" .. i]
        if f then fn(f) end
    end
    for i = 1, 40 do
        local f = _G["CompactRaidFrame" .. i]
        if f then fn(f) end
    end
    for g = 1, 8 do
        for m = 1, 5 do
            local f = _G["CompactRaidGroup" .. g .. "Member" .. m]
            if f then fn(f) end
        end
    end
end

function ns:InitGroupFrames()
    if not TokyoNightUIDB.showGroupFrames then return end
    t = ns:GetTheme()

    local driver = CreateFrame("Frame")
    local acc = 1
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.5 then return end
        acc = 0
        if not IsInGroup() and not (EditModeManagerFrame and EditModeManagerFrame:IsShown()) then return end
        local ok, err = pcall(ForEachCompactFrame, Restyle)
        if not ok and not driver.warned then
            driver.warned = true
            ns:Print("Party/raid restyle failed: " .. tostring(err))
        end
    end)
end
