local _, ns = ...

local styledPlates = setmetatable({}, { __mode = "k" })

local function IsForbidden(f)
    return not f or (f.IsForbidden and f:IsForbidden())
end

local function StyleNameplate(plate)
    if IsForbidden(plate) or styledPlates[plate] then return end
    local unitFrame = plate.UnitFrame
    if IsForbidden(unitFrame) then return end
    styledPlates[plate] = true
    local t = ns:GetTheme()

    local hb = unitFrame.healthBar
    if hb and not IsForbidden(hb) and hb.SetStatusBarTexture then
        hb:SetStatusBarTexture(ns.media.bar)
        if not styledPlates[hb] then
            local bg = CreateFrame("Frame", nil, hb, "BackdropTemplate")
            bg:SetPoint("TOPLEFT", -1, 1)
            bg:SetPoint("BOTTOMRIGHT", 1, -1)
            bg:SetFrameLevel(math.max(0, hb:GetFrameLevel() - 1))
            ns:ApplyBackdrop(bg, { t.bg[1], t.bg[2], t.bg[3], 0.88 }, t.border)
            styledPlates[hb] = bg
        end
    end

    local cb = unitFrame.castBar
    if cb and not IsForbidden(cb) and cb.SetStatusBarTexture then
        cb:SetStatusBarTexture(ns.media.bar)
    end
end

function ns:InitNameplates()
    if not TokyoNightUIDB.showNameplates then return end
    local npWatcher = CreateFrame("Frame")
    npWatcher:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    npWatcher:SetScript("OnEvent", function(_, _, unit)
        if C_NamePlate and C_NamePlate.GetNamePlateForUnit then
            local plate = C_NamePlate.GetNamePlateForUnit(unit)
            if plate then pcall(StyleNameplate, plate) end
        end
    end)
end
