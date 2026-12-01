local _, ns = ...

function ns:InitHUD()
    local t = ns:GetTheme()

    -- Replace Blizzard's player cast bar rather than stacking on top of it.
    local blizzCast = CastingBarFrame or PlayerCastingBarFrame
    if blizzCast then
        blizzCast:UnregisterAllEvents()
        blizzCast:Hide()
        blizzCast:SetScript("OnShow", blizzCast.Hide)
    end

    local castFrame = CreateFrame("Frame", "TokyoNightCastBar", UIParent, "BackdropTemplate")
    castFrame:SetSize(256, 22)
    ns:RestorePosition(castFrame, "CastBar", "CENTER", UIParent, "CENTER", 0, -144)
    ns:ApplyBackdrop(castFrame, t.bg, t.accent)
    ns:MakeMovable(castFrame, "CastBar", "Player Cast Bar")
    castFrame:Hide()

    local bar = CreateFrame("StatusBar", nil, castFrame)
    bar:SetPoint("TOPLEFT", 1, -1)
    bar:SetPoint("BOTTOMRIGHT", -1, 1)
    bar:SetStatusBarTexture(ns.media.bar)
    bar:SetStatusBarColor(t.accent[1], t.accent[2], t.accent[3])

    local spellText = bar:CreateFontString(nil, "OVERLAY")
    spellText:SetFont(ns.media.font, 11, "OUTLINE")
    spellText:SetPoint("LEFT", bar, "LEFT", 6, 0)
    spellText:SetTextColor(t.text[1], t.text[2], t.text[3])

    local timeText = bar:CreateFontString(nil, "OVERLAY")
    timeText:SetFont(ns.media.font, 10, "OUTLINE")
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
        spellText:SetText("TokyoNight Cast Preview")
        castFrame:Show()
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

    if TokyoNightUIDB.showSwingTimer then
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

    local infoBar = CreateFrame("Frame", "TokyoNightInfoPill", UIParent, "BackdropTemplate")
    infoBar:SetSize(356, 22)
    ns:RestorePosition(infoBar, "InfoPill", "TOP", UIParent, "TOP", 0, -6)
    ns:ApplyBackdrop(infoBar, t.bg, t.border)
    ns:MakeMovable(infoBar, "InfoPill", "Top Info Strip")

    local infoText = infoBar:CreateFontString(nil, "OVERLAY")
    infoText:SetFont(ns.media.font, 11, "OUTLINE")
    infoText:SetPoint("CENTER")
    infoText:SetTextColor(t.text[1], t.text[2], t.text[3])

    local elapsedTotal = 0
    infoBar:SetScript("OnUpdate", function(_, elapsed)
        elapsedTotal = elapsedTotal + elapsed
        if elapsedTotal < 1.0 then return end
        elapsedTotal = 0

        local fps = math.floor(GetFramerate() + 0.5)
        local _, _, _, worldMS = GetNetStats()
        local gold = math.floor((GetMoney() or 0) / 10000)
        local coordStr = ""
        local mapID = C_Map and C_Map.GetBestMapForUnit("player")
        if mapID then
            local pos = C_Map.GetPlayerMapPosition(mapID, "player")
            if pos then
                coordStr = string.format("  |cffbb9af7•|r  |cff7dcfff%.1f, %.1f|r", pos.x * 100, pos.y * 100)
            end
        end
        infoText:SetText(string.format("|cff9ece6a%d|r FPS  |cffbb9af7•|r  |cff7aa2f7%d|r ms  |cffbb9af7•|r  |cffe0af68%dg|r%s", fps, worldMS or 0, gold, coordStr))
    end)

    if Minimap then
        Minimap:SetMaskTexture(ns.media.flat)
        if MinimapBackdrop then MinimapBackdrop:Hide() end
        if MinimapBorderTop then MinimapBorderTop:Hide() end
        if MinimapBorder then MinimapBorder:Hide() end
        -- Tell other addons (e.g. LibDBIcon) the minimap is square.
        function GetMinimapShape() return "SQUARE" end

        local mmBorder = CreateFrame("Frame", nil, Minimap, "BackdropTemplate")
        mmBorder:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -1, 1)
        mmBorder:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 1, -1)
        mmBorder:SetFrameLevel(math.max(0, Minimap:GetFrameLevel() - 1))
        ns:ApplyBackdrop(mmBorder, { 0, 0, 0, 0 }, t.border)

        local xpHolder = CreateFrame("Frame", "TokyoNightXPBar", Minimap, "BackdropTemplate")
        xpHolder:SetPoint("TOPLEFT", mmBorder, "BOTTOMLEFT", 0, -4)
        xpHolder:SetPoint("TOPRIGHT", mmBorder, "BOTTOMRIGHT", 0, -4)
        xpHolder:SetHeight(8)
        ns:ApplyBackdrop(xpHolder)

        local xpBar = CreateFrame("StatusBar", nil, xpHolder)
        xpBar:SetPoint("TOPLEFT", 1, -1)
        xpBar:SetPoint("BOTTOMRIGHT", -1, 1)
        xpBar:SetStatusBarTexture(ns.media.bar)
        xpBar:SetStatusBarColor(t.secondary[1], t.secondary[2], t.secondary[3])

        local function UpdateXP()
            local cur, max = UnitXP("player"), UnitXPMax("player")
            if max and max > 0 then
                xpBar:SetMinMaxValues(0, max)
                xpBar:SetValue(cur)
                xpHolder:Show()
            else
                xpHolder:Hide()
            end
        end
        xpHolder:RegisterEvent("PLAYER_XP_UPDATE")
        xpHolder:RegisterEvent("PLAYER_LEVEL_UP")
        xpHolder:RegisterEvent("PLAYER_ENTERING_WORLD")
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
