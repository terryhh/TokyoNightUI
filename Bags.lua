local _, ns = ...

local function FlatButton(parent, text, width, height, onClick, template)
    local t = ns:GetTheme()
    local b = CreateFrame("Button", nil, parent, template or "BackdropTemplate")
    b:SetSize(width, height or 22)
    if not b.SetBackdrop then
        b:SetFrameLevel(parent:GetFrameLevel() + 2)
    end
    ns:ApplyBackdrop(b, t.highlight, t.border)
    local fs = b:CreateFontString(nil, "OVERLAY")
    fs:SetFont(ns.media.mono, 11, "")
    fs:SetPoint("CENTER")
    fs:SetText(text)
    fs:SetTextColor(t.text[1], t.text[2], t.text[3])
    b:SetScript("OnEnter", function(self) ns:SetBorderColor(self, t.accent[1], t.accent[2], t.accent[3], 1) end)
    b:SetScript("OnLeave", function(self) ns:SetBorderColor(self, t.border[1], t.border[2], t.border[3], 1) end)
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end

function ns:InitBags()
    if not TokyoNightUIDB.showAllInOneBag then return end
    local t = ns:GetTheme()

    local COLS = 10
    local SLOT_SIZE = 34
    local GAP = 4
    local MAX_BAG = Enum.BagIndex.ReagentBag or 5

    -- Explicitly protected via SecureHandlerBaseTemplate so SecureHandlerSetFrameRef can
    -- wrap bagWin into a secure frame handle for combat-safe Show/Hide snippets.
    local bagWin = CreateFrame("Frame", "TokyoNightBagWindow", UIParent, "SecureHandlerBaseTemplate")
    bagWin:SetSize((COLS * (SLOT_SIZE + GAP)) + 20, 360)
    bagWin:SetFrameStrata("HIGH")
    bagWin:SetFrameLevel(10)
    ns:RestorePosition(bagWin, "BagWindow", "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -24, 96)
    ns:ApplyBackdrop(bagWin, t.bg, t.accent)
    bagWin:SetMovable(true)
    bagWin:EnableMouse(true)
    bagWin:RegisterForDrag("LeftButton")
    bagWin:SetScript("OnDragStart", function(self)
        if not InCombatLockdown() then self:StartMoving() end
    end)
    bagWin:SetScript("OnDragStop", function(self)
        if not InCombatLockdown() then
            self:StopMovingOrSizing()
            local point, _, relPoint, x, y = self:GetPoint()
            TokyoNightUIDB.positions["BagWindow"] = { point = point, relPoint = relPoint, x = x, y = y }
        end
    end)
    bagWin:Hide()
    ns:CloseOnEscape(bagWin)

    local title = bagWin:CreateFontString(nil, "OVERLAY")
    title:SetFont(ns.media.mono, 13, "OUTLINE")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("|cff82aaffInventory|r")

    local slotCounter = bagWin:CreateFontString(nil, "OVERLAY")
    slotCounter:SetFont(ns.media.mono, 11, "")
    slotCounter:SetPoint("LEFT", title, "RIGHT", 8, 0)
    slotCounter:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])

    local closeBtn = FlatButton(bagWin, "x", 22, 22, nil, "SecureHandlerClickTemplate")
    closeBtn:SetPoint("TOPRIGHT", -6, -6)
    closeBtn:RegisterForClicks("LeftButtonUp")

    local searchBox = CreateFrame("EditBox", "TokyoNightBagSearch", bagWin, "BackdropTemplate")
    searchBox:SetSize(218, 22)
    searchBox:SetPoint("TOPLEFT", 12, -32)
    searchBox:SetFont(ns.media.mono, 11, "")
    searchBox:SetTextColor(t.text[1], t.text[2], t.text[3])
    searchBox:SetAutoFocus(false)
    searchBox:SetTextInsets(6, 6, 0, 0)
    ns:ApplyBackdrop(searchBox, t.bgAlt, t.border)

    local placeholder = searchBox:CreateFontString(nil, "OVERLAY")
    placeholder:SetFont(ns.media.mono, 11, "")
    placeholder:SetPoint("LEFT", 6, 0)
    placeholder:SetText("Search items...")
    placeholder:SetTextColor(t.textMuted[1], t.textMuted[2], t.textMuted[3])

    local sortBtn = FlatButton(bagWin, "Sort", 62, 22, function()
        C_Container.SortBags()
    end)
    sortBtn:SetPoint("LEFT", searchBox, "RIGHT", 6, 0)

    local junkBtn = FlatButton(bagWin, "Sell Junk", 82, 22, function()
        if not MerchantFrame or not MerchantFrame:IsShown() then
            ns:Print("Open a vendor window first to sell grey items.")
            return
        end
        ns:SellJunk()
    end)
    junkBtn:SetPoint("LEFT", sortBtn, "RIGHT", 4, 0)

    local goldText = bagWin:CreateFontString(nil, "OVERLAY")
    goldText:SetFont(ns.media.mono, 11, "OUTLINE")
    goldText:SetPoint("BOTTOMRIGHT", -12, 10)
    goldText:SetTextColor(t.amber[1], t.amber[2], t.amber[3])

    local bagParents = {}
    for b = 0, MAX_BAG do
        local p = CreateFrame("Frame", "TokyoNightBagParent" .. b, bagWin)
        -- Pure C-side bag ID only (never attach tainted Lua methods like GetBagID).
        p:SetID(b)
        bagParents[b] = p
    end

    local itemButtons = {}
    local btnMeta = {} -- local metadata table (never write custom fields onto secure item buttons)
    local slotMap = {} -- ["bag:slot"] -> btn, for O(1) ITEM_LOCK_CHANGED updates
    local filterBag
    local lastRows
    local pendingCombatRefresh = false

    local function IsContainerInteractionOpen()
        return (MerchantFrame and MerchantFrame:IsShown())
            or (SendMailFrame and SendMailFrame:IsShown())
            or (TradeFrame and TradeFrame:IsShown())
            or (BankFrame and BankFrame:IsShown())
            or (GuildBankFrame and GuildBankFrame:IsShown())
    end

    local function UpdateSlotCursor(b, s, info)
        if InRepairMode() then return end
        if not info then
            ResetCursor()
            return
        end
        if IsModifiedClick("DRESSUP") then
            ShowInspectCursor()
        elseif MerchantFrame and MerchantFrame:IsShown() and MerchantFrame.selectedTab == 1 then
            ResetCursor()
            C_Container.ShowContainerSellCursor(b, s)
        elseif info.isReadable then
            ShowInspectCursor()
        else
            ResetCursor()
        end
    end

    local function ShowSlotTooltip(self)
        local m = btnMeta[self]
        local b = (m and m.bag) or self:GetParent():GetID()
        local s = (m and m.slot) or self:GetID()
        local info = C_Container.GetContainerItemInfo(b, s)
        if not info then
            GameTooltip:Hide()
            UpdateSlotCursor(b, s, nil)
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetBagItem(b, s)
        GameTooltip:Show()
        UpdateSlotCursor(b, s, info)
    end

    local function CreateSlotButton(idx, bag, slot)
        -- Pure SecureActionButtonTemplate: right-click runs Blizzard's untainted
        -- SecureActionButton_OnClick (type2="item", item2="bag slot" -> UseContainerItem).
        -- Explicit useOnKeyDown=false ensures RightButtonUp always fires on 12.x
        -- regardless of the ActionButtonUseKeyDown CVar.
        local btn = CreateFrame("Button", "TokyoNightBagItem" .. idx, bagParents[bag], "SecureActionButtonTemplate")
        btn:SetSize(SLOT_SIZE, SLOT_SIZE)
        btn:SetID(slot)
        btn:RegisterForDrag("LeftButton")
        btn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        btn:SetAttribute("useOnKeyDown", false)
        btn:SetAttribute("type2", "item")
        btn:SetAttribute("item2", bag .. " " .. slot)
        btn:SetAttribute("bag", bag)
        btn:SetAttribute("slot", slot)

        -- When a vendor/mail/trade/bank window is open (out of combat), pause
        -- SecureActionButton's type2="item" (which always uses/equips) so
        -- PostClick runs C_Container.UseContainerItem() to sell/mail/deposit.
        btn:SetScript("PreClick", function(self, button)
            if button ~= "RightButton" or InCombatLockdown() then return end
            if IsContainerInteractionOpen() then
                self:SetAttribute("type2", nil)
            else
                self:SetAttribute("type2", "item")
            end
        end)

        -- Left-click pickup / modified click; right-click sell/mail/trade/deposit.
        btn:SetScript("PostClick", function(self, button)
            local m = btnMeta[self]
            local b = (m and m.bag) or self:GetParent():GetID()
            local s = (m and m.slot) or self:GetID()
            if button == "RightButton" then
                if not InCombatLockdown() and IsContainerInteractionOpen() then
                    C_Container.UseContainerItem(b, s)
                    self:SetAttribute("type2", "item")
                end
                return
            end
            if button ~= "LeftButton" then return end
            if IsModifiedClick() then
                local link = C_Container.GetContainerItemLink(b, s)
                if link and HandleModifiedItemClick(link) then return end
                if IsModifiedClick("SPLITSTACK") then
                    local info = C_Container.GetContainerItemInfo(b, s)
                    if info and info.stackCount and info.stackCount > 1 and not info.isLocked then
                        self.SplitStack = function(_, split)
                            C_Container.SplitContainerItem(b, s, split)
                        end
                        StackSplitFrame:OpenStackSplitFrame(info.stackCount, self, "BOTTOMRIGHT", "TOPRIGHT")
                        return
                    end
                end
            else
                C_Container.PickupContainerItem(b, s)
            end
        end)

        btn:SetScript("OnDragStart", function(self)
            local m = btnMeta[self]
            local b = (m and m.bag) or self:GetParent():GetID()
            local s = (m and m.slot) or self:GetID()
            C_Container.PickupContainerItem(b, s)
        end)

        btn:SetScript("OnReceiveDrag", function(self)
            local m = btnMeta[self]
            local b = (m and m.bag) or self:GetParent():GetID()
            local s = (m and m.slot) or self:GetID()
            C_Container.PickupContainerItem(b, s)
        end)

        btn.UpdateTooltip = ShowSlotTooltip
        btn:SetScript("OnEnter", ShowSlotTooltip)
        btn:SetScript("OnLeave", function()
            GameTooltip:Hide()
            ResetCursor()
        end)

        local slotBg = CreateFrame("Frame", nil, btn, "BackdropTemplate")
        slotBg:SetAllPoints(btn)
        slotBg:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
        ns:ApplyBackdrop(slotBg, t.bgAlt, t.border)

        local icon = btn:CreateTexture(nil, "ARTWORK")
        icon:SetPoint("TOPLEFT", 1, -1)
        icon:SetPoint("BOTTOMRIGHT", -1, 1)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        local hl = btn:CreateTexture(nil, "HIGHLIGHT")
        hl:SetPoint("TOPLEFT", 1, -1)
        hl:SetPoint("BOTTOMRIGHT", -1, 1)
        hl:SetTexture(ns.media.flat)
        hl:SetVertexColor(t.accent[1], t.accent[2], t.accent[3], 0.22)

        local cd = CreateFrame("Cooldown", nil, btn, "CooldownFrameTemplate")
        cd:SetPoint("TOPLEFT", 1, -1)
        cd:SetPoint("BOTTOMRIGHT", -1, 1)

        local count = btn:CreateFontString(nil, "OVERLAY")
        count:SetFont(ns.media.mono, 10, "OUTLINE")
        count:SetShadowOffset(1, -1)
        count:SetShadowColor(0, 0, 0, 0.9)
        count:SetPoint("BOTTOMRIGHT", -2, 2)
        count:SetTextColor(1, 1, 1)

        btnMeta[btn] = { bg = slotBg, icon = icon, count = count, cd = cd, bag = bag, slot = slot }
        return btn
    end

    -- Pre-build and anchor all SecureActionButtonTemplate slots out of combat so
    -- opening/closing bagWin during combat lockdown never creates or resizes protected frames.
    local function EnsureBagSlots()
        if InCombatLockdown() then
            pendingCombatRefresh = true
            return
        end
        local idx = 0
        for bag = 0, MAX_BAG do
            local numSlots = C_Container.GetContainerNumSlots(bag) or 0
            for slot = 1, numSlots do
                idx = idx + 1
                local btn = itemButtons[idx]
                if not btn then
                    btn = CreateSlotButton(idx, bag, slot)
                    itemButtons[idx] = btn
                end
                local meta = btnMeta[btn]
                local coordChanged = false
                if meta.bag ~= bag then
                    meta.bag = bag
                    btn:SetParent(bagParents[bag])
                    btn:SetAttribute("bag", bag)
                    if meta.bg then meta.bg:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1)) end
                    coordChanged = true
                end
                if meta.slot ~= slot then
                    meta.slot = slot
                    btn:SetID(slot)
                    btn:SetAttribute("slot", slot)
                    coordChanged = true
                end
                if coordChanged then
                    btn:SetAttribute("item2", bag .. " " .. slot)
                end
                if meta.idx ~= idx then
                    meta.idx = idx
                    btn:ClearAllPoints()
                    local col = (idx - 1) % COLS
                    local row = math.floor((idx - 1) / COLS)
                    btn:SetPoint("TOPLEFT", bagWin, "TOPLEFT", 12 + (col * (SLOT_SIZE + GAP)), -62 - (row * (SLOT_SIZE + GAP)))
                end
                if not btn:IsShown() then btn:Show() end
            end
        end
        for i = idx + 1, #itemButtons do
            if itemButtons[i]:IsShown() then
                itemButtons[i]:Hide()
            end
        end
        local totalRows = math.max(1, math.ceil(idx / COLS))
        if lastRows ~= totalRows then
            lastRows = totalRows
            bagWin:SetHeight(62 + (totalRows * (SLOT_SIZE + GAP)) + 30)
        end
    end

    local function RefreshBags()
        if not bagWin:IsShown() then return end
        if InCombatLockdown() then
            pendingCombatRefresh = true
        else
            EnsureBagSlots()
        end
        local query = strtrim(searchBox:GetText() or ""):lower()
        placeholder:SetShown(query == "")

        wipe(slotMap)
        local idx = 0
        local freeSlots, totalSlots = 0, 0

        for bag = 0, MAX_BAG do
            local numSlots = C_Container.GetContainerNumSlots(bag) or 0
            totalSlots = totalSlots + numSlots
            for slot = 1, numSlots do
                idx = idx + 1
                local btn = itemButtons[idx]
                if not btn then break end

                local meta = btnMeta[btn]
                slotMap[bag .. ":" .. slot] = btn

                local info = C_Container.GetContainerItemInfo(bag, slot)
                local icon = meta.icon
                local countTxt = meta.count

                if info and info.iconFileID then
                    icon:SetTexture(info.iconFileID)
                    icon:SetDesaturated(info.isLocked and true or false)
                    icon:Show()
                    if info.stackCount and info.stackCount > 1 then
                        countTxt:SetText(info.stackCount)
                        countTxt:Show()
                    else
                        countTxt:Hide()
                    end
                    if meta.cd then
                        local start, duration, enable = C_Container.GetContainerItemCooldown(bag, slot)
                        CooldownFrame_Set(meta.cd, start, duration, enable)
                    end
                    local qr, qg, qb = ns:GetQualityColor(info.quality)
                    if meta.bg then ns:SetBorderColor(meta.bg, qr, qg, qb, 1.0) end

                    local visible = (filterBag == nil or filterBag == bag)
                    if visible and query ~= "" then
                        local itemName = (ns.GetItemInfo(info.itemID) or (info.hyperlink and info.hyperlink:match("%[(.-)%]")) or ""):lower()
                        visible = itemName:find(query, 1, true) ~= nil
                    end
                    btn:SetAlpha(visible and 1.0 or 0.20)
                else
                    freeSlots = freeSlots + 1
                    icon:SetDesaturated(false)
                    icon:Hide()
                    countTxt:Hide()
                    if meta.cd then CooldownFrame_Clear(meta.cd) end
                    if meta.bg then ns:SetBorderColor(meta.bg, t.border[1], t.border[2], t.border[3], 0.65) end
                    btn:SetAlpha((query ~= "" or (filterBag ~= nil and filterBag ~= bag)) and 0.20 or 1.0)
                end

                if GameTooltip:IsOwned(btn) then
                    ShowSlotTooltip(btn)
                end
            end
        end

        slotCounter:SetText(string.format("(%d/%d free)", freeSlots, totalSlots))
        goldText:SetText(ns.GetCoinText(GetMoney() or 0))
    end

    local RefreshBagsRaw, warned = RefreshBags, false
    RefreshBags = function()
        local ok, err = pcall(RefreshBagsRaw)
        if not ok and not warned then
            warned = true
            ns:Print("|cfff7768eBag window error:|r " .. tostring(err))
        end
    end

    -- When Blizzard's bag bar is hidden, place the equipped bag slots in the bag window
    -- header so bags can still be swapped by dragging or clicked to highlight their items.
    if TokyoNightUIDB.hideMenuAndBags then
        local function PlaceBagSlots()
            if InCombatLockdown() then return end
            local x = -34
            for _, name in ipairs({ "CharacterReagentBag0Slot", "CharacterBag3Slot", "CharacterBag2Slot", "CharacterBag1Slot", "CharacterBag0Slot" }) do
                local slot = _G[name]
                if slot then
                    slot:SetParent(bagWin)
                    slot:SetScale(1)
                    slot:SetSize(20, 20)
                    slot:ClearAllPoints()
                    slot:SetPoint("TOPRIGHT", bagWin, "TOPRIGHT", x, -7)
                    slot:Show()
                    x = x - 22
                end
            end
        end
        PlaceBagSlots()
        if BagsBar.Layout then hooksecurefunc(BagsBar, "Layout", PlaceBagSlots) end
        bagWin:HookScript("OnShow", PlaceBagSlots)
    end

    searchBox:SetScript("OnTextChanged", RefreshBags)
    searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    local function HideBlizzardBags()
        if InCombatLockdown() then return end
        for i = 1, NUM_CONTAINER_FRAMES do
            local cf = _G["ContainerFrame" .. i]
            if cf then cf:Hide() end
        end
        if ContainerFrameCombinedBags then ContainerFrameCombinedBags:Hide() end
    end

    -- Secure combat-safe snippets for toggling/closing bagWin inside Blizzard's restricted environment.
    local CLOSE_SNIPPET = [[
        local f = self:GetFrameRef("bagWin")
        if f then f:Hide() end
    ]]

    local TOGGLE_SNIPPET = [[
        local f = self:GetFrameRef("bagWin")
        if not f then return end
        if f:IsShown() then
            f:Hide()
        else
            f:Show()
        end
    ]]

    local pendingSecureSetup = false
    local secureButtonsReady = false
    function ns:BindSecureBagToggle(btn)
        if not btn then return end
        if InCombatLockdown() then
            pendingSecureSetup = true
            return
        end
        SecureHandlerSetFrameRef(btn, "bagWin", bagWin)
        btn:SetAttribute("_onclick", TOGGLE_SNIPPET)
    end

    local toggleBtn = CreateFrame("Button", "TokyoNightBagToggleButton", UIParent, "SecureHandlerClickTemplate")
    toggleBtn:RegisterForClicks("LeftButtonDown")
    toggleBtn:EnableMouse(false)

    local function SetupSecureButtons()
        if InCombatLockdown() then
            pendingSecureSetup = true
            return
        end
        pendingSecureSetup = false
        SecureHandlerSetFrameRef(closeBtn, "bagWin", bagWin)
        closeBtn:SetAttribute("_onclick", CLOSE_SNIPPET)
        ns:BindSecureBagToggle(toggleBtn)
        if ns.dockBagButton then
            ns:BindSecureBagToggle(ns.dockBagButton)
        end
        secureButtonsReady = true
    end
    local function RunSafe(label, fn)
        local ok, err = pcall(fn)
        if not ok then
            ns:Print("|cfff7768eBag " .. label .. " failed:|r " .. tostring(err))
        end
    end
    RunSafe("secure setup", SetupSecureButtons)

    local pendingBindings = false
    local function UpdateBagBindings()
        if not secureButtonsReady then return end
        if InCombatLockdown() then
            pendingBindings = true
            return
        end
        pendingBindings = false
        ClearOverrideBindings(toggleBtn)
        local bound = {}
        for _, cmd in ipairs({ "OPENALLBAGS", "TOGGLEBACKPACK" }) do
            local n = select("#", GetBindingKey(cmd))
            for i = 1, n do
                local key = select(i, GetBindingKey(cmd))
                if key and key ~= "" and not bound[key] then
                    bound[key] = true
                    SetOverrideBindingClick(toggleBtn, false, key, toggleBtn:GetName(), "LeftButton")
                end
            end
        end
    end

    -- One open/close per frame so Blizzard's internal ToggleAllBags -> OpenAllBags chain
    -- never opens and closes the window on the same keypress.
    local lastChange = -1
    local function SetBagsShown(show)
        HideBlizzardBags()
        local now = GetTime()
        if now == lastChange then return end
        if InCombatLockdown() then
            if show ~= bagWin:IsShown() then
                lastChange = now
                ns:Print("Cannot toggle bags during combat.")
            end
            return
        end
        lastChange = now
        if show then
            bagWin:Show()
        else
            bagWin:Hide()
        end
    end

    function ns:ToggleBags()
        SetBagsShown(not bagWin:IsShown())
    end

    hooksecurefunc("ToggleAllBags", function() ns:ToggleBags() end)
    hooksecurefunc("ToggleBag", function(bagID)
        HideBlizzardBags()
        if bagWin:IsShown() and type(bagID) == "number" and bagID >= 1 and bagID <= MAX_BAG then
            filterBag = (filterBag ~= bagID) and bagID or nil
            RefreshBags()
        end
    end)
    hooksecurefunc("OpenBag", HideBlizzardBags)
    hooksecurefunc("ToggleBackpack", function() ns:ToggleBags() end)
    hooksecurefunc("OpenAllBags", function() SetBagsShown(true) end)
    hooksecurefunc("CloseAllBags", function() SetBagsShown(false) end)

    bagWin:HookScript("OnShow", function()
        HideBlizzardBags()
        searchBox:ClearFocus()
        RefreshBags()
    end)
    bagWin:HookScript("OnHide", function()
        filterBag = nil
        searchBox:ClearFocus()
        C_NewItems.ClearAll()
    end)

    local pendingRefresh = false
    local function ScheduleRefresh()
        if pendingRefresh or not bagWin:IsShown() then return end
        pendingRefresh = true
        C_Timer.After(0, function()
            pendingRefresh = false
            RefreshBags()
        end)
    end

    -- Pre-build slots and route bag keybinds immediately (and keep synced on login / updates).
    RunSafe("slot prebuild", EnsureBagSlots)
    RunSafe("keybinds", UpdateBagBindings)

    local bagEv = CreateFrame("Frame")
    bagEv:RegisterEvent("PLAYER_ENTERING_WORLD")
    bagEv:RegisterEvent("UPDATE_BINDINGS")
    bagEv:RegisterEvent("BAG_UPDATE_DELAYED")
    bagEv:RegisterEvent("BAG_UPDATE_COOLDOWN")
    bagEv:RegisterEvent("ITEM_LOCK_CHANGED")
    bagEv:RegisterEvent("PLAYER_MONEY")
    bagEv:RegisterEvent("PLAYER_REGEN_ENABLED")
    bagEv:SetScript("OnEvent", function(_, event, bag, slot)
        if event == "PLAYER_REGEN_ENABLED" then
            if pendingSecureSetup then
                RunSafe("secure setup", SetupSecureButtons)
                if secureButtonsReady then
                    RunSafe("keybinds", UpdateBagBindings)
                end
            elseif pendingBindings then
                RunSafe("keybinds", UpdateBagBindings)
            end
            if pendingCombatRefresh then
                pendingCombatRefresh = false
                RunSafe("slot prebuild", EnsureBagSlots)
                if bagWin:IsShown() then
                    ScheduleRefresh()
                end
            end
            return
        end
        if event == "UPDATE_BINDINGS" then
            RunSafe("keybinds", UpdateBagBindings)
            return
        end
        if event == "PLAYER_ENTERING_WORLD" then
            RunSafe("keybinds", UpdateBagBindings)
            RunSafe("slot prebuild", EnsureBagSlots)
            if bagWin:IsShown() then
                ScheduleRefresh()
            end
            return
        end
        if event == "BAG_UPDATE_DELAYED" then
            if not InCombatLockdown() then
                RunSafe("slot prebuild", EnsureBagSlots)
            else
                pendingCombatRefresh = true
            end
            if bagWin:IsShown() then
                ScheduleRefresh()
            end
            return
        end
        if not bagWin:IsShown() then return end
        if event == "ITEM_LOCK_CHANGED" then
            if bag and slot then
                local btn = slotMap[bag .. ":" .. slot]
                local meta = btn and btnMeta[btn]
                if meta and meta.icon then
                    local info = C_Container.GetContainerItemInfo(bag, slot)
                    meta.icon:SetDesaturated(info and info.isLocked and true or false)
                end
            end
            return
        end
        ScheduleRefresh()
    end)
end
