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

    local function StyleBar(bar, r, g, b)
        if not bar or not bar.SetStatusBarTexture then return end
        local tex = bar:GetStatusBarTexture()
        if not tex or tex:GetTexture() ~= ns.media.flat then
            bar:SetStatusBarTexture(ns.media.flat)
        end
        if r and g and b then
            bar:SetStatusBarColor(r, g, b)
        end
        for _, key in ipairs({ "LeftText", "RightText", "TextString" }) do
            if bar[key] then
                Mono(bar[key], 10)
                bar[key]:SetTextColor(t.text[1], t.text[2], t.text[3])
            end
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

    local function SkinAuraButton(btn)
        if not btn then return end
        local icon = btn.Icon or btn.icon
        if not icon or not icon.IsObjectType or not icon:IsObjectType("Texture") then return end
        if not btn.tokyoAuraSkinned then
            btn.tokyoAuraSkinned = true
            icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            if icon.GetNumMaskTextures and icon.RemoveMaskTexture then
                for i = icon:GetNumMaskTextures(), 1, -1 do
                    local m = icon:GetMaskTexture(i)
                    if m then icon:RemoveMaskTexture(m) end
                end
            end
            StyleFontRegions(btn, 9, 0)
        end
        if not btn.tokyoBorder and not InCombatLockdown() then
            btn.tokyoBorder = ns:AddBorder(btn, t.border)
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
        if sb.SetStatusBarTexture and (not tex or tex:GetTexture() ~= ns.media.flat) then
            sb:SetStatusBarTexture(ns.media.flat)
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
        local r, g, b = ns:BarColor(ns:GetPlayerClassColor())
        StyleBar(GetHealthBar(PlayerFrame, PlayerFrameHealthBar), r, g, b)
        local _, pToken = UnitPowerType("player")
        if ns:IsSecret(pToken) then pToken = nil end
        local pr, pg, pb = ns:GetPowerColor(pToken)
        StyleBar(GetManaBar(PlayerFrame, PlayerFrameManaBar), pr, pg, pb)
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
        if UnitExists(unit) then
            local ur, ug, ub = ns:GetUnitColor(unit)
            StyleBar(GetHealthBar(frame, hbFallback), ns:BarColor(ur, ug, ub))
            local _, pToken = UnitPowerType(unit)
            if ns:IsSecret(pToken) then pToken = nil end
            local pr, pg, pb = ns:GetPowerColor(pToken)
            StyleBar(GetManaBar(frame, mbFallback), pr, pg, pb)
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
        if UnitExists(unit) then
            local ur, ug, ub = ns:GetUnitColor(unit)
            StyleBar(GetHealthBar(frame, hbFallback), ns:BarColor(ur, ug, ub))
            local _, pToken = UnitPowerType(unit)
            if ns:IsSecret(pToken) then pToken = nil end
            local pr, pg, pb = ns:GetPowerColor(pToken)
            StyleBar(GetManaBar(frame, mbFallback), pr, pg, pb)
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

    local driver = CreateFrame("Frame")
    for _, ev in ipairs({
        "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED",
        "UNIT_PET", "UNIT_DISPLAYPOWER", "UNIT_CLASSIFICATION_CHANGED", "UNIT_FACTION",
    }) do
        driver:RegisterEvent(ev)
    end
    driver:RegisterUnitEvent("UNIT_AURA", "target", "focus")
    driver:SetScript("OnEvent", RefreshAll)

    local acc = 0.5
    driver:SetScript("OnUpdate", function(_, elapsed)
        acc = acc + elapsed
        if acc < 0.3 then return end
        acc = 0
        RefreshAll()
    end)
end
