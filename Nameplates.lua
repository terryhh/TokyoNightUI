local _, ns = ...

local function StyleNameplate(plate)
    if not plate or plate.tokyoPlateStyled then return end
    local unitFrame = plate.UnitFrame
    if not unitFrame then return end
    plate.tokyoPlateStyled = true
    local t = ns:GetTheme()

    if unitFrame.healthBar then
        unitFrame.healthBar:SetStatusBarTexture(ns.media.bar)
        if not unitFrame.healthBar.tokyoBorder then
            local bg = CreateFrame("Frame", nil, unitFrame.healthBar, "BackdropTemplate")
            bg:SetPoint("TOPLEFT", -1, 1)
            bg:SetPoint("BOTTOMRIGHT", 1, -1)
            bg:SetFrameLevel(math.max(0, unitFrame.healthBar:GetFrameLevel() - 1))
            ns:ApplyBackdrop(bg, { t.bg[1], t.bg[2], t.bg[3], 0.88 }, t.border)
            unitFrame.healthBar.tokyoBorder = bg
        end
    end

    if unitFrame.name then
        unitFrame.name:SetFont(ns.media.font, 11, "OUTLINE")
        unitFrame.name:SetTextColor(t.text[1], t.text[2], t.text[3])
    end

    if unitFrame.castBar then
        unitFrame.castBar:SetStatusBarTexture(ns.media.bar)
    end
end

function ns:InitNameplates()
    if not TokyoNightUIDB.showNameplates then return end
    local npWatcher = CreateFrame("Frame")
    npWatcher:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    npWatcher:SetScript("OnEvent", function(_, _, unit)
        if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
            local plate = C_NamePlate.GetNamePlateForUnit(unit)
            StyleNameplate(plate)
        end
    end)
end
