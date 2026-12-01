local _, ns = ...

function ns:InitBags()
    if not TokyoNightUIDB.showAllInOneBag then return end
    local t = ns:GetTheme()

    local COLS = 10
    local SLOT_SIZE = 34
    local GAP = 4

    local bagWin = CreateFrame("Frame", "TokyoNightBagWindow", UIParent, "BackdropTemplate")
    bagWin:SetSize((COLS * (SLOT_SIZE + GAP)) + 20, 360)
    ns:RestorePosition(bagWin, "BagWindow", "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -24, 96)
    ns:ApplyBackdrop(bagWin, t.bg, t.accent)
    bagWin:SetFrameStrata("HIGH")
    bagWin:SetMovable(true)
    bagWin:EnableMouse(true)
    bagWin:RegisterForDrag("LeftButton")
    bagWin:SetScript("OnDragStart", bagWin.StartMoving)
    bagWin:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        TokyoNightUIDB.positions["BagWindow"] = { point = point, relPoint = relPoint, x = x, y = y }
    end)
    bagWin:Hide()
    ns:CloseOnEscape(bagWin)

    local title = bagWin:CreateFontString(nil, "OVERLAY")
    title:SetFont(ns.media.font, 13, "OUTLINE")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("|cff7aa2f7Inventory|r")

    local slotCounter = bagWin:CreateFontString(nil, "OVERLAY")
    slotCounter:SetFont(ns.media.font, 11, "")
    slotCounter:SetPoint("LEFT", title, "RIGHT", 8, 0)
    slotCounter:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])

    local closeBtn = CreateFrame("Button", nil, bagWin, "UIPanelCloseButton")
    closeBtn:SetPoint("TOPRIGHT", -2, -2)
    closeBtn:SetScript("OnClick", function() bagWin:Hide() end)

    local searchBox = CreateFrame("EditBox", "TokyoNightBagSearch", bagWin, "BackdropTemplate")
    searchBox:SetSize(210, 22)
    searchBox:SetPoint("TOPLEFT", 12, -32)
    searchBox:SetFont(ns.media.font, 11, "")
    searchBox:SetTextColor(t.text[1], t.text[2], t.text[3])
    searchBox:SetAutoFocus(false)
    searchBox:SetTextInsets(6, 6, 0, 0)
    ns:ApplyBackdrop(searchBox, t.bgAlt, t.border)

    local placeholder = searchBox:CreateFontString(nil, "OVERLAY")
    placeholder:SetFont(ns.media.font, 11, "")
    placeholder:SetPoint("LEFT", 6, 0)
    placeholder:SetText("Search items...")
    placeholder:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])

    local sortBtn = CreateFrame("Button", nil, bagWin, "UIPanelButtonTemplate")
    sortBtn:SetSize(64, 22)
    sortBtn:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)
    sortBtn:SetText("Sort")
    sortBtn:SetScript("OnClick", function()
        if C_Container and C_Container.SortBags then
            C_Container.SortBags()
        elseif SortBags then
            SortBags()
        end
    end)

    local junkBtn = CreateFrame("Button", nil, bagWin, "UIPanelButtonTemplate")
    junkBtn:SetSize(74, 22)
    junkBtn:SetPoint("LEFT", sortBtn, "RIGHT", 4, 0)
    junkBtn:SetText("Sell Junk")
    junkBtn:SetScript("OnClick", function()
        if not MerchantFrame or not MerchantFrame:IsShown() then
            print("|cff7aa2f7TokyoNightUI:|r Open a vendor window first to sell grey items.")
            return
        end
        ns:SellJunk()
    end)

    local goldText = bagWin:CreateFontString(nil, "OVERLAY")
    goldText:SetFont(ns.media.font, 11, "OUTLINE")
    goldText:SetPoint("BOTTOMRIGHT", -12, 10)
    goldText:SetTextColor(t.amber[1], t.amber[2], t.amber[3])

    local bagParents = {}
    for b = 0, 4 do
        local p = CreateFrame("Frame", "TokyoNightBagParent" .. b, bagWin)
        p:SetID(b)
        bagParents[b] = p
    end

    local itemButtons = {}
    local filterBag -- set by clicking a bag slot in the header: highlights that bag's items

    local function RefreshBags()
        if not bagWin:IsShown() then return end
        local query = strtrim(searchBox:GetText() or ""):lower()
        placeholder:SetShown(query == "")

        for _, btn in ipairs(itemButtons) do
            btn:Hide()
        end

        local idx = 0
        local freeSlots, totalSlots = 0, 0

        for bag = 0, 4 do
            local numSlots = (C_Container and C_Container.GetContainerNumSlots(bag)) or 0
            totalSlots = totalSlots + numSlots
            for slot = 1, numSlots do
                idx = idx + 1
                local btn = itemButtons[idx]
                if not btn then
                    btn = CreateFrame("ItemButton", "TokyoNightBagItem" .. idx, bagParents[bag], "ContainerFrameItemButtonTemplate,BackdropTemplate")
                    btn:SetSize(SLOT_SIZE, SLOT_SIZE)
                    ns:ApplyBackdrop(btn, t.bgAlt, t.border)
                    local icon = btn.icon or _G[btn:GetName() .. "IconTexture"]
                    if icon then
                        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                        icon:ClearAllPoints()
                        icon:SetPoint("TOPLEFT", 1, -1)
                        icon:SetPoint("BOTTOMRIGHT", -1, 1)
                    end
                    if btn.NormalTexture then btn.NormalTexture:SetAlpha(0) end
                    -- Blizzard's "new item" glow is oversized for these slots; hide it.
                    if btn.NewItemTexture then btn.NewItemTexture:SetAlpha(0) end
                    if btn.BattlepayItemTexture then btn.BattlepayItemTexture:SetAlpha(0) end
                    if btn.flashAnim then btn.flashAnim:Stop() end
                    if btn.newitemglowAnim then btn.newitemglowAnim:Stop() end
                    itemButtons[idx] = btn
                end

                btn:SetParent(bagParents[bag])
                btn:SetID(slot)
                btn:ClearAllPoints()
                local col = (idx - 1) % COLS
                local row = math.floor((idx - 1) / COLS)
                btn:SetPoint("TOPLEFT", bagWin, "TOPLEFT", 12 + (col * (SLOT_SIZE + GAP)), -62 - (row * (SLOT_SIZE + GAP)))

                local info = C_Container and C_Container.GetContainerItemInfo(bag, slot)
                local icon = btn.icon or _G[btn:GetName() .. "IconTexture"]
                local countTxt = btn.Count or _G[btn:GetName() .. "Count"]

                if info and info.iconFileID then
                    if icon then
                        icon:SetTexture(info.iconFileID)
                        icon:Show()
                    end
                    if countTxt then
                        if info.stackCount and info.stackCount > 1 then
                            countTxt:SetText(info.stackCount)
                            countTxt:Show()
                        else
                            countTxt:Hide()
                        end
                    end
                    local qr, qg, qb = ns:GetQualityColor(info.quality)
                    btn:SetBackdropBorderColor(qr, qg, qb, 1.0)

                    local visible = (filterBag == nil or filterBag == bag)
                    if visible and query ~= "" then
                        local itemName = (ns.GetItemInfo(info.itemID) or (info.hyperlink and info.hyperlink:match("%[(.-)%]")) or ""):lower()
                        visible = itemName:find(query, 1, true) ~= nil
                    end
                    btn:SetAlpha(visible and 1.0 or 0.20)
                else
                    freeSlots = freeSlots + 1
                    if icon then icon:Hide() end
                    if countTxt then countTxt:Hide() end
                    btn:SetBackdropBorderColor(t.border[1], t.border[2], t.border[3], 0.65)
                    btn:SetAlpha((query ~= "" or (filterBag ~= nil and filterBag ~= bag)) and 0.20 or 1.0)
                end
                btn:Show()
            end
        end

        local totalRows = math.max(1, math.ceil(idx / COLS))
        bagWin:SetHeight(62 + (totalRows * (SLOT_SIZE + GAP)) + 30)
        slotCounter:SetText(string.format("(%d/%d free)", freeSlots, totalSlots))
        goldText:SetText(ns.GetCoinText(GetMoney() or 0))
    end

    -- Report a refresh failure once in chat rather than leaving an empty window.
    local RefreshBagsRaw, warned = RefreshBags, false
    RefreshBags = function()
        local ok, err = pcall(RefreshBagsRaw)
        if not ok and not warned then
            warned = true
            ns:Print("|cfff7768eBag window error:|r " .. tostring(err))
        end
    end

    -- Equipped bag slots live in the window header (the dock replaces Blizzard's bag bar),
    -- so bags can still be swapped by dragging onto them.
    local function PlaceBagSlots()
        if InCombatLockdown() then return end
        local x = -30
        for _, name in ipairs({ "CharacterReagentBag0Slot", "CharacterBag3Slot", "CharacterBag2Slot", "CharacterBag1Slot", "CharacterBag0Slot" }) do
            local slot = _G[name]
            if slot then
                slot:SetParent(bagWin)
                slot:SetScale(1)
                slot:SetSize(20, 20)
                slot:ClearAllPoints()
                slot:SetPoint("TOPRIGHT", bagWin, "TOPRIGHT", x, -8)
                slot:Show()
                x = x - 22
            end
        end
    end
    PlaceBagSlots()
    if BagsBar and BagsBar.Layout then hooksecurefunc(BagsBar, "Layout", PlaceBagSlots) end
    bagWin:HookScript("OnShow", PlaceBagSlots)

    searchBox:SetScript("OnTextChanged", RefreshBags)
    searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local function HideBlizzardBags()
        for i = 1, NUM_CONTAINER_FRAMES or 13 do
            local cf = _G["ContainerFrame" .. i]
            if cf then cf:Hide() end
        end
        if ContainerFrameCombinedBags then ContainerFrameCombinedBags:Hide() end
    end

    -- One open/close per frame. Blizzard's ToggleAllBags calls OpenAllBags/CloseAllBags
    -- internally, so a single keypress reaches several hooks; without this the window
    -- opened and closed again in the same frame (bag sound, no window).
    local lastChange = -1
    local function SetBagsShown(show)
        HideBlizzardBags()
        local now = GetTime()
        if now == lastChange then return end
        lastChange = now
        if show then
            bagWin:Show()
            RefreshBags()
        else
            bagWin:Hide()
        end
    end

    function ns:ToggleBags()
        SetBagsShown(not bagWin:IsShown())
    end

    hooksecurefunc("ToggleAllBags", function() ns:ToggleBags() end)

    -- Blizzard opens single bags in several ways (on this client, B toggles the backpack
    -- as one bag). Those calls only keep Blizzard's bag frames closed; opening and closing
    -- our window stays with the ToggleAllBags hook above, so B is a clean toggle.
    -- Clicking an equipped bag (1-4) in the window header calls ToggleBag(id): highlight
    -- that bag's items instead; clicking it again clears. B toggles the backpack (0)
    -- through the same function on this client, so only 1-4 count, and only while open.
    if ToggleBag then
        hooksecurefunc("ToggleBag", function(bagID)
            HideBlizzardBags()
            if bagWin:IsShown() and type(bagID) == "number" and bagID >= 1 and bagID <= 4 then
                filterBag = (filterBag ~= bagID) and bagID or nil
                RefreshBags()
            end
        end)
    end
    if OpenBag then hooksecurefunc("OpenBag", function() HideBlizzardBags() end) end

    bagWin:HookScript("OnHide", function()
        filterBag = nil
        -- Items count as seen once the bag has been opened and closed, as in Blizzard's bags.
        if C_NewItems and C_NewItems.ClearAll then C_NewItems.ClearAll() end
    end)
    if ToggleBackpack then
        hooksecurefunc("ToggleBackpack", function() ns:ToggleBags() end)
    end
    if OpenAllBags then
        hooksecurefunc("OpenAllBags", function() SetBagsShown(true) end)
    end
    if CloseAllBags then
        hooksecurefunc("CloseAllBags", function() SetBagsShown(false) end)
    end

    local bagEv = CreateFrame("Frame")
    bagEv:RegisterEvent("BAG_UPDATE_DELAYED")
    bagEv:RegisterEvent("PLAYER_MONEY")
    bagEv:SetScript("OnEvent", RefreshBags)
end
