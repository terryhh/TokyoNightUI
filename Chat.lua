local _, ns = ...

local tokyoChatColors = {
    SAY                     = { 0.75, 0.79, 0.96 },
    YELL                    = { 0.97, 0.46, 0.56 },
    EMOTE                   = { 0.88, 0.69, 0.41 },
    TEXT_EMOTE              = { 0.88, 0.69, 0.41 },
    PARTY                   = { 0.48, 0.64, 0.97 },
    PARTY_LEADER            = { 0.49, 0.81, 1.00 },
    RAID                    = { 1.00, 0.62, 0.39 },
    RAID_LEADER             = { 0.97, 0.46, 0.56 },
    RAID_WARNING            = { 0.97, 0.46, 0.56 },
    INSTANCE_CHAT           = { 0.45, 0.85, 0.79 },
    INSTANCE_CHAT_LEADER    = { 0.49, 0.81, 1.00 },
    GUILD                   = { 0.62, 0.81, 0.42 },
    OFFICER                 = { 0.25, 0.75, 0.63 },
    WHISPER                 = { 0.73, 0.60, 0.97 },
    WHISPER_INFORM          = { 0.62, 0.51, 0.88 },
    BN_WHISPER              = { 0.49, 0.81, 1.00 },
    BN_WHISPER_INFORM       = { 0.48, 0.64, 0.97 },
    CHANNEL                 = { 0.66, 0.69, 0.84 },
    SYSTEM                  = { 0.88, 0.69, 0.41 },
    LOOT                    = { 0.62, 0.81, 0.42 },
    MONEY                   = { 0.88, 0.69, 0.41 },
    CURRENCY                = { 0.45, 0.85, 0.79 },
    SKILL                   = { 0.48, 0.64, 0.97 },
    COMBAT_XP_GAIN          = { 0.73, 0.60, 0.97 },
    COMBAT_HONOR_GAIN       = { 0.88, 0.69, 0.41 },
    COMBAT_FACTION_CHANGE   = { 0.45, 0.85, 0.79 },
}

local function ApplyTokyoChatColors()
    if not ChangeChatColor then return end
    for chatType, rgb in pairs(tokyoChatColors) do
        if ChatTypeInfo and ChatTypeInfo[chatType] then
            ChangeChatColor(chatType, rgb[1], rgb[2], rgb[3])
        end
    end
    if SetChatColorNameByClass then
        for chatType in pairs(tokyoChatColors) do
            pcall(SetChatColorNameByClass, chatType, true)
        end
        for i = 1, 10 do
            pcall(SetChatColorNameByClass, "CHANNEL" .. i, true)
        end
    end
end

local function FilterTokyoChatMessage(self, event, msg, author, ...)
    if type(msg) ~= "string" then
        return false, msg, author, ...
    end

    msg = msg:gsub("^%[Guild%]", "|cff9ece6a[G]|r")
    msg = msg:gsub("^%[Officer%]", "|cff41a6b5[O]|r")
    msg = msg:gsub("^%[Party%]", "|cff7aa2f7[P]|r")
    msg = msg:gsub("^%[Party Leader%]", "|cff7dcfff[PL]|r")
    msg = msg:gsub("^%[Raid%]", "|cffff9e64[R]|r")
    msg = msg:gsub("^%[Raid Leader%]", "|cfff7768e[RL]|r")
    msg = msg:gsub("^%[Raid Warning%]", "|cfff7768e[RW]|r")
    msg = msg:gsub("^%[Instance%]", "|cff73daca[I]|r")
    msg = msg:gsub("^%[Instance Leader%]", "|cff7dcfff[IL]|r")
    msg = msg:gsub("^%[(%d+)%. General[^%]]*%]", "|cff565f89[%1. Gen]|r")
    msg = msg:gsub("^%[(%d+)%. Trade[^%]]*%]", "|cff7aa2f7[%1. Trade]|r")
    msg = msg:gsub("^%[(%d+)%. LocalDefense[^%]]*%]", "|cffe0af68[%1. Def]|r")
    msg = msg:gsub("^%[(%d+)%. LookingForGroup%]", "|cffbb9af7[%1. LFG]|r")

    if TokyoNightUIDB and TokyoNightUIDB.chatTimestamps then
        local stamp = date("%H:%M")
        msg = "|cff565f89" .. stamp .. "|r " .. msg
    end

    return false, msg, author, ...
end

local function StyleChatFrame(chatFrame)
    if not chatFrame or chatFrame.tokyoChatStyled then return end
    chatFrame.tokyoChatStyled = true

    local name = chatFrame:GetName()
    local t = ns:GetTheme()
    local size = (TokyoNightUIDB and TokyoNightUIDB.chatFontSize) or 13
    chatFrame:SetFont(ns.media.font, size, "")
    chatFrame:SetShadowOffset(1, -1)
    chatFrame:SetShadowColor(0.05, 0.06, 0.09, 0.95)
    chatFrame:SetFading(true)
    chatFrame:SetTimeVisible(45)

    local texturesToHide = {
        "Background", "TopLeftTexture", "TopRightTexture", "BottomLeftTexture",
        "BottomRightTexture", "TopTexture", "BottomTexture", "LeftTexture", "RightTexture",
        "ButtonFrameBackground", "ButtonFrameTopLeftTexture", "ButtonFrameTopRightTexture",
        "ButtonFrameBottomLeftTexture", "ButtonFrameBottomRightTexture",
        "ButtonFrameLeftTexture", "ButtonFrameRightTexture", "ButtonFrameTopTexture", "ButtonFrameBottomTexture"
    }
    for _, suffix in ipairs(texturesToHide) do
        local tex = _G[name .. suffix]
        if tex then
            tex:SetTexture(nil)
            tex:Hide()
        end
    end

    local btnFrame = _G[name .. "ButtonFrame"]
    if btnFrame then
        btnFrame:Hide()
        btnFrame:SetScript("OnShow", btnFrame.Hide)
    end
    if ChatFrameMenuButton then ChatFrameMenuButton:Hide() end
    if QuickJoinToastButton then QuickJoinToastButton:Hide() end

    local bg = CreateFrame("Frame", nil, chatFrame, "BackdropTemplate")
    bg:SetPoint("TOPLEFT", chatFrame, "TOPLEFT", -6, 6)
    bg:SetPoint("BOTTOMRIGHT", chatFrame, "BOTTOMRIGHT", 6, -6)
    bg:SetFrameLevel(math.max(0, chatFrame:GetFrameLevel() - 1))
    ns:ApplyBackdrop(bg, { t.bg[1], t.bg[2], t.bg[3], 0.78 }, t.border)
    chatFrame.tokyoBackdrop = bg

    local tab = _G[name .. "Tab"]
    if tab then
        for _, region in ipairs({ tab:GetRegions() }) do
            if region:IsObjectType("Texture") then
                region:SetTexture(nil)
            end
        end
        local tabText = tab:GetFontString()
        if tabText then
            tabText:SetFont(ns.media.font, 11, "OUTLINE")
            tabText:SetTextColor(t.accent[1], t.accent[2], t.accent[3])
        end
    end

    local editBox = _G[name .. "EditBox"]
    if editBox then
        for _, suffix in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do
            local tex = _G[name .. "EditBox" .. suffix]
            if tex then
                tex:SetTexture(nil)
                tex:Hide()
            end
        end
        editBox:ClearAllPoints()
        editBox:SetPoint("TOPLEFT", bg, "BOTTOMLEFT", 0, -4)
        editBox:SetPoint("TOPRIGHT", bg, "BOTTOMRIGHT", 0, -4)
        editBox:SetHeight(26)
        editBox:SetFont(ns.media.font, 13, "")
        editBox:SetTextColor(t.text[1], t.text[2], t.text[3])
        editBox:SetAltArrowKeyMode(false)
        ns:ApplyBackdrop(editBox, t.bgAlt, t.accent)
    end

    chatFrame:EnableMouseWheel(true)
    chatFrame:SetScript("OnMouseWheel", function(self, delta)
        if delta > 0 then
            if IsShiftKeyDown() then self:ScrollToTop() else self:ScrollUp() end
        else
            if IsShiftKeyDown() then self:ScrollToBottom() else self:ScrollDown() end
        end
    end)
end

function ns:InitChat()
    if not TokyoNightUIDB.styleChat then return end
    if SetCVar then
        pcall(SetCVar, "showTimestamps", "none")
    end
    ApplyTokyoChatColors()

    for i = 1, NUM_CHAT_WINDOWS or 10 do
        local cf = _G["ChatFrame" .. i]
        if cf then StyleChatFrame(cf) end
    end

    if FCF_OpenTemporaryWindow then
        hooksecurefunc("FCF_OpenTemporaryWindow", function()
            for i = 1, NUM_CHAT_WINDOWS or 10 do
                local cf = _G["ChatFrame" .. i]
                if cf then StyleChatFrame(cf) end
            end
        end)
    end

    local chatEvents = {
        "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_EMOTE", "CHAT_MSG_TEXT_EMOTE",
        "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
        "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_RAID_WARNING",
        "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
        "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER",
        "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
        "CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM",
        "CHAT_MSG_CHANNEL", "CHAT_MSG_SYSTEM",
        "CHAT_MSG_LOOT", "CHAT_MSG_MONEY", "CHAT_MSG_CURRENCY",
    }
    for _, ev in ipairs(chatEvents) do
        ChatFrame_AddMessageEventFilter(ev, FilterTokyoChatMessage)
    end
end
