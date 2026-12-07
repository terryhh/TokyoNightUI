local _, ns = ...

-- Party & raid: minimalist TokyoNight restyle of Blizzard's raid-style frames -----
-- Blizzard's CompactUnitFrames keep all live combat data (debuffs, dispels, absorbs,
-- heal prediction, private auras, range, role, aggro) and native Edit Mode layout.
--
-- Look:
--   * Same TokyoNight Moon class & power shade as the Player/Target unit frames
--     (ns:BarColor) over a near-black depleted background so missing HP reads sharply
--   * Clean 10px JetBrains Mono names (crisp drop shadow, no chunky outline)
--   * Subtle 1px pure-C borders (cyan on current target, red on aggro; zero BackdropTemplate)
--   * Hidden yellow "Party" header and bulky Blizzard outer container borders
--
-- Zero-taint rules: all overlays tracked in local weak tables (never writes fields
-- onto Blizzard frames), hooksecurefunc post-hooks + light fallback poll.

local t
local FLAT_TEX_ID

local cellOverlays = setmetatable({}, { __mode = "k" })
local auraSkinned = setmetatable({}, { __mode = "k" })
local hookedFns = {}

local function IsForbidden(f)
    return not f or (f.IsForbidden and f:IsForbidden())
end

local function IsFlatTexture(tex)
    if not tex then return false end
    if tex.GetAtlas and tex:GetAtlas() ~= nil then return false end
    local cur = tex:GetTexture()
    return cur == ns.media.flat or (FLAT_TEX_ID ~= nil and cur == FLAT_TEX_ID)
end

local function EnsureFlatBar(bar)
    if not bar or not bar.SetStatusBarTexture then return false end
    local tex = bar:GetStatusBarTexture()
    if not IsFlatTexture(tex) then
        bar:SetStatusBarTexture(ns.media.flat)
        tex = bar:GetStatusBarTexture()
        if tex and not FLAT_TEX_ID then FLAT_TEX_ID = tex:GetTexture() end
        return true
    end
    return false
end

local function Mono(fs, size, color, flags)
    if not fs or IsForbidden(fs) or not fs.SetFont then return end
    fs:SetFont(ns.media.mono, size or 10, flags or "")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 0.95)
    if color then
        fs:SetTextColor(color[1], color[2], color[3], color[4] or 1)
    end
end

-- Pure C-anchored 1px inset border + 3px left class accent stripe (no BackdropTemplate).
local function EnsureCellOverlay(f)
    local ov = cellOverlays[f]
    if not ov then
        ov = CreateFrame("Frame", nil, f)
        ov:SetAllPoints(f)
        ov:SetFrameLevel(math.min(10000, (f:GetFrameLevel() or 1) + 4))

        local edges = {}
        local top = ov:CreateTexture(nil, "OVERLAY")
        top:SetTexture(ns.media.flat)
        top:SetHeight(1)
        top:SetPoint("TOPLEFT", 0, 0)
        top:SetPoint("TOPRIGHT", 0, 0)
        edges[1] = top

        local bot = ov:CreateTexture(nil, "OVERLAY")
        bot:SetTexture(ns.media.flat)
        bot:SetHeight(1)
        bot:SetPoint("BOTTOMLEFT", 0, 0)
        bot:SetPoint("BOTTOMRIGHT", 0, 0)
        edges[2] = bot

        local left = ov:CreateTexture(nil, "OVERLAY")
        left:SetTexture(ns.media.flat)
        left:SetWidth(1)
        left:SetPoint("TOPLEFT", 0, -1)
        left:SetPoint("BOTTOMLEFT", 0, 1)
        edges[3] = left

        local right = ov:CreateTexture(nil, "OVERLAY")
        right:SetTexture(ns.media.flat)
        right:SetWidth(1)
        right:SetPoint("TOPRIGHT", 0, -1)
        right:SetPoint("BOTTOMRIGHT", 0, 1)
        edges[4] = right

        ov._edges = edges
        cellOverlays[f] = ov
    end
    return ov
end

local function SetBorderColor(ov, c, alpha)
    if not ov or not ov._edges then return end
    local a = alpha or c[4] or 1
    for _, e in ipairs(ov._edges) do
        e:SetVertexColor(c[1], c[2], c[3], a)
    end
end

local function GetUnitPaletteColor(unit)
    if not unit or ns:IsSecret(unit) or not UnitExists(unit) then
        return t.accent[1], t.accent[2], t.accent[3], false
    end
    local connected = UnitIsConnected(unit)
    local dead = UnitIsDeadOrGhost(unit)
    if (not ns:IsSecret(connected) and not connected) or (not ns:IsSecret(dead) and dead) then
        return t.textMuted[1], t.textMuted[2], t.textMuted[3], true
    end
    local _, classFile = UnitClass(unit)
    if ns:IsSecret(classFile) then classFile = nil end
    local r, g, b = ns:GetClassColor(classFile)
    if not r then
        r, g, b = t.teal[1], t.teal[2], t.teal[3]
    end
    return r, g, b, false
end

local function ApplyHealthColor(f)
    if IsForbidden(f) or not f.healthBar then return end
    local hb = f.healthBar
    EnsureFlatBar(hb)
    local fill = hb:GetStatusBarTexture()
    if fill then fill:SetAlpha(1) end

    local unit = f.displayedUnit or f.unit
    local cr, cg, cb, isInactive = GetUnitPaletteColor(unit)

    if isInactive then
        hb:SetStatusBarColor(t.highlight[1], t.highlight[2], t.highlight[3])
        if f.name then f.name:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3]) end
        return
    end

    -- Exact same dimmed TokyoNight Moon class shade as UnitFrames.lua.
    local r, g, b = ns:BarColor(cr, cg, cb)
    hb:SetStatusBarColor(r, g, b)

    if f.name then
        f.name:SetTextColor(1, 1, 1, 1)
    end
end

local function ApplyPowerColor(f)
    if IsForbidden(f) or not f.powerBar then return end
    local pb = f.powerBar
    EnsureFlatBar(pb)

    if pb.background then
        pb.background:SetTexture(ns.media.flat)
        pb.background:SetVertexColor(0.04, 0.05, 0.09, 0.96)
    end

    local unit = f.displayedUnit or f.unit
    if not unit or ns:IsSecret(unit) or not UnitExists(unit) then return end
    local _, pToken = UnitPowerType(unit)
    if not pToken or ns:IsSecret(pToken) then return end
    local pr, pg, pbCol = ns:GetPowerColor(pToken)
    pb:SetStatusBarColor(pr * 0.85, pg * 0.85, pbCol * 0.85)
end

local function SkinAuraList(list)
    if not list then return end
    for _, aura in ipairs(list) do
        if aura and not IsForbidden(aura) and not auraSkinned[aura] then
            auraSkinned[aura] = true
            local icon = aura.icon or aura.Icon
            if icon and icon.SetTexCoord then
                icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
            if aura.border then aura.border:SetAlpha(0.9) end
            if aura.count then Mono(aura.count, 9, t.text, "OUTLINE") end
        end
    end
end

local BORDER_KEYS = {
    "horizTopBorder", "horizBottomBorder", "vertLeftBorder", "vertRightBorder",
    "horizDivider",
}

local function Restyle(f)
    if IsForbidden(f) or not f.healthBar then return end

    local ov = EnsureCellOverlay(f)
    local unit = f.displayedUnit or f.unit
    local isTarget = unit and not ns:IsSecret(unit) and UnitExists("target") and UnitIsUnit(unit, "target")
    if isTarget and not ns:IsSecret(isTarget) then
        SetBorderColor(ov, t.cyan, 0.95)
    else
        -- Subtle hairline border so adjacent stacked frames don't look heavy/doubled.
        SetBorderColor(ov, t.border, 0.55)
    end

    -- Near-black depleted background behind the dark Moon fill for crisp HP contrast.
    if f.background then
        f.background:SetTexture(ns.media.flat)
        f.background:SetVertexColor(0.05, 0.06, 0.10, 0.96)
    end

    ApplyHealthColor(f)
    ApplyPowerColor(f)

    for _, key in ipairs(BORDER_KEYS) do
        if f[key] then f[key]:SetAlpha(0) end
    end

    if f.selectionHighlight then
        if f.selectionHighlight.SetTexture then f.selectionHighlight:SetTexture(ns.media.flat) end
        if f.selectionHighlight.SetVertexColor then
            f.selectionHighlight:SetVertexColor(t.cyan[1], t.cyan[2], t.cyan[3], 0.10)
        end
    end
    if f.aggroHighlight and f.aggroHighlight.SetVertexColor then
        f.aggroHighlight:SetVertexColor(t.red[1], t.red[2], t.red[3], 0.95)
    end
    if f.roleIcon and not IsForbidden(f.roleIcon) then
        if f.roleIcon.SetDesaturated then f.roleIcon:SetDesaturated(true) end
        if f.roleIcon.SetVertexColor then f.roleIcon:SetVertexColor(t.text[1], t.text[2], t.text[3], 0.78) end
    end

    -- Clean non-outlined 10px JetBrains Mono + drop shadow: sharp and fits more characters.
    Mono(f.name, 10, nil, "")
    Mono(f.statusText, 9, t.textMuted, "")

    SkinAuraList(f.buffFrames)
    SkinAuraList(f.debuffFrames)
    SkinAuraList(f.dispelDebuffFrames)
end

local function HideContainerTitles(container)
    if IsForbidden(container) then return end
    if container.title and not IsForbidden(container.title) then
        container.title:SetAlpha(0)
    end
    if container.GetRegions then
        for _, r in ipairs({ container:GetRegions() }) do
            if r and r:IsObjectType("FontString") then
                r:SetAlpha(0)
            end
        end
    end
end

local function StyleGroupChrome()
    for _, bf in ipairs({
        CompactPartyFrameBorderFrame,
        CompactRaidFrameContainerBorderFrame,
        CompactPartyFrame and CompactPartyFrame.borderFrame,
    }) do
        if bf and not IsForbidden(bf) then bf:SetAlpha(0) end
    end

    -- Hide the yellow "Party" title cleanly wherever Blizzard mounts it.
    if CompactPartyFrameTitle and not IsForbidden(CompactPartyFrameTitle) then
        CompactPartyFrameTitle:SetAlpha(0)
    end
    HideContainerTitles(CompactPartyFrame)
    HideContainerTitles(PartyFrame)

    for g = 1, 8 do
        local gb = _G["CompactRaidGroup" .. g .. "BorderFrame"]
        if gb and not IsForbidden(gb) then gb:SetAlpha(0) end
        local gt = _G["CompactRaidGroup" .. g .. "Title"]
        if gt and not IsForbidden(gt) then Mono(gt, 9, t.textMuted, "") end
    end
end

local function ForEachCompactFrame(fn)
    StyleGroupChrome()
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

local function IsGroupFrame(f)
    if IsForbidden(f) or not f.healthBar then return false end
    local name = f.GetName and f:GetName()
    if type(name) ~= "string" then return false end
    return name:find("^CompactPartyFrame") ~= nil or name:find("^CompactRaid") ~= nil
end

function ns:InitGroupFrames()
    if not TokyoNightUIDB.showGroupFrames then return end
    t = ns:GetTheme()

    if CompactUnitFrame_UpdateHealthColor and not hookedFns.health then
        hookedFns.health = true
        hooksecurefunc("CompactUnitFrame_UpdateHealthColor", function(f)
            if IsGroupFrame(f) then pcall(ApplyHealthColor, f) end
        end)
    end
    if CompactUnitFrame_UpdatePowerColor and not hookedFns.power then
        hookedFns.power = true
        hooksecurefunc("CompactUnitFrame_UpdatePowerColor", function(f)
            if IsGroupFrame(f) then pcall(ApplyPowerColor, f) end
        end)
    end
    if CompactUnitFrame_UpdateSelectionHighlight and not hookedFns.select then
        hookedFns.select = true
        hooksecurefunc("CompactUnitFrame_UpdateSelectionHighlight", function(f)
            if IsGroupFrame(f) then pcall(Restyle, f) end
        end)
    end
    if CompactUnitFrame_UpdateAll and not hookedFns.all then
        hookedFns.all = true
        hooksecurefunc("CompactUnitFrame_UpdateAll", function(f)
            if IsGroupFrame(f) then pcall(Restyle, f) end
        end)
    end

    local driver = CreateFrame("Frame")
    driver:RegisterEvent("GROUP_ROSTER_UPDATE")
    driver:RegisterEvent("PLAYER_TARGET_CHANGED")
    driver:RegisterEvent("PLAYER_ENTERING_WORLD")
    driver:SetScript("OnEvent", function()
        if not IsInGroup() and not (EditModeManagerFrame and EditModeManagerFrame:IsShown()) then return end
        pcall(ForEachCompactFrame, Restyle)
    end)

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
