local _, ns = ...

-- Nameplates: flat TokyoNight Moon bars, JetBrains Mono names & target highlight --
-- Uses pure C-anchored textures (no BackdropTemplate) and local weak tables so
-- forbidden/secret-sized dungeon nameplates never taint or trigger Backdrop.lua.

local plateOverlays = setmetatable({}, { __mode = "k" })
local styledPlates = setmetatable({}, { __mode = "k" })
local styledPlateAuras = setmetatable({}, { __mode = "k" })
local hookedBuffFrames = setmetatable({}, { __mode = "k" })
local FLAT_TEX_ID

local function IsForbidden(f)
    return not f or (f.IsForbidden and f:IsForbidden())
end

local function IsFlatTexture(tex)
    if not tex then return false end
    if tex.GetAtlas and tex:GetAtlas() ~= nil then return false end
    local cur = tex:GetTexture()
    return cur == ns.media.flat or (FLAT_TEX_ID ~= nil and cur == FLAT_TEX_ID)
end

local function EnsureFlatBar(bar, soften)
    if IsForbidden(bar) or not bar.SetStatusBarTexture then return end
    local tex = bar:GetStatusBarTexture()
    if not IsFlatTexture(tex) then
        bar:SetStatusBarTexture(ns.media.flat)
        tex = bar:GetStatusBarTexture()
        if tex and not FLAT_TEX_ID then FLAT_TEX_ID = tex:GetTexture() end
    end
    -- Gently soften Blizzard's raw neon #FF0000 / #00FF00 fills over our Moon navy
    -- backdrop without overriding Blizzard's live threat/aggro colours.
    if soften and tex then
        tex:SetAlpha(0.76)
    end
end

local function Mono(fs, size, flags)
    if IsForbidden(fs) or not fs.SetFont then return end
    local _, curSize = fs:GetFont()
    fs:SetFont(ns.media.mono, size or curSize or 13, flags or "OUTLINE")
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
end

-- Pure C-anchored inset border + dark backdrop (zero BackdropTemplate).
-- Border stays flush on `bar` (no +1px protrusion upward into unitFrame.name).
local function EnsureBarOverlay(bar, t)
    local ov = plateOverlays[bar]
    if not ov then
        local bg = CreateFrame("Frame", nil, bar)
        bg:SetAllPoints(bar)
        bg:SetFrameLevel(math.max(0, (bar:GetFrameLevel() or 1) - 1))

        local fill = bg:CreateTexture(nil, "BACKGROUND")
        fill:SetTexture(ns.media.flat)
        fill:SetAllPoints()
        fill:SetVertexColor(t.bg[1], t.bg[2], t.bg[3], 0.90)

        ov = CreateFrame("Frame", nil, bar)
        ov:SetAllPoints(bar)
        ov:SetFrameLevel(math.min(10000, (bar:GetFrameLevel() or 1) + 1))

        local top = ov:CreateTexture(nil, "OVERLAY")
        top:SetTexture(ns.media.flat)
        top:SetHeight(1)
        top:SetPoint("TOPLEFT", 0, 0)
        top:SetPoint("TOPRIGHT", 0, 0)

        local bot = ov:CreateTexture(nil, "OVERLAY")
        bot:SetTexture(ns.media.flat)
        bot:SetHeight(1)
        bot:SetPoint("BOTTOMLEFT", 0, 0)
        bot:SetPoint("BOTTOMRIGHT", 0, 0)

        local left = ov:CreateTexture(nil, "OVERLAY")
        left:SetTexture(ns.media.flat)
        left:SetWidth(1)
        left:SetPoint("TOPLEFT", 0, -1)
        left:SetPoint("BOTTOMLEFT", 0, 1)

        local right = ov:CreateTexture(nil, "OVERLAY")
        right:SetTexture(ns.media.flat)
        right:SetWidth(1)
        right:SetPoint("TOPRIGHT", 0, -1)
        right:SetPoint("BOTTOMRIGHT", 0, 1)

        ov._edges = { top, bot, left, right }
        ov._horiz = { top, bot }
        ov._vert = { left, right }
        plateOverlays[bar] = ov
    end
    return ov
end

local function SetOverlayBorder(ov, c, alpha, thickness)
    if not ov or not ov._edges then return end
    local a = alpha or c[4] or 1
    local th = thickness or 1
    for _, e in ipairs(ov._horiz) do e:SetHeight(th) end
    for _, e in ipairs(ov._vert) do e:SetWidth(th) end
    for _, e in ipairs(ov._edges) do
        e:SetVertexColor(c[1], c[2], c[3], a)
    end
end

local function UpdatePlateTargetHighlight(plate, unit)
    if IsForbidden(plate) then return end
    local unitFrame = plate.UnitFrame
    if IsForbidden(unitFrame) then return end
    local hb = unitFrame.healthBar
    if IsForbidden(hb) then return end
    local ov = plateOverlays[hb]
    if not ov then return end

    local t = ns:GetTheme()
    local u = unit or unitFrame.displayedUnit or unitFrame.unit
    local isTarget = u and not ns:IsSecret(u) and UnitExists("target") and UnitIsUnit(u, "target")
    if isTarget and not ns:IsSecret(isTarget) then
        SetOverlayBorder(ov, t.cyan, 0.95, 1)
    else
        SetOverlayBorder(ov, t.border, 0.78, 1)
    end
end

local function SkinPlateAura(aura, t)
    if IsForbidden(aura) then return end
    local icon = aura.Icon or aura.icon
    if not icon or IsForbidden(icon) or not icon.SetTexCoord then return end

    if not styledPlateAuras[aura] then
        styledPlateAuras[aura] = true
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        if icon.GetNumMaskTextures and icon.RemoveMaskTexture then
            for i = icon:GetNumMaskTextures(), 1, -1 do
                local m = icon:GetMaskTexture(i)
                if m then icon:RemoveMaskTexture(m) end
            end
        end
        if aura.Border and not IsForbidden(aura.Border) then
            aura.Border:SetAlpha(0)
        end
        -- Crisp 1px pure-C border around each nameplate debuff icon.
        local b = EnsureBarOverlay(aura, t)
        SetOverlayBorder(b, t.amber, 0.95, 1)
    end

    local cd = aura.Cooldown or aura.cooldown
    if cd and not IsForbidden(cd) then
        if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, 0.65) end
        for _, r in ipairs({ cd:GetRegions() }) do
            if r and r:IsObjectType("FontString") then
                r:SetFont(ns.media.mono, 12, "OUTLINE")
                r:SetShadowOffset(1, -1)
                r:SetShadowColor(0, 0, 0, 1)
                r:SetTextColor(1, 0.94, 0.55, 1)
            end
        end
    end
    local count = aura.CountFrame and aura.CountFrame.Count or aura.Count or aura.count
    if count and not IsForbidden(count) and count.SetFont then
        count:SetFont(ns.media.mono, 10, "OUTLINE")
        count:SetTextColor(1, 1, 1, 1)
    end
end

local function StylePlateBuffFrame(bf, t)
    if IsForbidden(bf) then return end
    -- Scale up nameplate debuffs so your DoTs/CCs on mobs read clearly at a glance.
    if bf.SetScale and math.abs((bf:GetScale() or 1) - 1.25) > 0.01 then
        pcall(bf.SetScale, bf, 1.25)
    end
    if bf.buffPool and bf.buffPool.EnumerateActive then
        for aura in bf.buffPool:EnumerateActive() do
            pcall(SkinPlateAura, aura, t)
        end
    end
    if bf.GetChildren then
        for _, child in ipairs({ bf:GetChildren() }) do
            if child and not IsForbidden(child) and (child.Icon or child.icon) then
                pcall(SkinPlateAura, child, t)
            end
        end
    end
    if not hookedBuffFrames[bf] then
        hookedBuffFrames[bf] = true
        for _, fnName in ipairs({ "UpdateBuffs", "UpdateAnchor", "Layout" }) do
            if bf[fnName] then
                hooksecurefunc(bf, fnName, function(self)
                    pcall(StylePlateBuffFrame, self, ns:GetTheme())
                end)
                break
            end
        end
    end
end

local function StyleNameplate(plate, unit)
    if IsForbidden(plate) then return end
    local unitFrame = plate.UnitFrame
    if IsForbidden(unitFrame) then return end
    local t = ns:GetTheme()

    local hb = unitFrame.healthBar
    if hb and not IsForbidden(hb) then
        EnsureFlatBar(hb, true)
        for _, key in ipairs({ "border", "Border", "BorderLeft", "BorderRight", "BorderTop", "BorderBottom" }) do
            if hb[key] and not IsForbidden(hb[key]) then
                hb[key]:SetAlpha(0)
            end
        end
        if unitFrame.HealthBarsContainer and not IsForbidden(unitFrame.HealthBarsContainer) then
            local hc = unitFrame.HealthBarsContainer
            if hc.border and not IsForbidden(hc.border) then hc.border:SetAlpha(0) end
        end
        if unitFrame.border and not IsForbidden(unitFrame.border) then
            unitFrame.border:SetAlpha(0)
        end
        EnsureBarOverlay(hb, t)
    end

    if not styledPlates[plate] then
        styledPlates[plate] = true

        -- Leave unitFrame.name on Blizzard's native proportional font — monospace fonts
        -- don't scale well under WoW's fractional 3D nameplate perspective.

        -- Mute yellow level pill chrome & style level text in JetBrains Mono.
        -- Only touch frames that actually contain a FontString (level number), and never
        -- touch RaidTargetFrame (Skull/Cross/Moon) or ClassificationFrame (elite dragon).
        local function StyleLevelPill(f)
            if not f or IsForbidden(f) then return end
            local regions = { f:GetRegions() }
            local hasText = false
            for _, r in ipairs(regions) do
                if r and r:IsObjectType("FontString") then
                    hasText = true
                    break
                end
            end
            if not hasText then return end
            for _, r in ipairs(regions) do
                if r and r:IsObjectType("Texture") then
                    if r.SetDesaturated then r:SetDesaturated(true) end
                    r:SetVertexColor(t.border[1], t.border[2], t.border[3], 0.85)
                elseif r and r:IsObjectType("FontString") then
                    Mono(r, 9)
                end
            end
        end

        StyleLevelPill(unitFrame.LevelFrame)
        StyleLevelPill(hb and hb.LevelFrame)
        if unitFrame.level then
            Mono(unitFrame.level, 9)
        end
        if unitFrame.GetChildren then
            for _, child in ipairs({ unitFrame:GetChildren() }) do
                if child and not IsForbidden(child)
                    and child ~= hb
                    and child ~= unitFrame.castBar
                    and child ~= unitFrame.RaidTargetFrame
                    and child ~= unitFrame.ClassificationFrame
                    and child ~= unitFrame.BuffFrame
                    and child ~= unitFrame.WidgetContainer then
                    local w = child.GetWidth and child:GetWidth() or 0
                    local h = child.GetHeight and child:GetHeight() or 0
                    if not ns:IsSecret(w) and not ns:IsSecret(h) and w > 0 and w <= 32 and h > 0 and h <= 24 then
                        StyleLevelPill(child)
                    end
                end
            end
        end

        -- Cast bar: flat fill, mono spell name, cropped icon, 1px Moon border.
        local cb = unitFrame.castBar
        if cb and not IsForbidden(cb) then
            EnsureFlatBar(cb)
            local cbOv = EnsureBarOverlay(cb, t)
            SetOverlayBorder(cbOv, t.border, 0.85)
            if cb.Text then Mono(cb.Text, 9) end
            if cb.Icon and not IsForbidden(cb.Icon) and cb.Icon.SetTexCoord then
                cb.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
        end
    end

    -- Restyle & enlarge your debuffs above the mob's nameplate (always live in combat).
    if unitFrame.BuffFrame then
        pcall(StylePlateBuffFrame, unitFrame.BuffFrame, t)
    end

    UpdatePlateTargetHighlight(plate, unit)
end

local function RefreshAllTargetHighlights()
    if not C_NamePlate or not C_NamePlate.GetNamePlates then return end
    for _, plate in ipairs(C_NamePlate.GetNamePlates()) do
        pcall(UpdatePlateTargetHighlight, plate)
    end
end

function ns:InitNameplates()
    if not TokyoNightUIDB.showNameplates then return end
    local npWatcher = CreateFrame("Frame")
    npWatcher:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    npWatcher:RegisterEvent("PLAYER_TARGET_CHANGED")
    npWatcher:RegisterUnitEvent("UNIT_AURA", "target")
    npWatcher:SetScript("OnEvent", function(_, event, unit)
        if event == "NAME_PLATE_UNIT_ADDED" then
            local plate = C_NamePlate.GetNamePlateForUnit(unit)
            if plate then pcall(StyleNameplate, plate, unit) end
        elseif event == "UNIT_AURA" then
            local plate = C_NamePlate.GetNamePlateForUnit("target")
            if plate and not IsForbidden(plate) and plate.UnitFrame and plate.UnitFrame.BuffFrame then
                pcall(StylePlateBuffFrame, plate.UnitFrame.BuffFrame, ns:GetTheme())
            end
        elseif event == "PLAYER_TARGET_CHANGED" then
            RefreshAllTargetHighlights()
        end
    end)
end
