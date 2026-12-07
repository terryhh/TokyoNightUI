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
    CHANNEL                 = { 0.78, 0.83, 0.96 },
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
    -- Apply crisp Moon foreground to numbered channels (General, Trade, LFG, etc.)
    -- so Trade doesn't stay Blizzard's dusty mauve.
    local ch = tokyoChatColors.CHANNEL
    for i = 1, 10 do
        local key = "CHANNEL" .. i
        if ChatTypeInfo and ChatTypeInfo[key] then
            ChangeChatColor(key, ch[1], ch[2], ch[3])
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

-- Channel tags only exist on the fully formatted line, so rewrite them in AddMessage
-- (chat event filters only see the raw message body).
local channelTags = {
    { "|h%[Guild%]|h", "|h|cff9ece6a[G]|r|h" },
    { "|h%[Officer%]|h", "|h|cff41a6b5[O]|r|h" },
    { "|h%[Party Leader%]|h", "|h|cff7dcfff[PL]|r|h" },
    { "|h%[Party%]|h", "|h|cff7aa2f7[P]|r|h" },
    { "|h%[Raid Leader%]|h", "|h|cfff7768e[RL]|r|h" },
    { "|h%[Raid Warning%]|h", "|h|cfff7768e[RW]|r|h" },
    { "|h%[Raid%]|h", "|h|cffff9e64[R]|r|h" },
    { "|h%[Instance Leader%]|h", "|h|cff7dcfff[IL]|r|h" },
    { "|h%[Instance%]|h", "|h|cff73daca[I]|r|h" },
    { "|h%[(%d+)%. General[^%]]*%]|h", "|h|cff565f89[%1. Gen]|r|h" },
    { "|h%[(%d+)%. Trade[^%]]*%]|h", "|h|cff7aa2f7[%1. Trade]|r|h" },
    { "|h%[(%d+)%. LocalDefense[^%]]*%]|h", "|h|cffe0af68[%1. Def]|r|h" },
    { "|h%[(%d+)%. LookingForGroup[^%]]*%]|h", "|h|cffbb9af7[%1. LFG]|r|h" },
    { "|h%[(%d+)%. WorldDefense[^%]]*%]|h", "|h|cfff7768e[%1. WDef]|r|h" },
}

local function FormatChatLine(text)
    -- Messages can be secret values during restricted combat; leave those untouched.
    if type(text) ~= "string" or ns:IsSecret(text) then return text end
    for _, rule in ipairs(channelTags) do
        text = text:gsub(rule[1], rule[2])
    end
    if TokyoNightUIDB and TokyoNightUIDB.chatTimestamps then
        text = "|cff737aa2" .. date("%H:%M") .. "|r " .. text
    end
    return text
end

local function HookAddMessage(chatFrame)
    if chatFrame.tokyoAddMessageHooked or chatFrame == ChatFrame2 then return end -- leave the combat log alone
    chatFrame.tokyoAddMessageHooked = true
    local original = chatFrame.AddMessage
    chatFrame.AddMessage = function(self, text, ...)
        return original(self, FormatChatLine(text), ...)
    end
end

local headerHooked = setmetatable({}, { __mode = "k" })

local function GetEditBoxBorderColor(chatType)
    local t = ns:GetTheme()
    if chatType == "GUILD" or chatType == "OFFICER" then return t.green
    elseif chatType == "PARTY" or chatType == "PARTY_LEADER" then return t.accent
    elseif chatType == "RAID" or chatType == "RAID_LEADER" then return t.orange
    elseif chatType == "RAID_WARNING" or chatType == "YELL" then return t.red
    elseif chatType == "INSTANCE_CHAT" or chatType == "INSTANCE_CHAT_LEADER" or chatType == "BN_WHISPER" then return t.cyan
    elseif chatType == "WHISPER" then return t.secondary
    elseif chatType == "EMOTE" then return t.amber
    elseif chatType == "SAY" then return t.border
    end
    return t.accent
end

local function UpdateEditBoxBorder(editBox)
    if not editBox or (not editBox.tokyoBg and not editBox.SetBackdropBorderColor) then return end
    local chatType = editBox.GetAttribute and editBox:GetAttribute("chatType")
    local c = GetEditBoxBorderColor(chatType)
    ns:SetBorderColor(editBox, c[1], c[2], c[3], 1)
end

local function StyleChatFrame(chatFrame)
    if not chatFrame or chatFrame.tokyoChatStyled then return end
    chatFrame.tokyoChatStyled = true
    HookAddMessage(chatFrame)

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
        ns:KeepHidden(btnFrame)
    end
    ns:KeepHidden(ChatFrameMenuButton)
    ns:KeepHidden(ChatFrameChannelButton)
    ns:KeepHidden(QuickJoinToastButton)

    local bg = CreateFrame("Frame", nil, chatFrame, "BackdropTemplate")
    bg:SetPoint("TOPLEFT", chatFrame, "TOPLEFT", -6, 6)
    bg:SetPoint("BOTTOMRIGHT", chatFrame, "BOTTOMRIGHT", 6, -6)
    bg:SetFrameLevel(math.max(0, chatFrame:GetFrameLevel() - 1))
    ns:ApplyBackdrop(bg, { t.bg[1], t.bg[2], t.bg[3], 0.93 }, t.border)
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
            tabText:SetFont(ns.media.font, 11, "")
            tabText:SetShadowOffset(1, -1)
            tabText:SetShadowColor(0, 0, 0, 0.95)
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
        if editBox.UpdateHeader and not headerHooked[editBox] then
            headerHooked[editBox] = true
            hooksecurefunc(editBox, "UpdateHeader", function(self)
                pcall(UpdateEditBoxBorder, self)
            end)
        end
        pcall(UpdateEditBoxBorder, editBox)
    end
end

function ns:InitChat()
    if not TokyoNightUIDB.styleChat then return end
    if TokyoNightUIDB.chatTimestamps and SetCVar then
        -- Avoid double timestamps with Blizzard's own.
        pcall(SetCVar, "showTimestamps", "none")
    end
    ApplyTokyoChatColors()

    local styledFrames = {}
    local function TrackChat(cf)
        if not cf then return end
        StyleChatFrame(cf)
        if cf.tokyoBackdrop then
            styledFrames[cf] = true
        end
    end

    for i = 1, NUM_CHAT_WINDOWS or 10 do
        TrackChat(_G["ChatFrame" .. i])
    end

    if FCF_OpenTemporaryWindow then
        -- Temporary (whisper/pet battle) windows are ChatFrame11+, listed in CHAT_FRAMES.
        hooksecurefunc("FCF_OpenTemporaryWindow", function()
            for _, frameName in ipairs(CHAT_FRAMES or {}) do
                TrackChat(_G[frameName])
            end
        end)
    end

    -- Keep chat tab labels crisp & readable (Blizzard resets tab colours on switch).
    local function StyleTabColor(tab, isSelected)
        if not tab or not tab.GetFontString then return end
        local fs = tab:GetFontString()
        if not fs then return end
        local t = ns:GetTheme()
        local c = isSelected and t.accent or t.text
        fs:SetFont(ns.media.font, 11, "")
        fs:SetShadowOffset(1, -1)
        fs:SetShadowColor(0, 0, 0, 0.95)
        fs:SetTextColor(c[1], c[2], c[3], isSelected and 1 or 0.72)
    end
    if FCFTab_UpdateColors then
        hooksecurefunc("FCFTab_UpdateColors", function(tab, isSelected)
            pcall(StyleTabColor, tab, isSelected)
        end)
    end
    for cf in pairs(styledFrames) do
        local tab = _G[cf:GetName() .. "Tab"]
        if tab then pcall(StyleTabColor, tab, cf == SELECTED_CHAT_FRAME) end
    end

    -- Tint the chat edit box 1px border to match the active channel (taint-safe post-hook).
    if ChatEdit_UpdateHeader then
        hooksecurefunc("ChatEdit_UpdateHeader", function(editBox)
            pcall(UpdateEditBoxBorder, editBox)
        end)
    end
    if ChatEdit_ActivateChat then
        hooksecurefunc("ChatEdit_ActivateChat", function(editBox)
            pcall(UpdateEditBoxBorder, editBox)
        end)
    end

    -- Optional minimalist mode: fade chat backdrop after a short idle delay (2.5s),
    -- reveal immediately on hover or typing.
    if TokyoNightUIDB.chatFadeBackdrop then
        local FADE_DELAY = 2.5
        local lastActive = {}
        local fadeDriver = CreateFrame("Frame")
        local acc = 0.2
        fadeDriver:SetScript("OnUpdate", function(_, elapsed)
            acc = acc + elapsed
            if acc < 0.15 then return end
            acc = 0

            local now = GetTime()
            local typing = false
            for cf in pairs(styledFrames) do
                local name = cf:GetName()
                local eb = name and _G[name .. "EditBox"]
                if eb and eb:HasFocus() then
                    typing = true
                    break
                end
            end

            for cf in pairs(styledFrames) do
                local bg = cf.tokyoBackdrop
                if bg and cf:IsShown() then
                    local name = cf:GetName()
                    local tab = name and _G[name .. "Tab"]
                    local active = typing
                        or bg:IsMouseOver(10, -10, -10, 10)
                        or (tab and tab:IsShown() and tab:IsMouseOver())
                    if active then
                        lastActive[cf] = now
                        ns:FadeFrame(bg, 1, 0.15)
                    elseif (now - (lastActive[cf] or 0)) >= FADE_DELAY then
                        ns:FadeFrame(bg, 0, 0.50)
                    end
                end
            end
        end)
    end
end
