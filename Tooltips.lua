local _, ns = ...

function ns:InitTooltips()
    if not TokyoNightUIDB.styleTooltips then return end
    local t = ns:GetTheme()

    local tips = {
        GameTooltip,
        ItemRefTooltip,
        ShoppingTooltip1,
        ShoppingTooltip2,
        WorldMapTooltip,
    }

    for _, tip in ipairs(tips) do
        if tip then
            ns:ApplyBackdrop(tip, t.bgAlt, t.border)
            -- Reset on clear (not on show) so the item-quality border set during
            -- OnTooltipSetItem isn't overwritten when the tooltip appears.
            tip:HookScript("OnTooltipCleared", function(self)
                if self.NineSlice then self.NineSlice:SetAlpha(0) end
                self:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 1.0)
            end)
        end
    end

    GameTooltip:HookScript("OnTooltipSetUnit", function(self)
        local _, unit = self:GetUnit()
        if not unit or not UnitExists(unit) then return end

        local r, g, b = ns:GetUnitColor(unit)
        local nameLine = _G["GameTooltipTextLeft1"]
        if nameLine then
            nameLine:SetTextColor(r, g, b)
        end

        local guildName = GetGuildInfo(unit)
        if guildName then
            local line2 = _G["GameTooltipTextLeft2"]
            if line2 and line2:GetText() and line2:GetText():find(guildName, 1, true) then
                line2:SetTextColor(t.secondary[1], t.secondary[2], t.secondary[3])
            end
        end

        local targetUnit = unit .. "target"
        if UnitExists(targetUnit) then
            local tr, tg, tb = ns:GetUnitColor(targetUnit)
            local tName = UnitIsUnit(targetUnit, "player") and "|cfff7768eYOU|r" or (UnitName(targetUnit) or "")
            self:AddDoubleLine("|cff565f89Targeting:|r", tName, 0.34, 0.37, 0.54, tr, tg, tb)
        end
    end)

    GameTooltip:HookScript("OnTooltipSetItem", function(self)
        local _, link = self:GetItem()
        if not link then return end
        local _, _, quality, itemLevel = GetItemInfo(link)
        if quality then
            local qr, qg, qb = ns:GetQualityColor(quality)
            self:SetBackdropBorderColor(qr, qg, qb, 1.0)
        end
        if itemLevel and itemLevel > 1 then
            self:AddDoubleLine("|cff565f89Item Level|r", tostring(itemLevel), 0.34, 0.37, 0.54, t.cyan[1], t.cyan[2], t.cyan[3])
        end
        if TokyoNightUIDB.autoCompareGear and GameTooltip_ShowCompareItem and not IsModifiedClick("COMPAREITEMS") then
            pcall(GameTooltip_ShowCompareItem, self)
        end
    end)
end
