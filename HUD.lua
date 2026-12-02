local _, ns = ...

function ns:InitHUD()
    local t = ns:GetTheme()

    -- Replace Blizzard's player cast bar rather than stacking on top of it.
    ns:DisableBlizzard(PlayerCastingBarFrame or CastingBarFrame)

    local castFrame = CreateFrame("Frame", "TokyoNightCastBar", UIParent, "BackdropTemplate")
    castFrame:SetSize(ns.layout.castWidth or 260, 20)
    ns:RestorePosition(castFrame, "CastBar", ns.layout.castBar[1], UIParent, "BOTTOM", ns.layout.castBar[2], ns.layout.castBar[3])
    ns:ApplyBackdrop(castFrame, t.bg, t.accent)
    ns:MakeMovable(castFrame, "CastBar", "Player Cast Bar")
    castFrame:Hide()

    local bar = CreateFrame("StatusBar", nil, castFrame)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("BOTTOMRIGHT", -1, 1)
    bar:SetStatusBarTexture(ns.media.bar)
    bar:SetStatusBarColor(t.accent[1], t.accent[2], t.accent[3])

    local spellText = bar:CreateFontString(nil, "OVERLAY")
    ns:StyleUnitText(spellText, 12)
    spellText:SetPoint("LEFT", bar, "LEFT", 6, 0)
    spellText:SetTextColor(t.text[1], t.text[2], t.text[3])

    local timeText = bar:CreateFontString(nil, "OVERLAY")
    ns:StyleNumberText(timeText, 11)
    timeText:SetPoint("RIGHT", bar, "RIGHT", -6, 0)
    timeText:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])

    local casting, channeling, previewing = false, false, false
    local startTime, endTime = 0, 0

    castFrame:SetScript("OnUpdate", function(self)
        if not casting and not channeling and not previewing then return end
        local now = GetTime()
        if now >= endTime then
            casting, channeling, previewing = false, false, false
            self:Hide()
            return
        end
        bar:SetValue(channeling and (endTime - now) or (now - startTime))
        timeText:SetText(string.format("%.1f", endTime - now))
    end)

    function ns:TriggerPreview()
        previewing = true
        casting = false
        channeling = false
        startTime = GetTime()
        endTime = startTime + 4.0
        bar:SetMinMaxValues(0, 4.0)
        bar:SetStatusBarColor(t.accent[1], t.accent[2], t.accent[3])
        spellText:SetText("TokyoNight Cast Preview")
        castFrame:Show()
        if ns.unitFrames and ns.unitFrames.target and ns.unitFrames.target.PreviewCast then
            ns.unitFrames.target.PreviewCast()
        end
    end

    local castEvents = CreateFrame("Frame")
    castEvents:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    castEvents:RegisterUnitEvent("UNIT_SPELLCAST_STOP", "player")
    castEvents:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", "player")
    castEvents:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", "player")
    castEvents:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    castEvents:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", "player")
    castEvents:RegisterUnitEvent("UNIT_SPELLCAST_DELAYED", "player")
    castEvents:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_UPDATE", "player")
    castEvents:SetScript("OnEvent", function(_, event)
        if event == "UNIT_SPELLCAST_DELAYED" or event == "UNIT_SPELLCAST_CHANNEL_UPDATE" then
            -- Pushback: re-read the cast window.
            local infoFn = (event == "UNIT_SPELLCAST_DELAYED") and UnitCastingInfo or UnitChannelInfo
            local _, _, _, startMS, endMS = infoFn("player")
            if startMS and endMS then
                startTime, endTime = startMS / 1000, endMS / 1000
                bar:SetMinMaxValues(0, endTime - startTime)
            end
        elseif event == "UNIT_SPELLCAST_START" then
            local name, _, _, startMS, endMS = UnitCastingInfo("player")
            if name and startMS and endMS then
                casting, channeling, previewing = true, false, false
                startTime, endTime = startMS / 1000, endMS / 1000
                bar:SetMinMaxValues(0, endTime - startTime)
                bar:SetStatusBarColor(t.accent[1], t.accent[2], t.accent[3])
                spellText:SetText(name)
                castFrame:Show()
            end
        elseif event == "UNIT_SPELLCAST_CHANNEL_START" then
            local name, _, _, startMS, endMS = UnitChannelInfo("player")
            if name and startMS and endMS then
                casting, channeling, previewing = false, true, false
                startTime, endTime = startMS / 1000, endMS / 1000
                bar:SetMinMaxValues(0, endTime - startTime)
                bar:SetStatusBarColor(t.secondary[1], t.secondary[2], t.secondary[3])
                spellText:SetText(name)
                castFrame:Show()
            end
        else
            casting, channeling = false, false
            if not previewing then castFrame:Hide() end
        end
    end)

    local swingFrame = CreateFrame("Frame", "TokyoNightSwingBar", UIParent, "BackdropTemplate")
    swingFrame:SetSize(256, 6)
    ns:RestorePosition(swingFrame, "SwingBar", "TOP", castFrame, "BOTTOM", 0, -4)
    ns:ApplyBackdrop(swingFrame)
    swingFrame:Hide()

    local swingBar = CreateFrame("StatusBar", nil, swingFrame)
    swingBar:SetPoint("TOPLEFT", 1, -1)
    swingBar:SetPoint("BOTTOMRIGHT", -1, 1)
    swingBar:SetStatusBarTexture(ns.media.bar)
    swingBar:SetStatusBarColor(t.cyan[1], t.cyan[2], t.cyan[3])

    local swingStart, swingEnd = 0, 0
    swingFrame:SetScript("OnUpdate", function(self)
        local now = GetTime()
        if now >= swingEnd then
            self:Hide()
            return
        end
        swingBar:SetValue(now - swingStart)
    end)

    -- The modern client doesn't give addons the combat log, so the swing timer is classic-only.
    if TokyoNightUIDB.showSwingTimer and not ns.isModern then
        local playerGUID = UnitGUID("player")
        local swingEv = CreateFrame("Frame")
        swingEv:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        swingEv:SetScript("OnEvent", function()
            local _, subEvent, _, sourceGUID = CombatLogGetCurrentEventInfo()
            if sourceGUID ~= playerGUID then return end
            local speed
            if subEvent == "SWING_DAMAGE" or subEvent == "SWING_MISSED" then
                speed = UnitAttackSpeed("player")
            elseif subEvent == "RANGE_DAMAGE" or subEvent == "RANGE_MISSED" then
                speed = UnitRangedDamage("player")
            end
            if speed and speed > 0 then
                swingStart = GetTime()
                swingEnd = swingStart + speed
                swingBar:SetMinMaxValues(0, speed)
                swingFrame:Show()
            end
        end)
    end

    -- Statusline, lualine-style: one soft coloured segment (zone) and quiet segments
    -- for the rest. The zone segment turns red/yellow in hostile/contested areas.
    local infoBar = CreateFrame("Frame", "TokyoNightInfoPill", UIParent, "BackdropTemplate")
    infoBar:SetHeight(20)
    ns:RestorePosition(infoBar, "InfoPill", "TOP", UIParent, "TOP", 0, -6)
    ns:ApplyBackdrop(infoBar, t.bg, t.border)
    ns:MakeMovable(infoBar, "InfoPill", "Statusline")

    local segments = {}
    local function Segment(bgColor)
        local seg = CreateFrame("Frame", nil, infoBar)
        seg:SetHeight(18)
        seg.bg = seg:CreateTexture(nil, "BACKGROUND")
        seg.bg:SetAllPoints()
        seg.bg:SetTexture(ns.media.flat)
        if bgColor then
            seg.bg:SetVertexColor(bgColor[1], bgColor[2], bgColor[3], 1)
        else
            seg.bg:SetVertexColor(0, 0, 0, 0)
        end
        seg.text = seg:CreateFontString(nil, "OVERLAY")
        seg.text:SetFont(ns.media.mono, 11, "")
        seg.text:SetPoint("CENTER")
        table.insert(segments, seg)
        return seg
    end

    local zoneSeg = Segment(t.accent)
    zoneSeg.text:SetTextColor(t.dark[1], t.dark[2], t.dark[3])
    local coordSeg = Segment(t.highlight)
    local fpsSeg = Segment()
    local msSeg = Segment()
    local goldSeg = Segment(t.highlight)

    local function Relayout()
        local x = 1
        for _, seg in ipairs(segments) do
            local w = math.ceil(seg.text:GetStringWidth()) + 16
            seg:SetWidth(w)
            seg:ClearAllPoints()
            seg:SetPoint("LEFT", infoBar, "LEFT", x, 0)
            x = x + w
        end
        infoBar:SetWidth(x + 1)
    end

    local PVP_COLORS = { sanctuary = t.teal, friendly = t.green, hostile = t.red, contested = t.amber, combat = t.red, arena = t.red }
    local function UpdateZone()
        local zone = (GetMinimapZoneText and GetMinimapZoneText()) or GetZoneText() or ""
        zoneSeg.text:SetText(zone)
        local pvpType = GetZonePVPInfo and GetZonePVPInfo()
        local c = (pvpType and PVP_COLORS[pvpType]) or t.accent
        zoneSeg.bg:SetVertexColor(c[1], c[2], c[3], 1)
        Relayout()
    end
    for _, ev in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA", "PLAYER_ENTERING_WORLD" }) do
        infoBar:RegisterEvent(ev)
    end
    infoBar:SetScript("OnEvent", UpdateZone)

    local function Hex(c) return string.format("%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255) end
    local muted = Hex(t.textMuted)

    local elapsedTotal = 1
    infoBar:SetScript("OnUpdate", function(_, elapsed)
        elapsedTotal = elapsedTotal + elapsed
        if elapsedTotal < 1.0 then return end
        elapsedTotal = 0

        local fps = math.floor(GetFramerate() + 0.5)
        local _, _, _, worldMS = GetNetStats()
        worldMS = worldMS or 0
        local msColor = (worldMS < 120 and t.green) or (worldMS < 250 and t.amber) or t.red
        fpsSeg.text:SetText(string.format("|cff%s%d|r |cff%sfps|r", Hex(t.text), fps, muted))
        msSeg.text:SetText(string.format("|cff%s%d|r |cff%sms|r", Hex(msColor), worldMS, muted))
        goldSeg.text:SetText(string.format("|cff%s%dg|r", Hex(t.amber), math.floor((GetMoney() or 0) / 10000)))

        local coords = "--"
        local mapID = C_Map and C_Map.GetBestMapForUnit("player")
        local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
        if pos then coords = string.format("%.1f %.1f", pos.x * 100, pos.y * 100) end
        coordSeg.text:SetText("|cff" .. Hex(t.cyan) .. coords .. "|r")
        Relayout()
    end)

    if Minimap then
        Minimap:SetMaskTexture(ns.media.flat)
        if MinimapBackdrop then MinimapBackdrop:Hide() end
        if MinimapBorderTop then MinimapBorderTop:Hide() end
        if MinimapBorder then MinimapBorder:Hide() end
        -- Tell other addons (e.g. LibDBIcon) the minimap is square.
        function GetMinimapShape() return "SQUARE" end

        -- Modern header (zone name + clock): keep Blizzard's buttons, swap the gold art
        -- for a flat themed strip and the TokyoNight font.
        local header = MinimapCluster and MinimapCluster.BorderTop
        if header then
            header:SetAlpha(0)
            local strip = CreateFrame("Frame", nil, MinimapCluster, "BackdropTemplate")
            strip:SetAllPoints(header)
            strip:SetFrameLevel(math.max(0, MinimapCluster:GetFrameLevel()))
            ns:ApplyBackdrop(strip, t.bg, t.border)
        end
        if MinimapZoneText then
            MinimapZoneText:SetFont(ns.media.mono, 11, "")
            MinimapZoneText:SetShadowOffset(1, -1)
        end
        if TimeManagerClockTicker then
            TimeManagerClockTicker:SetFont(ns.media.mono, 11, "")
            TimeManagerClockTicker:SetTextColor(t.text[1], t.text[2], t.text[3])
        end
        -- The minimap already zooms with the mouse wheel; hide the +/- buttons.
        if Minimap.ZoomIn then Minimap.ZoomIn:SetAlpha(0) Minimap.ZoomIn:EnableMouse(false) end
        if Minimap.ZoomOut then Minimap.ZoomOut:SetAlpha(0) Minimap.ZoomOut:EnableMouse(false) end

        local mmBorder = CreateFrame("Frame", nil, Minimap, "BackdropTemplate")
        mmBorder:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -1, 1)
        mmBorder:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 1, -1)
        mmBorder:SetFrameLevel(math.max(0, Minimap:GetFrameLevel() - 1))
        ns:ApplyBackdrop(mmBorder, { 0, 0, 0, 0 }, t.border)

        -- The minimap strip replaces Blizzard's full-width XP bar.
        if MainStatusTrackingBarContainer then
            ns:KeepHidden(MainStatusTrackingBarContainer) -- modern client (Edit Mode frame: don't move it)
        else
            ns:DisableBlizzard(MainMenuExpBar) -- classic client
        end

        -- Sits below the minimap's coordinate readout instead of covering it.
        local xpHolder = CreateFrame("Frame", "TokyoNightXPBar", Minimap, "BackdropTemplate")
        xpHolder:SetWidth(Minimap:GetWidth() + 2)
        ns:RestorePosition(xpHolder, "XPBar", "TOP", mmBorder, "BOTTOM", 0, -20)
        ns:MakeMovable(xpHolder, "XPBar", "XP Bar")
        xpHolder:SetHeight(14)
        xpHolder:EnableMouse(true)
        ns:ApplyBackdrop(xpHolder)

        -- Rested XP drawn as a faint fill behind the real XP.
        local restBar = CreateFrame("StatusBar", nil, xpHolder)
        restBar:SetPoint("TOPLEFT", 1, -1)
        restBar:SetPoint("BOTTOMRIGHT", -1, 1)
        restBar:SetStatusBarTexture(ns.media.bar)
        restBar:SetStatusBarColor(t.accent[1], t.accent[2], t.accent[3], 0.35)

        local xpBar = CreateFrame("StatusBar", nil, xpHolder)
        xpBar:SetAllPoints(restBar)
        xpBar:SetFrameLevel(restBar:GetFrameLevel() + 1)
        xpBar:SetStatusBarTexture(ns.media.bar)
        xpBar:SetStatusBarColor(t.secondary[1], t.secondary[2], t.secondary[3])

        local xpText = xpBar:CreateFontString(nil, "OVERLAY")
        xpText:SetFont(ns.media.mono, 10, "")
        xpText:SetShadowOffset(1, -1)
        xpText:SetShadowColor(0, 0, 0, 0.9)
        xpText:SetPoint("CENTER")
        xpText:SetTextColor(t.text[1], t.text[2], t.text[3])

        local function Comma(n)
            return BreakUpLargeNumbers and BreakUpLargeNumbers(n) or tostring(n)
        end

        local function UpdateXP()
            local cur, max = UnitXP("player"), UnitXPMax("player")
            if not max or max <= 0 or (IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel()) then
                xpHolder:Hide()
                return
            end
            local rested = GetXPExhaustion() or 0
            xpBar:SetMinMaxValues(0, max)
            xpBar:SetValue(cur)
            restBar:SetMinMaxValues(0, max)
            restBar:SetValue(math.min(max, cur + rested))
            xpText:SetText(string.format("%.1f%%", cur / max * 100))
            xpHolder:Show()
        end

        xpHolder:SetScript("OnEnter", function(self)
            local cur, max = UnitXP("player"), UnitXPMax("player")
            if not max or max <= 0 then return end
            local rested = GetXPExhaustion() or 0
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
            GameTooltip:AddLine("Level " .. UnitLevel("player"), t.text[1], t.text[2], t.text[3])
            GameTooltip:AddDoubleLine("Experience", string.format("%s / %s (%.1f%%)", Comma(cur), Comma(max), cur / max * 100),
                t.textMuted[1], t.textMuted[2], t.textMuted[3], t.secondary[1], t.secondary[2], t.secondary[3])
            GameTooltip:AddDoubleLine("To level", Comma(max - cur),
                t.textMuted[1], t.textMuted[2], t.textMuted[3], t.text[1], t.text[2], t.text[3])
            if rested > 0 then
                GameTooltip:AddDoubleLine("Rested", string.format("%s (%.1f%%)", Comma(rested), rested / max * 100),
                    t.textMuted[1], t.textMuted[2], t.textMuted[3], t.accent[1], t.accent[2], t.accent[3])
            end
            GameTooltip:Show()
        end)
        xpHolder:SetScript("OnLeave", function() GameTooltip:Hide() end)

        xpHolder:RegisterEvent("PLAYER_XP_UPDATE")
        xpHolder:RegisterEvent("PLAYER_LEVEL_UP")
        xpHolder:RegisterEvent("PLAYER_ENTERING_WORLD")
        xpHolder:RegisterEvent("UPDATE_EXHAUSTION")
        xpHolder:SetScript("OnEvent", UpdateXP)
    end

    local afkScreen = CreateFrame("Frame", "TokyoNightAFKScreen", UIParent, "BackdropTemplate")
    afkScreen:SetAllPoints(UIParent)
    afkScreen:SetFrameStrata("LOW")
    afkScreen:SetBackdrop({ bgFile = ns.media.flat })
    afkScreen:SetBackdropColor(0.08, 0.09, 0.13, 0.62)
    afkScreen:Hide()

    local afkCard = CreateFrame("Frame", nil, afkScreen, "BackdropTemplate")
    afkCard:SetSize(330, 76)
    afkCard:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 90)
    ns:ApplyBackdrop(afkCard, t.bgAlt, t.secondary)

    local afkTitle = afkCard:CreateFontString(nil, "OVERLAY")
    afkTitle:SetFont(ns.media.font, 15, "OUTLINE")
    afkTitle:SetPoint("TOP", 0, -14)
    afkTitle:SetText("|cff7aa2f7TokyoNight|r |cffbb9af7AFK Mode|r")

    local afkSub = afkCard:CreateFontString(nil, "OVERLAY")
    afkSub:SetFont(ns.media.font, 11, "")
    afkSub:SetPoint("BOTTOM", 0, 14)
    afkSub:SetTextColor(t.text[1], t.text[2], t.text[3])

    afkScreen:RegisterEvent("PLAYER_FLAGS_CHANGED")
    afkScreen:SetScript("OnEvent", function(self)
        if not TokyoNightUIDB.afkDim then return end
        if UnitIsAFK("player") then
            afkSub:SetText((UnitName("player") or "") .. "  |cff565f89//|r  " .. (GetRealZoneText() or "Azeroth"))
            self:Show()
        else
            self:Hide()
        end
    end)
end
