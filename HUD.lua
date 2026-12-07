local _, ns = ...

local function RestylePlayerCastBar(t)
    local sb = PlayerCastingBarFrame or CastingBarFrame
    if not sb then return end

    local function ApplyStyle(isChannel)
        local tex = sb.GetStatusBarTexture and sb:GetStatusBarTexture()
        if sb.SetStatusBarTexture and (not tex or tex:GetTexture() ~= ns.media.flat) then
            sb:SetStatusBarTexture(ns.media.flat)
        end
        local c = isChannel and t.secondary or t.accent
        if sb.SetStatusBarColor then
            sb:SetStatusBarColor(c[1], c[2], c[3])
        end
        if sb.Background then
            sb.Background:SetTexture(ns.media.flat)
            sb.Background:SetVertexColor(t.bg[1], t.bg[2], t.bg[3], 0.94)
        end
        if sb.Border then sb.Border:SetAlpha(0) end
        if sb.TextBorder then sb.TextBorder:SetAlpha(0) end
        if sb.BorderShield then
            if sb.BorderShield.SetDesaturated then sb.BorderShield:SetDesaturated(true) end
            sb.BorderShield:SetVertexColor(t.textMuted[1], t.textMuted[2], t.textMuted[3], 1)
        end
        if sb.Spark then
            sb.Spark:SetVertexColor(t.cyan[1], t.cyan[2], t.cyan[3], 0.9)
        end
        if sb.Text then
            ns:StyleUnitText(sb.Text, 11)
        end
        if sb.Icon and not sb.tokyoIconSkinned then
            sb.tokyoIconSkinned = true
            sb.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
        if not sb.tokyoBorder and not InCombatLockdown() then
            sb.tokyoBorder = ns:AddBorder(sb, t.border)
        end
    end

    pcall(ApplyStyle, false)

    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_START", "player")
    ev:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", "player")
    if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid("UNIT_SPELLCAST_EMPOWER_START") then
        pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_EMPOWER_START", "player")
    end
    ev:SetScript("OnEvent", function(_, event)
        pcall(ApplyStyle, event == "UNIT_SPELLCAST_CHANNEL_START")
    end)
end

function ns:InitHUD()
    local t = ns:GetTheme()

    RestylePlayerCastBar(t)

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
        -- Strip the faint circular compass / blob ring inside the square minimap.
        if MinimapCompassTexture then
            MinimapCompassTexture:SetTexture(nil)
            MinimapCompassTexture:Hide()
        end
        if Minimap.SetArchBlobRingScalar then pcall(Minimap.SetArchBlobRingScalar, Minimap, 0) end
        if Minimap.SetQuestBlobRingScalar then pcall(Minimap.SetQuestBlobRingScalar, Minimap, 0) end
        for _, r in ipairs({ Minimap:GetRegions() }) do
            if r and r:IsObjectType("Texture") then
                local atlas = r.GetAtlas and r:GetAtlas()
                local tex = r.GetTexture and r:GetTexture()
                local s = (type(atlas) == "string" and atlas:lower()) or (type(tex) == "string" and tex:lower()) or ""
                if s:find("compass") or s:find("ring") or s:find("border") or s:find("circle") then
                    r:SetAlpha(0)
                end
            end
        end
        -- Tell other addons (e.g. LibDBIcon) the minimap is square.
        function GetMinimapShape() return "SQUARE" end

        local mmBorder = CreateFrame("Frame", nil, Minimap, "BackdropTemplate")
        mmBorder:SetPoint("TOPLEFT", Minimap, "TOPLEFT", -1, 1)
        mmBorder:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", 1, -1)
        mmBorder:SetFrameLevel(math.max(0, Minimap:GetFrameLevel() - 1))
        ns:ApplyBackdrop(mmBorder, { 0, 0, 0, 0 }, t.border)

        -- Minimap header: hide duplicate gold zone header (statusline already shows zone +
        -- coords) or restyle it into a flat Moon strip when hideMinimapHeader is off.
        local header = MinimapCluster and MinimapCluster.BorderTop
        if TokyoNightUIDB.hideMinimapHeader then
            if header then ns:KeepHidden(header) end
            if MinimapCluster and MinimapCluster.ZoneTextButton then
                ns:KeepHidden(MinimapCluster.ZoneTextButton)
            end
            if MinimapZoneTextButton then ns:KeepHidden(MinimapZoneTextButton) end
            if MinimapCluster and MinimapCluster.HeaderUnderlay then
                ns:KeepHidden(MinimapCluster.HeaderUnderlay)
            end
            -- Subtle mono clock tucked cleanly right above the top-left of the minimap.
            local miniClock = CreateFrame("Frame", "TokyoNightMiniClock", Minimap, "BackdropTemplate")
            miniClock:SetFrameLevel(Minimap:GetFrameLevel() + 6)
            miniClock:SetSize(46, 16)
            miniClock:SetPoint("BOTTOMLEFT", mmBorder, "TOPLEFT", 0, 3)
            ns:ApplyBackdrop(miniClock, { t.bg[1], t.bg[2], t.bg[3], 0.90 }, t.border)
            local mcText = miniClock:CreateFontString(nil, "OVERLAY")
            mcText:SetFont(ns.media.mono, 10, "")
            mcText:SetPoint("CENTER")
            mcText:SetTextColor(t.text[1], t.text[2], t.text[3])
            local clockAcc = 1
            miniClock:SetScript("OnUpdate", function(_, elapsed)
                clockAcc = clockAcc + elapsed
                if clockAcc < 1 then return end
                clockAcc = 0
                local military = GetCVarBool and GetCVarBool("timeMgrUseMilitaryTime")
                local fmt = military and "%H:%M" or "%I:%M"
                mcText:SetText((date(fmt):gsub("^0", "")))
            end)
            -- Hide Blizzard's clock both now and if Blizzard_TimeManager loads later.
            local function HideBlizzClock()
                if TimeManagerClockButton then ns:KeepHidden(TimeManagerClockButton) end
                if TimeManagerClockTicker then TimeManagerClockTicker:SetAlpha(0) end
            end
            HideBlizzClock()
            local tmWatcher = CreateFrame("Frame")
            tmWatcher:RegisterEvent("ADDON_LOADED")
            tmWatcher:SetScript("OnEvent", function(self, _, loaded)
                if loaded == "Blizzard_TimeManager" then
                    HideBlizzClock()
                    self:UnregisterEvent("ADDON_LOADED")
                end
            end)
        else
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
        end

        -- The minimap already zooms with the mouse wheel; hide the +/- buttons.
        if Minimap.ZoomIn then Minimap.ZoomIn:SetAlpha(0) Minimap.ZoomIn:EnableMouse(false) end
        if Minimap.ZoomOut then Minimap.ZoomOut:SetAlpha(0) Minimap.ZoomOut:EnableMouse(false) end

        -- Fade circular Blizzard & addon minimap buttons until hovered (zero reparenting).
        if TokyoNightUIDB.fadeMinimapButtons then
            local keepVisible = {}
            local function MarkKeep(f) if f then keepVisible[f] = true end end
            MarkKeep(mmBorder)
            MarkKeep(Minimap)
            MarkKeep(QueueStatusButton)
            MarkKeep(MiniMapMailFrame)
            if MinimapCluster then
                MarkKeep(MinimapCluster.MinimapContainer)
                MarkKeep(MinimapCluster.IndicatorFrame)
                MarkKeep(MinimapCluster.BorderTop)
                MarkKeep(MinimapCluster.ZoneTextButton)
            end

            local function CollectMinimapButtons()
                local list = {}
                local seen = {}
                local function Add(f)
                    if not f or seen[f] or keepVisible[f] then return end
                    if f.IsForbidden and f:IsForbidden() then return end
                    seen[f] = true
                    list[#list + 1] = f
                end
                for _, b in ipairs({
                    GameTimeFrame,
                    AddonCompartmentFrame,
                    MinimapCluster and MinimapCluster.Tracking,
                    MinimapCluster and MinimapCluster.InstanceDifficulty,
                    MiniMapWorldMapButton,
                    MinimapToggleButton,
                    MiniMapTracking,
                    MiniMapTrackingButton,
                    TimeManagerClockButton and (not TokyoNightUIDB.hideMinimapHeader) and TimeManagerClockButton or nil,
                }) do
                    Add(b)
                end
                -- Scan Minimap, MinimapContainer, and MinimapCluster for small circular
                -- buttons (LibDBIcon, Questie, day/night moon icon, etc.).
                for _, parent in ipairs({
                    Minimap,
                    MinimapCluster and MinimapCluster.MinimapContainer,
                    MinimapCluster,
                }) do
                    if parent and parent.GetChildren then
                        for _, child in ipairs({ parent:GetChildren() }) do
                            if child and not keepVisible[child] then
                                local name = child.GetName and child:GetName() or ""
                                if not name:find("^TokyoNight") then
                                    local w = child.GetWidth and child:GetWidth() or 0
                                    local h = child.GetHeight and child:GetHeight() or 0
                                    if w > 0 and w <= 56 and h > 0 and h <= 56 then
                                        Add(child)
                                    end
                                end
                            end
                        end
                    end
                end
                return list
            end

            local mmHoverDriver = CreateFrame("Frame")
            local mmAcc = 0.2
            mmHoverDriver:SetScript("OnUpdate", function(_, elapsed)
                mmAcc = mmAcc + elapsed
                if mmAcc < 0.15 then return end
                mmAcc = 0
                local buttons = CollectMinimapButtons()
                local hovered = (EditModeManagerFrame and EditModeManagerFrame:IsShown())
                    or Minimap:IsMouseOver(18, -18, -18, 18)
                    or (MinimapCluster and MinimapCluster:IsMouseOver(8, -8, -8, 8))
                if not hovered then
                    for _, b in ipairs(buttons) do
                        if b:IsShown() and b:IsMouseOver() then
                            hovered = true
                            break
                        end
                    end
                end
                local target = hovered and 1 or 0
                for _, b in ipairs(buttons) do
                    if b:IsShown() then
                        ns:FadeFrame(b, target, hovered and 0.14 or 0.22)
                    end
                end
            end)
        end

        -- The compact minimap strip replaces Blizzard's full-width XP/status bars (kept
        -- hidden without moving them so Edit Mode stays untainted).
        ns:KeepHidden(MainStatusTrackingBarContainer)
        ns:KeepHidden(SecondaryStatusTrackingBarContainer)

        local xpHolder = CreateFrame("Frame", "TokyoNightXPBar", Minimap, "BackdropTemplate")
        xpHolder:SetWidth(Minimap:GetWidth() + 2)
        ns:RestorePosition(xpHolder, "XPBar", "TOP", mmBorder, "BOTTOM", 0, -20)
        ns:MakeMovable(xpHolder, "XPBar", "XP / Rep Bar")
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

        local STANDING_LABELS = {
            "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted",
        }

        local function GetWatchedRep()
            if C_Reputation and C_Reputation.GetWatchedFactionData then
                local d = C_Reputation.GetWatchedFactionData()
                if d and d.name and d.name ~= "" then
                    local minVal = d.currentReactionThreshold or 0
                    local maxVal = d.nextReactionThreshold or 0
                    local curVal = d.currentStanding or 0
                    local standing = STANDING_LABELS[d.reaction] or ""
                    return d.name, standing, curVal - minVal, math.max(1, maxVal - minVal)
                end
            elseif GetWatchedFactionInfo then
                local name, reaction, minVal, maxVal, curVal = GetWatchedFactionInfo()
                if name and name ~= "" then
                    return name, STANDING_LABELS[reaction] or "", curVal - minVal, math.max(1, maxVal - minVal)
                end
            end
        end

        local barMode = "xp"

        local function UpdateXP()
            local isMax = IsPlayerAtEffectiveMaxLevel and IsPlayerAtEffectiveMaxLevel()
            local cur, max = UnitXP("player"), UnitXPMax("player")
            if not isMax and max and max > 0 then
                barMode = "xp"
                local rested = GetXPExhaustion() or 0
                xpBar:SetStatusBarColor(t.secondary[1], t.secondary[2], t.secondary[3])
                xpBar:SetMinMaxValues(0, max)
                xpBar:SetValue(cur)
                restBar:SetMinMaxValues(0, max)
                restBar:SetValue(math.min(max, cur + rested))
                restBar:Show()
                xpText:SetText(string.format("%.1f%%", cur / max * 100))
                xpHolder:Show()
                return
            end

            -- Max level: show watched Reputation, or fall back to Honor.
            local repName, _, repCur, repMax = GetWatchedRep()
            if repName then
                barMode = "rep"
                restBar:Hide()
                xpBar:SetStatusBarColor(t.teal[1], t.teal[2], t.teal[3])
                xpBar:SetMinMaxValues(0, repMax)
                xpBar:SetValue(math.max(0, math.min(repMax, repCur)))
                xpText:SetText(string.format("%.1f%%", math.max(0, repCur) / repMax * 100))
                xpHolder:Show()
                return
            end

            if UnitHonor and UnitHonorMax then
                local hCur, hMax = UnitHonor("player"), UnitHonorMax("player")
                if hMax and hMax > 0 then
                    barMode = "honor"
                    restBar:Hide()
                    xpBar:SetStatusBarColor(t.red[1], t.red[2], t.red[3])
                    xpBar:SetMinMaxValues(0, hMax)
                    xpBar:SetValue(hCur or 0)
                    xpText:SetText(string.format("H %.0f%%", (hCur or 0) / hMax * 100))
                    xpHolder:Show()
                    return
                end
            end

            xpHolder:Hide()
        end

        xpHolder:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
            if barMode == "xp" then
                local cur, max = UnitXP("player"), UnitXPMax("player")
                if not max or max <= 0 then return end
                local rested = GetXPExhaustion() or 0
                GameTooltip:AddLine("Level " .. UnitLevel("player"), t.text[1], t.text[2], t.text[3])
                GameTooltip:AddDoubleLine("Experience", string.format("%s / %s (%.1f%%)", Comma(cur), Comma(max), cur / max * 100),
                    t.textMuted[1], t.textMuted[2], t.textMuted[3], t.secondary[1], t.secondary[2], t.secondary[3])
                GameTooltip:AddDoubleLine("To level", Comma(max - cur),
                    t.textMuted[1], t.textMuted[2], t.textMuted[3], t.text[1], t.text[2], t.text[3])
                if rested > 0 then
                    GameTooltip:AddDoubleLine("Rested", string.format("%s (%.1f%%)", Comma(rested), rested / max * 100),
                        t.textMuted[1], t.textMuted[2], t.textMuted[3], t.accent[1], t.accent[2], t.accent[3])
                end
            elseif barMode == "rep" then
                local repName, standing, repCur, repMax = GetWatchedRep()
                if not repName then return end
                GameTooltip:AddLine(repName, t.text[1], t.text[2], t.text[3])
                if standing ~= "" then
                    GameTooltip:AddDoubleLine("Standing", standing,
                        t.textMuted[1], t.textMuted[2], t.textMuted[3], t.teal[1], t.teal[2], t.teal[3])
                end
                GameTooltip:AddDoubleLine("Progress", string.format("%s / %s (%.1f%%)", Comma(repCur), Comma(repMax), math.max(0, repCur) / repMax * 100),
                    t.textMuted[1], t.textMuted[2], t.textMuted[3], t.text[1], t.text[2], t.text[3])
            elseif barMode == "honor" and UnitHonor and UnitHonorMax then
                local hCur, hMax = UnitHonor("player") or 0, UnitHonorMax("player") or 1
                local hLvl = UnitHonorLevel and UnitHonorLevel("player") or 0
                GameTooltip:AddLine("Honor Level " .. hLvl, t.text[1], t.text[2], t.text[3])
                GameTooltip:AddDoubleLine("Honor", string.format("%s / %s (%.1f%%)", Comma(hCur), Comma(hMax), hCur / hMax * 100),
                    t.textMuted[1], t.textMuted[2], t.textMuted[3], t.red[1], t.red[2], t.red[3])
            end
            GameTooltip:Show()
        end)
        xpHolder:SetScript("OnLeave", function() GameTooltip:Hide() end)

        xpHolder:RegisterEvent("PLAYER_XP_UPDATE")
        xpHolder:RegisterEvent("PLAYER_LEVEL_UP")
        xpHolder:RegisterEvent("PLAYER_ENTERING_WORLD")
        xpHolder:RegisterEvent("UPDATE_EXHAUSTION")
        xpHolder:RegisterEvent("UPDATE_FACTION")
        if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid("HONOR_XP_UPDATE") then
            pcall(xpHolder.RegisterEvent, xpHolder, "HONOR_XP_UPDATE")
        end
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
