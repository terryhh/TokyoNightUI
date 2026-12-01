local _, ns = ...

-- castPlacement: "above", "below" (default) or { point, x, y, width } relative to UIParent BOTTOM.
local function CreateUnitFrame(name, unit, width, height, powerHeight, showPower, showCast, castPlacement)
    local t = ns:GetTheme()
    local frame = CreateFrame("Button", name, UIParent, "SecureUnitButtonTemplate,BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetAttribute("unit", unit)
    frame:SetAttribute("*type1", "target")
    frame:SetAttribute("*type2", "togglemenu")
    -- Buttons only receive left-clicks by default; without this the menu never opens.
    frame:RegisterForClicks("AnyUp")
    frame:SetAttribute("shift-type1", "focus") -- Shift+click sets focus securely
    RegisterUnitWatch(frame)
    frame.tokyoUnitWatch = true
    ns:ApplyBackdrop(frame)

    local hpHeight = showPower and (height - powerHeight - 3) or (height - 2)
    local hp = CreateFrame("StatusBar", nil, frame)
    hp:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -1)
    hp:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -1)
    hp:SetHeight(hpHeight)
    hp:SetStatusBarTexture(ns.media.bar)
    frame.hp = hp

    local hpBg = hp:CreateTexture(nil, "BACKGROUND")
    hpBg:SetAllPoints(hp)
    hpBg:SetTexture(ns.media.flat)
    hpBg:SetVertexColor(t.bg[1], t.bg[2], t.bg[3], 0.94)

    local textSize = (height >= 40 and 14) or (height >= 28 and 12) or 11
    local nameText = hp:CreateFontString(nil, "OVERLAY")
    ns:StyleUnitText(nameText, textSize)
    nameText:SetPoint("LEFT", hp, "LEFT", 7, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWidth(width * 0.60)
    nameText:SetWordWrap(false)
    frame.nameText = nameText

    local hpText = hp:CreateFontString(nil, "OVERLAY")
    ns:StyleNumberText(hpText, textSize - 1)
    hpText:SetPoint("RIGHT", hp, "RIGHT", -7, 0)
    hpText:SetJustifyH("RIGHT")
    frame.hpText = hpText


    if showPower then
        local power = CreateFrame("StatusBar", nil, frame)
        power:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, 1)
        power:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, 1)
        power:SetHeight(powerHeight)
        power:SetStatusBarTexture(ns.media.bar)
        frame.power = power

        local pBg = power:CreateTexture(nil, "BACKGROUND")
        pBg:SetAllPoints(power)
        pBg:SetTexture(ns.media.flat)
        pBg:SetVertexColor(0.07, 0.08, 0.11, 0.96)
    end

    if showCast then
        local cb = CreateFrame("Frame", nil, frame, "BackdropTemplate")
        -- Big enough to read an interrupt at a glance.
        local custom = type(castPlacement) == "table" and castPlacement
        cb:SetSize(custom and custom[4] or width, 20)
        if custom then
            cb:SetParent(UIParent)
            local key = (name or unit) .. "Cast"
            ns:RestorePosition(cb, key, custom[1], UIParent, "BOTTOM", custom[2], custom[3])
            ns:MakeMovable(cb, key, (unit == "target" and "Target" or unit) .. " Cast Bar")
        elseif castPlacement == "above" then
            cb:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, ns.GAP)
        else
            cb:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -ns.GAP)
        end
        ns:ApplyBackdrop(cb)
        cb:Hide()

        local cbBar = CreateFrame("StatusBar", nil, cb)
        cbBar:SetPoint("TOPLEFT", 1, -1)
        cbBar:SetPoint("BOTTOMRIGHT", -1, 1)
        cbBar:SetStatusBarTexture(ns.media.bar)
        cbBar:SetStatusBarColor(t.amber[1], t.amber[2], t.amber[3])

        local cbSpell = cbBar:CreateFontString(nil, "OVERLAY")
        ns:StyleUnitText(cbSpell, 12)
        cbSpell:SetPoint("LEFT", 5, 0)

        local cbTime = cbBar:CreateFontString(nil, "OVERLAY")
        ns:StyleNumberText(cbTime, 11)
        cbTime:SetPoint("RIGHT", -5, 0)

        local active, isChannel, sTime, eTime = false, false, 0, 0
        cb:SetScript("OnUpdate", function(self)
            if not active then return end
            local now = GetTime()
            if now >= eTime then
                active = false
                self:Hide()
                return
            end
            local val = isChannel and (eTime - now) or (now - sTime)
            cbBar:SetValue(val)
            cbTime:SetText(string.format("%.1f", eTime - now))
        end)

        local cbEv = CreateFrame("Frame")
        cbEv:RegisterUnitEvent("UNIT_SPELLCAST_START", unit)
        cbEv:RegisterUnitEvent("UNIT_SPELLCAST_STOP", unit)
        cbEv:RegisterUnitEvent("UNIT_SPELLCAST_FAILED", unit)
        cbEv:RegisterUnitEvent("UNIT_SPELLCAST_INTERRUPTED", unit)
        cbEv:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_START", unit)
        cbEv:RegisterUnitEvent("UNIT_SPELLCAST_CHANNEL_STOP", unit)
        if unit == "target" then
            cbEv:RegisterEvent("PLAYER_TARGET_CHANGED")
        elseif unit == "focus" then
            cbEv:RegisterEvent("PLAYER_FOCUS_CHANGED")
        end
        local function UpdateCast()
            local spell, _, _, startMS, endMS, _, _, notInterruptible = UnitCastingInfo(unit)
            isChannel = false
            if not spell then
                spell, _, _, startMS, endMS, _, notInterruptible = UnitChannelInfo(unit)
                isChannel = true
            end
            if spell and startMS and endMS then
                active = true
                sTime = startMS / 1000
                eTime = endMS / 1000
                cbBar:SetMinMaxValues(0, eTime - sTime)
                cbSpell:SetText(spell)
                if notInterruptible then
                    cbBar:SetStatusBarColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])
                else
                    cbBar:SetStatusBarColor(t.amber[1], t.amber[2], t.amber[3])
                end
                cb:Show()
            else
                active = false
                cb:Hide()
            end
        end
        -- Enemy cast timings can be secret values on modern clients; hide rather than error.
        cbEv:SetScript("OnEvent", function()
            if not pcall(UpdateCast) then
                active = false
                cb:Hide()
            end
        end)
    end

    local function UpdateUnit()
        if not UnitExists(unit) then return end
        local r, g, b = ns:GetUnitColor(unit)
        hp:SetStatusBarColor(ns:BarColor(r, g, b))

        local cur = UnitHealth(unit)
        local max = UnitHealthMax(unit)
        if max then hp:SetMinMaxValues(0, max) end
        if cur then hp:SetValue(cur) end

        local tag = ""
        local cls = UnitClassification(unit)
        if ns:IsSecret(cls) then cls = nil end
        if cls == "worldboss" then tag = "|cfff7768eBoss|r "
        elseif cls == "rareelite" then tag = "|cffbb9af7Rare+|r "
        elseif cls == "elite" then tag = "|cffe0af68+|r "
        elseif cls == "rare" then tag = "|cffbb9af7Rare|r " end
        if ns:IsSecret(UnitName(unit)) then
            nameText:SetText(UnitName(unit))
        else
            nameText:SetText(tag .. (UnitName(unit) or ""))
        end
        if UnitIsDeadOrGhost(unit) then
            hpText:SetText("DEAD")
        else
            ns:SetValueText(hpText, cur)
        end


        if frame.power then
            local pType, pToken = UnitPowerType(unit)
            if ns:IsSecret(pToken) then pType, pToken = nil, nil end
            frame.power:SetStatusBarColor(ns:GetPowerColor(pToken))
            local pCur = UnitPower(unit)
            local pMax = UnitPowerMax(unit)
            if pMax then frame.power:SetMinMaxValues(0, pMax) end
            if pCur then frame.power:SetValue(pCur) end
        end
    end

    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("UNIT_HEALTH")
    frame:RegisterEvent("UNIT_MAXHEALTH")
    frame:RegisterEvent("UNIT_POWER_UPDATE")
    frame:RegisterEvent("UNIT_MAXPOWER")
    frame:RegisterEvent("UNIT_DISPLAYPOWER")
    frame:RegisterEvent("UNIT_NAME_UPDATE")
    if unit == "target" then
        frame:RegisterEvent("PLAYER_TARGET_CHANGED")
    elseif unit == "targettarget" then
        frame:RegisterEvent("PLAYER_TARGET_CHANGED")
        frame:RegisterEvent("UNIT_TARGET")
    elseif unit == "pet" then
        frame:RegisterEvent("UNIT_PET")
    elseif unit == "focus" then
        frame:RegisterEvent("PLAYER_FOCUS_CHANGED")
    end

    frame:SetScript("OnEvent", function(_, event, arg1)
        if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_TARGET_CHANGED" or event == "UNIT_PET"
            or event == "PLAYER_FOCUS_CHANGED"
            or arg1 == unit or (unit == "targettarget" and arg1 == "target") then
            pcall(UpdateUnit)
        end
    end)

    -- Unit events never fire for "targettarget", so poll it.
    if unit == "targettarget" then
        local acc = 0
        frame:HookScript("OnUpdate", function(_, elapsed)
            acc = acc + elapsed
            if acc < 0.2 then return end
            acc = 0
            pcall(UpdateUnit)
        end)
    end

    frame:SetScript("OnEnter", function(self)
        GameTooltip_SetDefaultAnchor(GameTooltip, self)
        GameTooltip:SetUnit(unit)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)

    frame.UpdateUnit = UpdateUnit
    ns.unitFrames = ns.unitFrames or {}
    ns.unitFrames[unit] = frame
    return frame
end

function ns:InitUnitFrames()
    ns:DisableBlizzard(PlayerFrame)
    ns:DisableBlizzard(TargetFrame)
    ns:DisableBlizzard(PetFrame)
    ns:DisableBlizzard(FocusFrame)
    local L = ns.layout

    local W, G = ns.UNIT_W, ns.GAP
    local player = CreateUnitFrame("TokyoNightPlayerFrame", "player", W, 44, 8, true, false)
    ns:RestorePosition(player, "PlayerFrame", L.player[1], UIParent, "BOTTOM", L.player[2], L.player[3])
    ns:MakeMovable(player, "PlayerFrame", "Player Frame")

    -- Its cast bar goes in the centre column, right above the player's: the cast you watch
    -- for interrupts gets the most visible spot.
    local L0 = ns.layout
    local targetCast = { "BOTTOM", 0, L0.targetCastY, L0.castWidth }
    local target = CreateUnitFrame("TokyoNightTargetFrame", "target", W, 44, 8, true, true, targetCast)
    ns:RestorePosition(target, "TargetFrame", L.target[1], UIParent, "BOTTOM", L.target[2], L.target[3])
    ns:MakeMovable(target, "TargetFrame", "Target Frame")

    -- Mirrored slim rows: pet above the player, target-of-target above the target.
    local tot = CreateUnitFrame("TokyoNightToTFrame", "targettarget", W, 18, 0, false, false)
    ns:RestorePosition(tot, "TargetOfTarget", "BOTTOMLEFT", target, "TOPLEFT", 0, G)
    ns:MakeMovable(tot, "TargetOfTarget", "Target of Target")

    local pet = CreateUnitFrame("TokyoNightPetFrame", "pet", W, 18, 3, true, false)
    ns:RestorePosition(pet, "PetFrame", "BOTTOMLEFT", player, "TOPLEFT", 0, G)
    ns:MakeMovable(pet, "PetFrame", "Pet Frame")

    -- Focus: essential for interrupts and crowd control in dungeons and battlegrounds.
    local focus = CreateUnitFrame("TokyoNightFocusFrame", "focus", W, 30, 4, true, true, "above")
    ns:RestorePosition(focus, "FocusFrame", L.focus[1], UIParent, "BOTTOM", L.focus[2], L.focus[3])
    ns:MakeMovable(focus, "FocusFrame", "Focus Frame")
end
