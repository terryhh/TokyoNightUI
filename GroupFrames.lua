local _, ns = ...

function ns:InitGroupFrames()
    if not TokyoNightUIDB.showGroupFrames then return end
    local t = ns:GetTheme()

    if CompactRaidFrameManager then
        CompactRaidFrameManager:UnregisterAllEvents()
        CompactRaidFrameManager:Hide()
    end

    local partyHolder = CreateFrame("Frame", "TokyoNightPartyHolder", UIParent)
    partyHolder:SetSize(148, 190)
    ns:RestorePosition(partyHolder, "PartyFrames", "LEFT", UIParent, "LEFT", 20, 60)
    ns:MakeMovable(partyHolder, "PartyFrames", "Party Frames (5-Man)")

    local partyRows = {}
    for i = 1, 4 do
        local unit = "party" .. i
        local row = CreateFrame("Button", "TokyoNightPartyUnit" .. i, partyHolder, "SecureUnitButtonTemplate,BackdropTemplate")
        row:SetSize(148, 38)
        row:SetPoint("TOPLEFT", partyHolder, "TOPLEFT", 0, -((i - 1) * 44))
        row:SetAttribute("unit", unit)
        row:SetAttribute("*type1", "target")
        row:SetAttribute("*type2", "togglemenu")
        RegisterUnitWatch(row)
        ns:ApplyBackdrop(row)

        local hp = CreateFrame("StatusBar", nil, row)
        hp:SetPoint("TOPLEFT", 1, -1)
        hp:SetPoint("BOTTOMRIGHT", -1, 6)
        hp:SetStatusBarTexture(ns.media.bar)
        row.hp = hp

        local pwr = CreateFrame("StatusBar", nil, row)
        pwr:SetPoint("BOTTOMLEFT", 1, 1)
        pwr:SetPoint("BOTTOMRIGHT", -1, 1)
        pwr:SetHeight(4)
        pwr:SetStatusBarTexture(ns.media.bar)
        row.pwr = pwr

        local nameTxt = hp:CreateFontString(nil, "OVERLAY")
        nameTxt:SetFont(ns.media.font, 11, "OUTLINE")
        nameTxt:SetPoint("LEFT", 6, 0)
        nameTxt:SetWidth(92)
        nameTxt:SetJustifyH("LEFT")
        nameTxt:SetWordWrap(false)
        nameTxt:SetTextColor(t.text[1], t.text[2], t.text[3])
        row.nameTxt = nameTxt

        local roleTxt = hp:CreateFontString(nil, "OVERLAY")
        roleTxt:SetFont(ns.media.font, 9, "OUTLINE")
        roleTxt:SetPoint("RIGHT", -5, 0)
        row.roleTxt = roleTxt

        partyRows[i] = row
    end

    local raidHolder = CreateFrame("Frame", "TokyoNightRaidHolder", UIParent)
    raidHolder:SetSize(370, 232)
    ns:RestorePosition(raidHolder, "RaidFrames", "LEFT", UIParent, "LEFT", 20, 40)
    ns:MakeMovable(raidHolder, "RaidFrames", "Raid Grid (10/25/40)")

    local raidCells = {}
    for i = 1, 40 do
        local unit = "raid" .. i
        local cell = CreateFrame("Button", "TokyoNightRaidUnit" .. i, raidHolder, "SecureUnitButtonTemplate,BackdropTemplate")
        cell:SetSize(70, 26)
        local col = (i - 1) % 5
        local rowIdx = math.floor((i - 1) / 5)
        cell:SetPoint("TOPLEFT", raidHolder, "TOPLEFT", col * 74, -(rowIdx * 29))
        cell:SetAttribute("unit", unit)
        cell:SetAttribute("*type1", "target")
        cell:SetAttribute("*type2", "togglemenu")
        RegisterUnitWatch(cell)
        ns:ApplyBackdrop(cell)

        local hp = CreateFrame("StatusBar", nil, cell)
        hp:SetPoint("TOPLEFT", 1, -1)
        hp:SetPoint("BOTTOMRIGHT", -1, 1)
        hp:SetStatusBarTexture(ns.media.bar)
        cell.hp = hp

        local nameTxt = hp:CreateFontString(nil, "OVERLAY")
        nameTxt:SetFont(ns.media.font, 10, "OUTLINE")
        nameTxt:SetPoint("CENTER", 0, 0)
        nameTxt:SetWidth(64)
        nameTxt:SetWordWrap(false)
        nameTxt:SetTextColor(t.text[1], t.text[2], t.text[3])
        cell.nameTxt = nameTxt

        raidCells[i] = cell
    end

    local function RefreshAllGroupFrames()
        local inRaid = IsInRaid()
        if not InCombatLockdown() then
            if inRaid then
                partyHolder:Hide()
                raidHolder:Show()
            else
                raidHolder:Hide()
                partyHolder:Show()
            end
        end

        if inRaid then
            for i = 1, 40 do
                local unit = "raid" .. i
                local cell = raidCells[i]
                if UnitExists(unit) then
                    local r, g, b = ns:GetUnitColor(unit)
                    cell.hp:SetStatusBarColor(r, g, b)
                    local cur, max = UnitHealth(unit), UnitHealthMax(unit)
                    if max then cell.hp:SetMinMaxValues(0, max) end
                    if cur then cell.hp:SetValue(cur) end
                    cell.nameTxt:SetText(UnitName(unit) or "")
                    local inRange = UnitInRange(unit)
                    cell:SetAlpha((inRange == false) and 0.45 or 1.0)
                end
            end
        else
            for i = 1, 4 do
                local unit = "party" .. i
                local row = partyRows[i]
                if UnitExists(unit) then
                    local r, g, b = ns:GetUnitColor(unit)
                    row.hp:SetStatusBarColor(r, g, b)
                    local cur, max = UnitHealth(unit), UnitHealthMax(unit)
                    if max then row.hp:SetMinMaxValues(0, max) end
                    if cur then row.hp:SetValue(cur) end
                    row.nameTxt:SetText(UnitName(unit) or "")

                    local role = UnitGroupRolesAssigned and UnitGroupRolesAssigned(unit)
                    if role == "TANK" then row.roleTxt:SetText("|cff7dcfffTNK|r")
                    elseif role == "HEALER" then row.roleTxt:SetText("|cff9ece6aHEL|r")
                    else row.roleTxt:SetText("") end

                    local _, pToken = UnitPowerType(unit)
                    local pc = PowerBarColor[pToken] or { r = t.accent[1], g = t.accent[2], b = t.accent[3] }
                    row.pwr:SetStatusBarColor(pc.r, pc.g, pc.b)
                    local pcCur, pcMax = UnitPower(unit), UnitPowerMax(unit)
                    if pcMax then row.pwr:SetMinMaxValues(0, pcMax) end
                    if pcCur then row.pwr:SetValue(pcCur) end
                end
            end
        end
    end

    local grpEv = CreateFrame("Frame")
    grpEv:RegisterEvent("GROUP_ROSTER_UPDATE")
    grpEv:RegisterEvent("PLAYER_ENTERING_WORLD")
    grpEv:RegisterEvent("UNIT_HEALTH")
    grpEv:RegisterEvent("UNIT_MAXHEALTH")
    grpEv:RegisterEvent("UNIT_POWER_UPDATE")
    grpEv:SetScript("OnEvent", RefreshAllGroupFrames)
end
