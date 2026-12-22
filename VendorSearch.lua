-- Disorder - Vendor Search: type in the box on the vendor window to hide items whose
-- names don't contain the text (case-insensitive). Clear it to show all.
--
-- Blizzard's MerchantFrame_UpdateMerchantInfo always paints slot i with
-- merchant index (page-1)*10+i. When a filter is active we post-hook it and
-- repaint the 10 slots from a filtered index list, setting each button's ID
-- to the real merchant index so Blizzard's own click/tooltip/buy handlers
-- keep working untouched. No Blizzard globals are replaced.

local PER_PAGE = MERCHANT_ITEMS_PER_PAGE or 10
local MAX_MONEY_WIDTH = 120

local filterText = ""
local matches = {}

local function GetInfo(index)
	if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
		local info = C_MerchantFrame.GetItemInfo(index)
		if info then
			return info.name, info.texture, info.price, info.stackCount, info.numAvailable,
				info.isPurchasable, info.isUsable, info.hasExtendedCost, info.currencyID
		end
		return
	end
	return GetMerchantItemInfo(index)
end

local function Matches(index)
	local name = GetInfo(index)
	if not name then
		local link = GetMerchantItemLink(index)
		name = link and link:match("%[(.-)%]")
	end
	return name and name:lower():find(filterText, 1, true) ~= nil
end

local function BuildMatches()
	wipe(matches)
	for index = 1, GetMerchantNumItems() do
		if Matches(index) then
			matches[#matches + 1] = index
		end
	end
end

local function Tint(merchantButton, itemButton, r1, g1, b1, r2, g2, b2)
	SetItemButtonNameFrameVertexColor(merchantButton, r1, g1, b1)
	SetItemButtonSlotVertexColor(merchantButton, r2, g2, b2)
	SetItemButtonTextureVertexColor(itemButton, r2, g2, b2)
	SetItemButtonNormalTextureVertexColor(itemButton, r2, g2, b2)
end

local function PaintSlot(i, index)
	local itemButton = _G["MerchantItem" .. i .. "ItemButton"]
	local merchantButton = _G["MerchantItem" .. i]
	local money = _G["MerchantItem" .. i .. "MoneyFrame"]
	local alt = _G["MerchantItem" .. i .. "AltCurrencyFrame"]

	local name, texture, price, stackCount, numAvailable, isPurchasable, isUsable, extendedCost, currencyID
	if index then
		name, texture, price, stackCount, numAvailable, isPurchasable, isUsable, extendedCost, currencyID = GetInfo(index)
	end

	if not name then
		itemButton.price, itemButton.hasItem, itemButton.name = nil, nil, nil
		itemButton:Hide()
		SetItemButtonNameFrameVertexColor(merchantButton, 0.5, 0.5, 0.5)
		SetItemButtonSlotVertexColor(merchantButton, 0.4, 0.4, 0.4)
		_G["MerchantItem" .. i .. "Name"]:SetText("")
		money:Hide()
		alt:Hide()
		return
	end

	if currencyID and CurrencyContainerUtil then
		name, texture, numAvailable = CurrencyContainerUtil.GetCurrencyContainerInfo(currencyID, numAvailable, name, texture, nil)
	end

	local canAfford = CanAffordMerchantItem(index)
	local link = GetMerchantItemLink(index)
	_G["MerchantItem" .. i .. "Name"]:SetText(name)
	SetItemButtonCount(itemButton, stackCount)
	SetItemButtonStock(itemButton, numAvailable)
	SetItemButtonTexture(itemButton, texture)

	itemButton.name, itemButton.link, itemButton.texture = name, link, texture
	price = price or 0
	if extendedCost and price <= 0 then
		itemButton.price, itemButton.extendedCost = nil, true
		MerchantFrame_UpdateAltCurrency(index, i, canAfford)
		alt:ClearAllPoints()
		alt:SetPoint("BOTTOMLEFT", "MerchantItem" .. i .. "NameFrame", "BOTTOMLEFT", 2, 31)
		money:Hide()
		alt:Show()
	else
		itemButton.price, itemButton.extendedCost = price, extendedCost and true or nil
		local altWidth = 0
		if extendedCost then
			altWidth = MerchantFrame_UpdateAltCurrency(index, i, canAfford) or 0
			alt:ClearAllPoints()
			alt:SetPoint("LEFT", money:GetName(), "RIGHT", -12, 0)
			alt:Show()
		else
			alt:Hide()
		end
		MoneyFrame_SetMaxDisplayWidth(money, MAX_MONEY_WIDTH - altWidth)
		MoneyFrame_Update(money:GetName(), price)
		SetMoneyFrameColor(money:GetName(), canAfford == false and "gray" or nil)
		money:Show()
	end

	if itemButton.IconQuestTexture then
		itemButton.IconQuestTexture:Hide()
	end
	MerchantFrameItem_UpdateQuality(merchantButton, link)

	itemButton.hasItem = true
	itemButton:SetID(index)
	itemButton:Show()

	local tintRed = not isPurchasable or not isUsable
	if numAvailable == 0 then
		if tintRed then
			Tint(merchantButton, itemButton, 0.5, 0, 0, 0.5, 0, 0)
		else
			Tint(merchantButton, itemButton, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5)
		end
	elseif tintRed then
		Tint(merchantButton, itemButton, 1, 0, 0, 1, 0, 0)
		SetItemButtonTextureVertexColor(itemButton, 0.9, 0, 0)
		SetItemButtonNormalTextureVertexColor(itemButton, 0.9, 0, 0)
	else
		Tint(merchantButton, itemButton, 0.5, 0.5, 0.5, 1, 1, 1)
	end
end

local function UpdatePaging(total)
	local pages = math.max(1, math.ceil(total / PER_PAGE))
	if MERCHANT_PAGE_NUMBER then
		MerchantPageText:SetFormattedText(MERCHANT_PAGE_NUMBER, MerchantFrame.page, pages)
	else
		MerchantPageText:SetFormattedText(PAGE_NUMBER, MerchantFrame.page)
	end
	if total > PER_PAGE then
		MerchantPrevPageButton:SetEnabled(MerchantFrame.page > 1)
		MerchantNextPageButton:SetEnabled(MerchantFrame.page < pages)
		MerchantPageText:Show()
		MerchantPrevPageButton:Show()
		MerchantNextPageButton:Show()
	else
		MerchantPageText:Hide()
		MerchantPrevPageButton:Hide()
		MerchantNextPageButton:Hide()
	end
end

local function Repaint()
	if filterText == "" or MerchantFrame.selectedTab ~= 1 then
		return
	end
	BuildMatches()
	local pages = math.max(1, math.ceil(#matches / PER_PAGE))
	if (MerchantFrame.page or 1) > pages then
		MerchantFrame.page = pages
	end
	local offset = (MerchantFrame.page - 1) * PER_PAGE
	for i = 1, PER_PAGE do
		PaintSlot(i, matches[offset + i])
	end
	UpdatePaging(#matches)
end

hooksecurefunc("MerchantFrame_UpdateMerchantInfo", Repaint)
if MerchantFrame_UpdateItemQualityBorders then
	-- Fires on GET_ITEM_INFO_RECEIVED and repaints borders by unfiltered index.
	hooksecurefunc("MerchantFrame_UpdateItemQualityBorders", Repaint)
end

-- Search box ---------------------------------------------------------------

local box = CreateFrame("EditBox", "Disorder_VendorSearchBox", MerchantFrame, "SearchBoxTemplate")
box:SetAutoFocus(false)
box:SetMaxLetters(60)
-- Flush with the right edge, same inset Blizzard uses for its dropdown.
box:SetPoint("TOPRIGHT", MerchantFrame, "TOPRIGHT", -11, -33)
box:SetSize(150, 20)

-- Forever loads the retail merchant frame, whose class-filter dropdown sits
-- in this corner but is hidden by a game rule (MerchantFilterDisabled). Only
-- make room for it if it's ever actually shown.
local dropdown = MerchantFrame.FilterDropdown
local function LayoutForDropdown()
	if dropdown and dropdown:IsShown() then
		box:SetWidth(120)
		dropdown:SetWidth(110)
		dropdown:ClearAllPoints()
		dropdown:SetPoint("RIGHT", box, "LEFT", -8, 0)
	else
		box:SetWidth(150)
	end
end
if box.Instructions then
	box.Instructions:SetText("Filter items")
end

local function Refresh()
	MerchantFrame.page = 1
	if MerchantFrame:IsShown() then
		MerchantFrame_Update()
	end
end

box:HookScript("OnTextChanged", function(self)
	local text = strtrim(self:GetText() or ""):lower()
	if text ~= filterText then
		filterText = text
		Refresh()
	end
end)
box:HookScript("OnEnterPressed", function(self) self:ClearFocus() end)

-- Only meaningful on the Merchant tab, not Buyback.
hooksecurefunc("MerchantFrame_Update", function()
	box:SetShown(MerchantFrame.selectedTab == 1)
	LayoutForDropdown()
end)

-- Fresh, unfiltered list each time a vendor is opened.
MerchantFrame:HookScript("OnHide", function()
	filterText = ""
	box:SetText("")
	box:ClearFocus()
end)
