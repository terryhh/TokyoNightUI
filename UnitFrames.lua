local _, ns = ...

-- Restyle Blizzard's native Player/Target/Focus/Pet frames in place.
-- Edit Mode owns positioning and scaling; right-click menus, class resources,
-- and live combat buffs/debuffs on Target and Focus stay untouched with zero taint.
function ns:InitUnitFrames()
    local t = ns:GetTheme()

    local function Mono(fs, size)
        if not fs or not fs.SetFont then return end
        local _, cur = fs:GetFont()
        fs:SetFont(ns.media.mono, size or cur or 11, "OUTLINE")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.9)
    end

    local function TintChrome(tex, color)
        if not tex then return end
        if tex.SetDesaturated then tex:SetDesaturated(true) end
        local c = color or t.border
        tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
    end

    local FLAT_TEX_ID
    local function IsFlatTexture(tex)
        if not tex then return false end
        if tex.GetAtlas and tex:GetAtlas() ~= nil then return false end
        local cur = tex:GetTexture()
        return cur == ns.media.flat or (FLAT_TEX_ID ~= nil and cur == FLAT_TEX_ID)
    end

    local function StyleBar(bar, r, g, b)
        if not bar or not bar.SetStatusBarTexture then return end
        local tex = bar:GetStatusBarTexture()
        local changedTex = false
        if not IsFlatTexture(tex) then
            bar:SetStatusBarTexture(ns.media.flat)
            tex = bar:GetStatusBarTexture()
            if tex and not FLAT_TEX_ID then FLAT_TEX_ID = tex:GetTexture() end
            changedTex = true
        end
        if r and g and b then
            local cr, cg, cb = bar:GetStatusBarColor()
            if changedTex or not cr or math.abs(cr - r) > 0.005 or math.abs(cg - g) > 0.005 or math.abs(cb - b) > 0.005 then
                bar:SetStatusBarColor(r, g, b)
            end
        end
        for _, key in ipairs({ "LeftText", "RightText", "TextString" }) do
            if bar[key] then
                Mono(bar[key], 10)
                bar[key]:SetTextColor(t.text[1], t.text[2], t.text[3])
            end
        end
    end

    local trackedPowerBars = {}
    local trackedHealthBars = {}
    local hookedAtlas = {}

    local function StylePowerBar(bar, unit)
        if not bar or not unit or not UnitExists(unit) then return end
        local _, pToken = UnitPowerType(unit)
        if not pToken or ns:IsSecret(pToken) then return end
        local pr, pg, pb = ns:GetPowerColor(pToken)
        StyleBar(bar, pr, pg, pb)
    end

    local function StyleHealthBar(bar, unit)
        if not bar or not unit or not UnitExists(unit) then return end
        if unit == "player" then
            StyleBar(bar, ns:BarColor(ns:GetPlayerClassColor()))
        else
            local ur, ug, ub = ns:GetUnitColor(unit)
            StyleBar(bar, ns:BarColor(ur, ug, ub))
        end
    end

    local function TrackBar(bar, unit, kind)
        if not bar then return end
        if kind == "power" then
            trackedPowerBars[bar] = unit
        else
            trackedHealthBars[bar] = unit
        end
        if not hookedAtlas[bar] and bar.SetStatusBarAtlas then
            hookedAtlas[bar] = true
            hooksecurefunc(bar, "SetStatusBarAtlas", function(self)
                local pu = trackedPowerBars[self]
                if pu then pcall(StylePowerBar, self, pu) return end
                local hu = trackedHealthBars[self]
                if hu then pcall(StyleHealthBar, self, hu) end
            end)
        end
    end

    local function StyleFontRegions(frame, size, depth)
        if not frame or depth > 2 then return end
        for _, r in ipairs({ frame:GetRegions() }) do
            if r:IsObjectType("FontString") then Mono(r, size) end
        end
        for _, child in ipairs({ frame:GetChildren() }) do
            StyleFontRegions(child, size, depth + 1)
        end
    end

    local auraSkinned = setmetatable({}, { __mode = "k" })
    local auraBorders = setmetatable({}, { __mode = "k" })

    local function EnsureAuraBorder(btn)
        local b = auraBorders[btn]
        if not b then
            b = CreateFrame("Frame", nil, btn)
            b:SetPoint("TOPLEFT", btn, "TOPLEFT", -1, 1)
            b:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 1, -1)
            b:SetFrameLevel(math.max(0, (btn:GetFrameLevel() or 1) - 1))
            local tex = b:CreateTexture(nil, "BACKGROUND")
            tex:SetAllPoints()
            tex:SetTexture(ns.media.flat)
            b._fill = tex
            auraBorders[btn] = b
        end
        return b
    end

    local function SkinAuraButton(btn)
        if not btn or (btn.IsForbidden and btn:IsForbidden()) then return end
        local icon = btn.Icon or btn.icon
        if not icon or not icon.IsObjectType or not icon:IsObjectType("Texture") then return end
        if not auraSkinned[btn] then
            auraSkinned[btn] = true
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            if icon.GetNumMaskTextures and icon.RemoveMaskTexture then
                for i = icon:GetNumMaskTextures(), 1, -1 do
                    local m = icon:GetMaskTexture(i)
                    if m then icon:RemoveMaskTexture(m) end
                end
            end
        end

        -- Crisp high-contrast gold-white countdown timers & darker swipe on target debuffs/buffs.
        local cd = btn.Cooldown or btn.cooldown
        if cd then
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
        local count = btn.Count or btn.count
        if count and count.SetFont then
            Mono(count, 10)
            count:SetTextColor(1, 1, 1, 1)
        end

        -- Highlight debuffs with a crisp coral-red border (preserving Blizzard's dispel tint
        -- if present) and buffs with subtle Moon indigo.
        local b = EnsureAuraBorder(btn)
        local isDebuff = btn.Border and btn.Border:IsShown()
        if isDebuff then
            local br, bg, bb = btn.Border:GetVertexColor()
            if br and not ns:IsSecret(br) and (br > 0.05 or bg > 0.05 or bb > 0.05) then
                b._fill:SetVertexColor(br, bg, bb, 1)
            else
                b._fill:SetVertexColor(t.red[1], t.red[2], t.red[3], 1)
            end
            btn.Border:SetAlpha(0)
        else
            b._fill:SetVertexColor(t.border[1], t.border[2], t.border[3], 1)
        end
    end

    local function SkinUnitAuras(owner)
        if not owner then return end
        if owner.auraPools and owner.auraPools.EnumerateActive then
            for btn in owner.auraPools:EnumerateActive() do
                pcall(SkinAuraButton, btn)
            end
        end
        for _, child in ipairs({ owner:GetChildren() }) do
            if not child:IsObjectType("StatusBar") and (child.Icon or child.icon)
                and (child.Cooldown or child.Count or child.Stealable or child.Border) then
                pcall(SkinAuraButton, child)
            end
        end
    end

    local function StyleSpellBar(sb)
        if not sb then return end
        local tex = sb.GetStatusBarTexture and sb:GetStatusBarTexture()
        if sb.SetStatusBarTexture and not IsFlatTexture(tex) then
            sb:SetStatusBarTexture(ns.media.flat)
            tex = sb:GetStatusBarTexture()
            if tex and not FLAT_TEX_ID then FLAT_TEX_ID = tex:GetTexture() end
        end
        if sb.Background then
            sb.Background:SetTexture(ns.media.flat)
            sb.Background:SetVertexColor(t.bg[1], t.bg[2], t.bg[3], 0.92)
        end
        TintChrome(sb.Border, t.border)
        TintChrome(sb.BorderShield, t.textMuted)
        if sb.Text then
            Mono(sb.Text, 10)
            sb.Text:SetTextColor(t.text[1], t.text[2], t.text[3])
        end
        if sb.Icon and not sb.tokyoIconSkinned then
            sb.tokyoIconSkinned = true
            sb.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
    end

    local function GetHealthBar(frame, fallback)
        local content = (frame.PlayerFrameContent and frame.PlayerFrameContent.PlayerFrameContentMain)
            or (frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain)
        if content then
            local hb = (content.HealthBarsContainer and content.HealthBarsContainer.HealthBar)
                or (content.HealthBarArea and content.HealthBarArea.HealthBar)
                or content.HealthBar
            if hb then return hb end
        end
        return frame.HealthBar or frame.healthbar or fallback
    end

    local function GetManaBar(frame, fallback)
        local content = (frame.PlayerFrameContent and frame.PlayerFrameContent.PlayerFrameContentMain)
            or (frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain)
        if content then
            local mb = (content.ManaBarArea and content.ManaBarArea.ManaBar) or content.ManaBar
            if mb then return mb end
        end
        return frame.ManaBar or frame.manabar or fallback
    end

    local function StylePlayer()
        if not PlayerFrame then return end
        local c = PlayerFrame.PlayerFrameContainer
        if c then
            TintChrome(c.FrameTexture, t.border)
            TintChrome(c.AlternatePowerFrameTexture, t.border)
            TintChrome(c.VehicleFrameTexture, t.border)
        end
        local hb = GetHealthBar(PlayerFrame, PlayerFrameHealthBar)
        local mb = GetManaBar(PlayerFrame, PlayerFrameManaBar)
        TrackBar(hb, "player", "health")
        TrackBar(mb, "player", "power")
        StyleHealthBar(hb, "player")
        StylePowerBar(mb, "player")
        if PlayerName then
            Mono(PlayerName, 11)
            PlayerName:SetTextColor(t.text[1], t.text[2], t.text[3])
        end
        if PlayerLevelText then
            Mono(PlayerLevelText, 10)
            PlayerLevelText:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])
        end
    end

    local function StyleTargetLike(frame, unit, hbFallback, mbFallback, nameBgFallback)
        if not frame then return end
        local cls = UnitExists(unit) and UnitClassification(unit)
        if ns:IsSecret(cls) then cls = nil end
        local chrome = t.border
        if cls == "worldboss" or cls == "elite" then chrome = t.amber
        elseif cls == "rare" or cls == "rareelite" then chrome = t.secondary end
        local c = frame.TargetFrameContainer
        if c then
            TintChrome(c.FrameTexture, chrome)
        end
        local main = frame.TargetFrameContent and frame.TargetFrameContent.TargetFrameContentMain
        local rep = (main and main.ReputationColor) or nameBgFallback
        if rep then
            -- Hide Blizzard's reaction colour bar instead of replacing its shaped atlas with
            -- a flat rect (which overflows the frame's left edge). Matches PlayerFrame cleanly.
            rep:SetAlpha(0)
        end
        local hb = GetHealthBar(frame, hbFallback)
        local mb = GetManaBar(frame, mbFallback)
        TrackBar(hb, unit, "health")
        TrackBar(mb, unit, "power")
        if UnitExists(unit) then
            StyleHealthBar(hb, unit)
            StylePowerBar(mb, unit)
        end
        local nameFS = (main and main.Name) or frame.name
        if nameFS then
            Mono(nameFS, 11)
            nameFS:SetTextColor(t.text[1], t.text[2], t.text[3])
        end
        local lvlFS = (main and main.LevelText) or frame.levelText
        if lvlFS then
            Mono(lvlFS, 10)
            lvlFS:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])
        end
        SkinUnitAuras(frame)
    end

    local function StyleSmallUnit(frame, unit, chromeTex, hbFallback, mbFallback)
        if not frame then return end
        TintChrome(chromeTex or frame.FrameTexture, t.border)
        local hb = GetHealthBar(frame, hbFallback)
        local mb = GetManaBar(frame, mbFallback)
        TrackBar(hb, unit, "health")
        TrackBar(mb, unit, "power")
        if UnitExists(unit) then
            StyleHealthBar(hb, unit)
            StylePowerBar(mb, unit)
        end
        if frame.Name then
            Mono(frame.Name, 10)
            frame.Name:SetTextColor(t.text[1], t.text[2], t.text[3])
        end
    end

    local function RefreshAll()
        pcall(StylePlayer)
        pcall(StyleTargetLike, TargetFrame, "target", TargetFrameHealthBar, TargetFrameManaBar, TargetFrameNameBackground)
        pcall(StyleTargetLike, FocusFrame, "focus", FocusFrameHealthBar, FocusFrameManaBar, FocusFrameNameBackground)
        pcall(StyleSmallUnit, TargetFrameToT, "targettarget", TargetFrameToT and TargetFrameToT.FrameTexture, TargetFrameToTHealthBar, TargetFrameToTManaBar)
        pcall(StyleSmallUnit, FocusFrameToT, "focustarget", FocusFrameToT and FocusFrameToT.FrameTexture, FocusFrameToTHealthBar, FocusFrameToTManaBar)
        pcall(StyleSmallUnit, PetFrame, "pet", PetFrameTexture, PetFrameHealthBar, PetFrameManaBar)
        pcall(StyleSpellBar, TargetFrameSpellBar)
        pcall(StyleSpellBar, FocusFrameSpellBar)
    end

    -- Re-apply flat style synchronously right after Blizzard's mana/ToT updates so
    -- Blizzard's SetStatusBarAtlas + SetStatusBarColor(1,1,1) never flickers between polls.
    if UnitFrameManaBar_UpdateType then
        hooksecurefunc("UnitFrameManaBar_UpdateType", function(manaBar)
            local unit = manaBar and trackedPowerBars[manaBar]
            if unit then pcall(StylePowerBar, manaBar, unit) end
        end)
    end
    for _, tot in ipairs({
        { frame = TargetFrameToT, unit = "targettarget", hb = TargetFrameToTHealthBar, mb = TargetFrameToTManaBar },
        { frame = FocusFrameToT,  unit = "focustarget",  hb = FocusFrameToTHealthBar,  mb = FocusFrameToTManaBar },
    }) do
        if tot.frame and tot.frame.Update then
            hooksecurefunc(tot.frame, "Update", function(self)
                pcall(StyleSmallUnit, self, tot.unit, self.FrameTexture, tot.hb, tot.mb)
            end)
        end
    end

    local driver = CreateFrame("Frame")
    for _, ev in ipairs({
        "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
        "UNIT_PET", "UNIT_DISPLAYPOWER", "UNIT_CLASSIFICATION_CHANGED", "UNIT_FACTION",
    }) do
        driver:RegisterEvent(ev)
    end
    driver:RegisterUnitEvent("UNIT_AURA", "target", "focus")
    driver:RegisterUnitEvent("UNIT_TARGET", "target", "focus")
    driver:SetScript("OnEvent", RefreshAll)

    local acc = 0.5
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.3 then return end
        acc = 0
        RefreshAll()
    end)
end
