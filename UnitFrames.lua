local _, ns = ...

local function CreateUnitFrame(name, unit, width, height, powerHeight, showPower, showCast)
    local t = ns:GetTheme()
    local frame = CreateFrame("Button", name, UIParent, "SecureUnitButtonTemplate,BackdropTemplate")
    frame:SetSize(width, height)
    frame:SetAttribute("unit", unit)
    frame:SetAttribute("*type1", "target")
    frame:SetAttribute("*type2", "togglemenu")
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

    local nameText = hp:CreateFontString(nil, "OVERLAY")
    nameText:SetFont(ns.media.font, 11, "OUTLINE")
    nameText:SetPoint("LEFT", hp, "LEFT", 7, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWidth(width * 0.60)
    nameText:SetWordWrap(false)
    nameText:SetTextColor(t.text[1], t.text[2], t.text[3])
    frame.nameText = nameText

    local hpText = hp:CreateFontString(nil, "OVERLAY")
    hpText:SetFont(ns.media.font, 11, "OUTLINE")
    hpText:SetPoint("RIGHT", hp, "RIGHT", -7, 0)
    hpText:SetJustifyH("RIGHT")
    hpText:SetTextColor(t.text[1], t.text[2], t.text[3])
    frame.hpText = hpText

    local classTag = hp:CreateFontString(nil, "OVERLAY")
    classTag:SetFont(ns.media.font, 10, "OUTLINE")
    classTag:SetPoint("TOPLEFT", hp, "TOPLEFT", 4, -2)
    classTag:SetTextColor(t.amber[1], t.amber[2], t.amber[3])
    frame.classTag = classTag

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
        cb:SetSize(width, 18)
        cb:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, -4)
        ns:ApplyBackdrop(cb)
        cb:Hide()

        local cbBar = CreateFrame("StatusBar", nil, cb)
        cbBar:SetPoint("TOPLEFT", 1, -1)
        cbBar:SetPoint("BOTTOMRIGHT", -1, 1)
        cbBar:SetStatusBarTexture(ns.media.bar)
        cbBar:SetStatusBarColor(t.amber[1], t.amber[2], t.amber[3])

        local cbSpell = cbBar:CreateFontString(nil, "OVERLAY")
        cbSpell:SetFont(ns.media.font, 10, "OUTLINE")
        cbSpell:SetPoint("LEFT", 5, 0)
        cbSpell:SetTextColor(t.text[1], t.text[2], t.text[3])

        local cbTime = cbBar:CreateFontString(nil, "OVERLAY")
        cbTime:SetFont(ns.media.font, 10, "OUTLINE")
        cbTime:SetPoint("RIGHT", -5, 0)
        cbTime:SetTextColor(t.text[1], t.text[2], t.text[3])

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
        end
        cbEv:SetScript("OnEvent", function()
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
        end)
    end

    local function UpdateUnit()
        if not UnitExists(unit) then return end
        local r, g, b = ns:GetUnitColor(unit)
        hp:SetStatusBarColor(r, g, b)

        local cur = UnitHealth(unit)
        local max = UnitHealthMax(unit)
        if max then hp:SetMinMaxValues(0, max) end
        if cur then hp:SetValue(cur) end

        nameText:SetText(UnitName(unit) or "")
        if UnitIsDeadOrGhost(unit) then
            hpText:SetText("DEAD")
        else
            hpText:SetText(ns:FormatShortValue(cur))
        end

        local cType = UnitClassification(unit)
        if cType == "worldboss" then classTag:SetText("BOSS")
        elseif cType == "rareelite" or cType == "elite" then classTag:SetText("+")
        elseif cType == "rare" then classTag:SetText("R")
        else classTag:SetText("") end

        if frame.power then
            local pType, pToken = UnitPowerType(unit)
            local pColor = PowerBarColor[pToken] or PowerBarColor[pType] or { r = t.accent[1], g = t.accent[2], b = t.accent[3] }
            if pToken == "MANA" then
                frame.power:SetStatusBarColor(t.accent[1], t.accent[2], t.accent[3])
            elseif pToken == "RAGE" then
                frame.power:SetStatusBarColor(t.red[1], t.red[2], t.red[3])
            elseif pToken == "ENERGY" or pToken == "FOCUS" then
                frame.power:SetStatusBarColor(t.amber[1], t.amber[2], t.amber[3])
            else
                frame.power:SetStatusBarColor(pColor.r, pColor.g, pColor.b)
            end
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
    end

    frame:SetScript("OnEvent", function(_, event, arg1)
        if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_TARGET_CHANGED" or event == "UNIT_PET"
            or arg1 == unit or (unit == "targettarget" and arg1 == "target") then
            UpdateUnit()
        end
    end)

    -- Unit events never fire for "targettarget", so poll it.
    if unit == "targettarget" then
        local acc = 0
        frame:HookScript("OnUpdate", function(_, elapsed)
            acc = acc + elapsed
            if acc < 0.2 then return end
            acc = 0
            UpdateUnit()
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

local function HideBlizzardFrame(f)
    if not f then return end
    f:UnregisterAllEvents()
    f:Hide()
    f:SetScript("OnShow", f.Hide)
end

function ns:InitUnitFrames()
    if not InCombatLockdown() then
        HideBlizzardFrame(PlayerFrame)
        HideBlizzardFrame(TargetFrame)
    end

    local player = CreateUnitFrame("TokyoNightPlayerFrame", "player", 224, 44, 8, true, false)
    ns:RestorePosition(player, "PlayerFrame", "CENTER", UIParent, "CENTER", -256, -144)
    ns:MakeMovable(player, "PlayerFrame", "Player Frame")

    local target = CreateUnitFrame("TokyoNightTargetFrame", "target", 224, 44, 8, true, true)
    ns:RestorePosition(target, "TargetFrame", "CENTER", UIParent, "CENTER", 256, -144)
    ns:MakeMovable(target, "TargetFrame", "Target Frame")

    local tot = CreateUnitFrame("TokyoNightToTFrame", "targettarget", 112, 22, 0, false, false)
    ns:RestorePosition(tot, "TargetOfTarget", "BOTTOMRIGHT", target, "TOPRIGHT", 0, 6)
    ns:MakeMovable(tot, "TargetOfTarget", "Target of Target")

    local pet = CreateUnitFrame("TokyoNightPetFrame", "pet", 128, 24, 4, true, false)
    ns:RestorePosition(pet, "PetFrame", "TOPLEFT", player, "BOTTOMLEFT", 0, -6)
    ns:MakeMovable(pet, "PetFrame", "Pet Frame")
end
