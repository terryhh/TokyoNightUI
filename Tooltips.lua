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

    -- Tooltip text uses the TokyoNight font (font objects are shared by all tooltips).
    for _, obj in ipairs({ GameTooltipHeaderText, GameTooltipText, GameTooltipTextSmall }) do
        if obj then
            local _, size, flags = obj:GetFont()
            obj:SetFont(ns.media.font, size or 12, flags or "")
        end
    end

    local function StyleTip(tip)
        local alpha = math.min(1.0, ns:GetPanelOpacity() + 0.03)
        if tip.NineSlice then
            -- Modern tooltips draw with NineSlice; recolour it rather than replacing it.
            tip.NineSlice:SetCenterColor(t.bgAlt[1], t.bgAlt[2], t.bgAlt[3], alpha)
            tip.NineSlice:SetBorderColor(t.border[1], t.border[2], t.border[3], 1)
        else
            ns:ApplyBackdrop(tip, t.bgAlt, t.border)
        end
    end

    ns.RefreshTooltipOpacity = function()
        for _, tip in ipairs(tips) do
            if tip and tip:IsShown() then pcall(StyleTip, tip) end
        end
    end

    local function SetTipBorder(tip, r, g, b)
        if tip.NineSlice then
            tip.NineSlice:SetBorderColor(r, g, b, 1)
        else
            ns:SetBorderColor(tip, r, g, b, 1)
        end
    end

    for _, tip in ipairs(tips) do
        if tip then StyleTip(tip) end
    end
    -- Blizzard re-applies its tooltip style on every show; restyle right after it.
    -- (hooksecurefunc keeps Blizzard's code untainted; HookScript on tooltips would not.)
    if SharedTooltip_SetBackdropStyle then
        hooksecurefunc("SharedTooltip_SetBackdropStyle", function(tip)
            if tip and not tip.tokyoQualityBorder then pcall(StyleTip, tip) end
        end)
    end

    local function OnUnit(self)
        if self ~= GameTooltip then return end
        local _, unit = self:GetUnit()
        if not unit or ns:IsSecret(unit) or not UnitExists(unit) then return end

        local r, g, b = ns:GetUnitColor(unit)
        local nameLine = _G["GameTooltipTextLeft1"]
        if nameLine then nameLine:SetTextColor(r, g, b) end

        local guildName = GetGuildInfo(unit)
        if guildName and not ns:IsSecret(guildName) then
            local line2 = _G["GameTooltipTextLeft2"]
            local text = line2 and line2:GetText()
            if text and not ns:IsSecret(text) and text:find(guildName, 1, true) then
                line2:SetTextColor(t.secondary[1], t.secondary[2], t.secondary[3])
            end
        end

        local targetUnit = unit .. "target"
        if UnitExists(targetUnit) then
            local tr, tg, tb = ns:GetUnitColor(targetUnit)
            local tName = UnitIsUnit(targetUnit, "player") and "|cfff7768eYOU|r" or (UnitName(targetUnit) or "")
            self:AddDoubleLine("|cff565f89Targeting:|r", tName, 0.34, 0.37, 0.54, tr, tg, tb)
        end
    end

    local function OnItem(self)
        if self ~= GameTooltip then return end
        local _, link = self:GetItem()
        if not link then return end
        local _, _, quality, itemLevel = ns.GetItemInfo(link)
        if quality then
            local qr, qg, qb = ns:GetQualityColor(quality)
            SetTipBorder(self, qr, qg, qb)
            self.tokyoQualityBorder = true
        end
        if itemLevel and itemLevel > 1 then
            self:AddDoubleLine("|cff565f89Item Level|r", tostring(itemLevel), 0.34, 0.37, 0.54, t.cyan[1], t.cyan[2], t.cyan[3])
        end
        if TokyoNightUIDB.autoCompareGear and GameTooltip_ShowCompareItem and not IsModifiedClick("COMPAREITEMS") then
            pcall(GameTooltip_ShowCompareItem, self)
        end
    end

    local function Safe(fn)
        return function(self) pcall(fn, self) end
    end

    if TooltipDataProcessor and Enum.TooltipDataType then
        -- Every tooltip: reset the quality border (an item tooltip sets it again below).
        TooltipDataProcessor.AddTooltipPostCall(TooltipDataProcessor.AllTypes or "ALL", function(tip)
            if tip then
                tip.tokyoQualityBorder = nil
                pcall(StyleTip, tip)
            end
        end)
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, Safe(OnUnit))
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, Safe(OnItem))
    end
end
