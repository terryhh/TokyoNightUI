local _, ns = ...

function ns:InitCooldowns()
    if not TokyoNightUIDB.showCooldownHUD then return end
    local t = ns:GetTheme()

    local bar = CreateFrame("Frame", "TokyoNightCooldownHUD", UIParent, "BackdropTemplate")
    bar:SetSize(256, 36)
    ns:RestorePosition(bar, "CooldownHUD", ns.layout.cooldowns[1], UIParent, "BOTTOM", ns.layout.cooldowns[2], ns.layout.cooldowns[3])
    ns:MakeMovable(bar, "CooldownHUD", "Cooldown Tracker")

    local slots = {}
    for i = 1, 6 do
        local f = CreateFrame("Frame", nil, bar, "BackdropTemplate")
        f:SetSize(36, 36)
        f:SetPoint("LEFT", bar, "LEFT", (i - 1) * 44, 0)
        ns:ApplyBackdrop(f, t.bg, t.border)

        local tex = f:CreateTexture(nil, "ARTWORK")
        tex:SetPoint("TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", -1, 1)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        f.tex = tex

        local cdText = f:CreateFontString(nil, "OVERLAY")
        cdText:SetFont(ns.media.mono, 13, "OUTLINE")
        cdText:SetPoint("CENTER")
        f.cdText = cdText

        f:Hide()
        slots[i] = f
    end

    local function GetCooldown(slot)
        if C_ActionBar and C_ActionBar.GetActionCooldown then
            local info = C_ActionBar.GetActionCooldown(slot)
            if info then return info.startTime, info.duration, info.isEnabled end
            return nil
        end
        local start, duration, enabled = GetActionCooldown(slot)
        return start, duration, enabled == 1 or enabled == true
    end

    local function Scan()
        local shown = 0
        for actionSlot = 1, 24 do
            if shown >= 6 then break end
            local actionType, id = GetActionInfo(actionSlot)
            if actionType == "spell" and id then
                local start, duration, enabled = GetCooldown(actionSlot)
                -- Cooldowns can be secret in combat on modern clients; skip those.
                if ns:IsSecret(start) or ns:IsSecret(duration) then start = nil end
                if enabled and start and duration and duration > 1.5 then
                    local rem = (start + duration) - GetTime()
                    if rem > 0.1 then
                        shown = shown + 1
                        local slotFrame = slots[shown]
                        slotFrame.tex:SetTexture(GetActionTexture(actionSlot))
                        if rem >= 60 then
                            slotFrame.cdText:SetText(string.format("%dm", math.ceil(rem / 60)))
                            slotFrame.cdText:SetTextColor(t.text[1], t.text[2], t.text[3])
                        elseif rem <= 3.0 then
                            slotFrame.cdText:SetText(string.format("%.1f", rem))
                            slotFrame.cdText:SetTextColor(t.green[1], t.green[2], t.green[3])
                        else
                            slotFrame.cdText:SetText(tostring(math.ceil(rem)))
                            slotFrame.cdText:SetTextColor(t.amber[1], t.amber[2], t.amber[3])
                        end
                        slotFrame:Show()
                    end
                end
            end
        end
        for i = shown + 1, 6 do
            slots[i]:Hide()
        end
    end

    local elapsedTotal = 0
    bar:SetScript("OnUpdate", function(_, elapsed)
        elapsedTotal = elapsedTotal + elapsed
        if elapsedTotal < 0.1 then return end
        elapsedTotal = 0
        if not pcall(Scan) then
            for i = 1, 6 do slots[i]:Hide() end
        end
    end)
end
