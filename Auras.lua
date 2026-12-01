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
    count:SetFont(ns.media.mono, 10, "OUTLINE")
    count:SetPoint("BOTTOMRIGHT", -1, 1)
    count:SetTextColor(t.text[1], t.text[2], t.text[3])
    f.count = count

    local timeTxt = f:CreateFontString(nil, "OVERLAY")
    timeTxt:SetFont(ns.media.mono, 9, "OUTLINE")
    timeTxt:SetPoint("TOP", f, "BOTTOM", 0, -2) -- under the icon, not over its art
    timeTxt:SetTextColor(t.cyan[1], t.cyan[2], t.cyan[3])
    f.timeTxt = timeTxt

    f:SetScript("OnEnter", function(self)
        if not self.unit or not self.index then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.filter == "HELPFUL" and GameTooltip.SetUnitBuff then
            GameTooltip:SetUnitBuff(self.unit, self.index)
        elseif GameTooltip.SetUnitDebuff then
            GameTooltip:SetUnitDebuff(self.unit, self.index)
        else
            GameTooltip:SetUnitAura(self.unit, self.index, self.filter)
        end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    f:Hide()
    return f
end

-- One aura as plain fields, via C_UnitAuras on modern clients or UnitAura on classic.
-- In restricted combat the modern client refuses addons access to auras outright (it
-- raises an error rather than returning secret values); that comes back as "blocked".
local BLOCKED = {}
local function GetAura(unit, i, filter)
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
        local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, filter)
        if not ok then return BLOCKED end
        if not a then return nil end
        return a.name, a.icon, a.applications, a.dispelName, a.duration, a.expirationTime, a.sourceUnit
    end
    local name, icon, count, dispelType, duration, expirationTime, source = UnitAura(unit, i, filter)
    return name, icon, count, dispelType, duration, expirationTime, source
end

-- Returns v if it's a plain (non-secret) value, else nil.
local function Plain(v)
    if ns:IsSecret(v) then return nil end
    return v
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

    ns:DisableBlizzard(BuffFrame)
    ns:DisableBlizzard(DebuffFrame) -- modern client splits debuffs out
    ns:DisableBlizzard(TemporaryEnchantFrame)

    local pHolder = CreateFrame("Frame", "TokyoNightPlayerAuras", UIParent)
    pHolder:SetSize(ns.UNIT_W, 82)
    local pAnchor = (ns.unitFrames and ns.unitFrames.player) or UIParent
    -- Above the pet row (player stack) / target-of-target row (target stack).
    local stackOffset = 18 + 2 * ns.GAP
    ns:RestorePosition(pHolder, "PlayerAuras", "BOTTOMLEFT", pAnchor, "TOPLEFT", 0, stackOffset)
    ns:MakeMovable(pHolder, "PlayerAuras", "Player Buffs")

    local pIcons = {}
    for i = 1, 16 do
        local ic = CreateAuraIcon(pHolder, 26)
        local col = (i - 1) % 8
        local row = math.floor((i - 1) / 8)
        ic:SetPoint("BOTTOMLEFT", pHolder, "BOTTOMLEFT", col * 28, 14 + row * 42)
        pIcons[i] = ic
    end

    local tHolder = CreateFrame("Frame", "TokyoNightTargetAuras", UIParent)
    tHolder:SetSize(ns.UNIT_W, 82)
    local tAnchor = (ns.unitFrames and ns.unitFrames.target) or UIParent
    ns:RestorePosition(tHolder, "TargetAuras", "BOTTOMLEFT", tAnchor, "TOPLEFT", 0, stackOffset)
    ns:MakeMovable(tHolder, "TargetAuras", "Target Debuffs")

    local tIcons = {}
    for i = 1, 16 do
        local ic = CreateAuraIcon(tHolder, 26)
        local col = (i - 1) % 8
        local row = math.floor((i - 1) / 8)
        ic:SetPoint("BOTTOMLEFT", tHolder, "BOTTOMLEFT", col * 28, 14 + row * 42)
        tIcons[i] = ic
    end

    -- filters: list of "HARMFUL"/"HELPFUL"; debuffs are listed before buffs.
    local function RefreshUnitAuras(unit, filters, iconPool)
        if not UnitExists(unit) then
            for _, ic in ipairs(iconPool) do ic:Hide() end
            return
        end

        local list = {}
        for order, filter in ipairs(filters) do
            for i = 1, 40 do
                local name, iconTex, count, dispelType, duration, expirationTime, source = GetAura(unit, i, filter)
                if name == BLOCKED then
                    -- Auras are off-limits right now. Keep showing what we last knew (timers
                    -- keep counting) unless the unit changed, in which case clear the row.
                    -- Everything refreshes when combat ends.
                    if iconPool.lastGUID ~= UnitGUID(unit) then
                        for _, ic in ipairs(iconPool) do ic:Hide() end
                    end
                    iconPool.blocked = true
                    return
                end
                if name == nil then break end
                -- Secret values (restricted combat) can't be compared; treat them as unknown.
                count, dispelType, duration, expirationTime, source =
                    Plain(count), Plain(dispelType), Plain(duration), Plain(expirationTime), Plain(source)
                local isMine = (source == "player" or source == "pet")
                table.insert(list, {
                    index = i,
                    icon = iconTex,
                    count = count,
                    dispelType = dispelType,
                    duration = duration,
                    exp = expirationTime,
                    isMine = isMine,
                    filter = filter,
                    isDebuff = (filter == "HARMFUL"),
                    order = order,
                })
            end
        end

        -- Group by filter order; within debuffs, yours first.
        iconPool.blocked = nil
        iconPool.lastGUID = UnitGUID(unit)
        table.sort(list, function(a, b)
            if a.order ~= b.order then return a.order < b.order end
            if a.isDebuff and a.isMine ~= b.isMine then return a.isMine end
            return a.index < b.index
        end)

        local now = GetTime()
        for idx, ic in ipairs(iconPool) do
            local data = list[idx]
            if data then
                ic.unit = unit
                ic.index = data.index
                ic.filter = data.filter
                ic.exp = data.exp
                ic.icon:SetTexture(data.icon)
                ic.count:SetText((data.count and data.count > 1) and tostring(data.count) or "")

                if data.isDebuff then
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

    local PLAYER_FILTERS = { "HELPFUL" }
    local TARGET_FILTERS = { "HARMFUL", "HELPFUL" }

    local elapsedTotal = 0
    local auraDriver = CreateFrame("Frame")
    auraDriver:RegisterEvent("UNIT_AURA")
    auraDriver:RegisterEvent("PLAYER_TARGET_CHANGED")
    auraDriver:RegisterEvent("PLAYER_ENTERING_WORLD")
    auraDriver:RegisterEvent("PLAYER_REGEN_ENABLED") -- catch up on anything blocked in combat
    auraDriver:SetScript("OnEvent", function(_, event, arg1)
        if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
            RefreshUnitAuras("player", PLAYER_FILTERS, pIcons)
            RefreshUnitAuras("target", TARGET_FILTERS, tIcons)
        elseif event == "PLAYER_TARGET_CHANGED" or arg1 == "target" then
            RefreshUnitAuras("target", TARGET_FILTERS, tIcons)
        end
        -- Not elseif: when you target yourself, both rows need updating.
        if arg1 == "player" then
            RefreshUnitAuras("player", PLAYER_FILTERS, pIcons)
            if UnitIsUnit("target", "player") then
                RefreshUnitAuras("target", TARGET_FILTERS, tIcons)
            end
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
