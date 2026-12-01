local _, ns = ...

local dispelColors = {
    Magic   = { 0.48, 0.64, 0.97 }, -- #7aa2f7 Tokyo Blue
    Curse   = { 0.73, 0.60, 0.97 }, -- #bb9af7 Tokyo Purple
    Disease = { 0.88, 0.69, 0.41 }, -- #e0af68 Tokyo Amber
    Poison  = { 0.62, 0.81, 0.42 }, -- #9ece6a Tokyo Green
}

local function CreateAuraIcon(parent, size)
    local t = ns:GetTheme()
    local f = CreateFrame("Button", nil, parent, "BackdropTemplate")
    f:SetSize(size, size)
    ns:ApplyBackdrop(f, t.bg, t.border)

    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 1, -1)
    icon:SetPoint("BOTTOMRIGHT", -1, 1)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    f.icon = icon

    local count = f:CreateFontString(nil, "OVERLAY")
    count:SetFont(ns.media.font, 10, "OUTLINE")
    count:SetPoint("BOTTOMRIGHT", -1, 1)
    count:SetTextColor(t.text[1], t.text[2], t.text[3])
    f.count = count

    local timeTxt = f:CreateFontString(nil, "OVERLAY")
    timeTxt:SetFont(ns.media.font, 10, "OUTLINE")
    timeTxt:SetPoint("TOP", f, "TOP", 0, -1)
    timeTxt:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])
    f.timeTxt = timeTxt

    f:SetScript("OnEnter", function(self)
        if not self.unit or not self.index then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetUnitAura(self.unit, self.index, self.filter)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
    f:RegisterForClicks("RightButtonUp")
    f:SetScript("OnClick", function(self)
        if self.unit == "player" and self.filter == "HELPFUL" and not InCombatLockdown() and CancelUnitBuff then
            CancelUnitBuff("player", self.index)
        end
    end)

    f:Hide()
    return f
end

local function FormatAuraTime(rem)
    if not rem or rem <= 0 then return "" end
    if rem >= 3600 then return string.format("%dh", math.ceil(rem / 3600))
    elseif rem >= 60 then return string.format("%dm", math.ceil(rem / 60))
    elseif rem <= 5 then return string.format("%.1f", rem)
    else return tostring(math.ceil(rem)) end
end

function ns:InitAuras()
    if not TokyoNightUIDB.showAuras then return end
    local t = ns:GetTheme()

    if BuffFrame then
        BuffFrame:UnregisterAllEvents()
        BuffFrame:Hide()
        BuffFrame:SetScript("OnShow", BuffFrame.Hide)
    end
    if TemporaryEnchantFrame then
        TemporaryEnchantFrame:Hide()
    end

    local pHolder = CreateFrame("Frame", "TokyoNightPlayerAuras", UIParent)
    pHolder:SetSize(224, 54)
    local pAnchor = (ns.unitFrames and ns.unitFrames.player) or UIParent
    ns:RestorePosition(pHolder, "PlayerAuras", "BOTTOMLEFT", pAnchor, "TOPLEFT", 0, 6)
    ns:MakeMovable(pHolder, "PlayerAuras", "Player Buffs")

    local pIcons = {}
    for i = 1, 16 do
        local ic = CreateAuraIcon(pHolder, 24)
        local col = (i - 1) % 8
        local row = math.floor((i - 1) / 8)
        ic:SetPoint("BOTTOMLEFT", pHolder, "BOTTOMLEFT", col * 28, row * 28)
        pIcons[i] = ic
    end

    local tHolder = CreateFrame("Frame", "TokyoNightTargetAuras", UIParent)
    tHolder:SetSize(224, 54)
    local tAnchor = (ns.unitFrames and ns.unitFrames.target) or UIParent
    ns:RestorePosition(tHolder, "TargetAuras", "BOTTOMLEFT", tAnchor, "TOPLEFT", 0, 28)
    ns:MakeMovable(tHolder, "TargetAuras", "Target Debuffs")

    local tIcons = {}
    for i = 1, 16 do
        local ic = CreateAuraIcon(tHolder, 24)
        local col = (i - 1) % 8
        local row = math.floor((i - 1) / 8)
        ic:SetPoint("BOTTOMLEFT", tHolder, "BOTTOMLEFT", col * 28, row * 28)
        tIcons[i] = ic
    end

    local function RefreshUnitAuras(unit, filter, iconPool, isDebuff)
        if not UnitExists(unit) then
            for _, ic in ipairs(iconPool) do ic:Hide() end
            return
        end

        local list = {}
        for i = 1, 40 do
            local name, iconTex, count, dispelType, duration, expirationTime, source = UnitAura(unit, i, filter)
            if not name then break end
            local isMine = (source == "player" or source == "pet")
            table.insert(list, {
                index = i,
                icon = iconTex,
                count = count,
                dispelType = dispelType,
                duration = duration,
                exp = expirationTime,
                isMine = isMine,
            })
        end

        if isDebuff then
            table.sort(list, function(a, b)
                if a.isMine ~= b.isMine then return a.isMine end
                return a.index < b.index
            end)
        end

        local now = GetTime()
        for idx, ic in ipairs(iconPool) do
            local data = list[idx]
            if data then
                ic.unit = unit
                ic.index = data.index
                ic.filter = filter
                ic.exp = data.exp
                ic.icon:SetTexture(data.icon)
                ic.count:SetText((data.count and data.count > 1) and tostring(data.count) or "")

                if isDebuff then
                    local dc = data.dispelType and dispelColors[data.dispelType]
                    if data.isMine then
                        ic:SetBackdropBorderColor(t.red[1], t.red[2], t.red[3], 1.0)
                        ic.icon:SetDesaturated(false)
                    elseif dc then
                        ic:SetBackdropBorderColor(dc[1], dc[2], dc[3], 1.0)
                        ic.icon:SetDesaturated(false)
                    else
                        ic:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1.0)
                        ic.icon:SetDesaturated(true)
                    end
                else
                    ic:SetBackdropBorderColor(t.accent[1], t.accent[2], t.accent[3], 1.0)
                end

                if data.exp and data.exp > 0 then
                    ic.timeTxt:SetText(FormatAuraTime(data.exp - now))
                else
                    ic.timeTxt:SetText("")
                end
                ic:Show()
            else
                ic:Hide()
            end
        end
    end

    local elapsedTotal = 0
    local auraDriver = CreateFrame("Frame")
    auraDriver:RegisterEvent("UNIT_AURA")
    auraDriver:RegisterEvent("PLAYER_TARGET_CHANGED")
    auraDriver:RegisterEvent("PLAYER_ENTERING_WORLD")
    auraDriver:SetScript("OnEvent", function(_, event, arg1)
        if event == "PLAYER_ENTERING_WORLD" then
            RefreshUnitAuras("player", "HELPFUL", pIcons, false)
            RefreshUnitAuras("target", "HARMFUL", tIcons, true)
        elseif event == "PLAYER_TARGET_CHANGED" or arg1 == "target" then
            RefreshUnitAuras("target", "HARMFUL", tIcons, true)
        elseif arg1 == "player" then
            RefreshUnitAuras("player", "HELPFUL", pIcons, false)
        end
    end)

    auraDriver:SetScript("OnUpdate", function(_, elapsed)
        elapsedTotal = elapsedTotal + elapsed
        if elapsedTotal < 0.2 then return end
        elapsedTotal = 0
        local now = GetTime()
        for _, ic in ipairs(pIcons) do
            if ic:IsShown() and ic.exp and ic.exp > 0 then
                ic.timeTxt:SetText(FormatAuraTime(ic.exp - now))
            end
        end
        for _, ic in ipairs(tIcons) do
            if ic:IsShown() and ic.exp and ic.exp > 0 then
                ic.timeTxt:SetText(FormatAuraTime(ic.exp - now))
            end
        end
    end)
end
