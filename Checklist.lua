-- Testing checklist that pops up beside the vendor window each time one is
-- opened, until "Never show again" is ticked. Each line says whether the
-- vendor that's open right now can exercise that case.

local db

local GREEN, GREY = "|cff40ff40", "|cff808080"

local function ScanVendor()
	local n = GetMerchantNumItems()
	local currency, limited = 0, 0
	for i = 1, n do
		local extended, available
		if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
			local info = C_MerchantFrame.GetItemInfo(i)
			if info then extended, available = info.hasExtendedCost, info.numAvailable end
		else
			local _, _, _, _, a, _, _, e = GetMerchantItemInfo(i)
			extended, available = e, a
		end
		if extended then currency = currency + 1 end
		if available and available >= 0 then limited = limited + 1 end
	end
	return n, currency, limited
end

local function Line(applies, text, detail)
	if applies then
		return GREEN .. "[here] |r" .. text .. GREEN .. "  (" .. detail .. ")|r"
	end
	return GREY .. "[n/a]  " .. text .. "|r"
end

local f = CreateFrame("Frame", "VendorFilterChecklist", UIParent, "BackdropTemplate")
f:SetSize(330, 230)
f:SetFrameStrata("DIALOG")
f:SetBackdrop(BACKDROP_DIALOG_32_32)
f:EnableMouse(true)
f:Hide()

local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -18)
title:SetText("VendorFilter test checklist")

local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -6, -6)

local body = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
body:SetPoint("TOPLEFT", 24, -48)
body:SetPoint("RIGHT", -24, 0)
body:SetJustifyH("LEFT")
body:SetSpacing(4)

local never = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
never:SetPoint("BOTTOMLEFT", 20, 18)
local neverLabel = never.Text or never:CreateFontString(nil, "OVERLAY", "GameFontNormal")
if not never.Text then neverLabel:SetPoint("LEFT", never, "RIGHT", 2, 0) end
neverLabel:SetText("Never show again")
never:SetScript("OnClick", function(self)
	db.neverShowChecklist = self:GetChecked() and true or false
end)

local ok = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
ok:SetSize(80, 22)
ok:SetPoint("BOTTOMRIGHT", -20, 22)
ok:SetText("OK")
ok:SetScript("OnClick", function() f:Hide() end)

local function Refresh()
	local n, currency, limited = ScanVendor()
	body:SetText(table.concat({
		"Try these, then tick the box below:",
		"",
		Line(n > 10, "Paging through filtered results", n .. " items, 2+ pages"),
		Line(currency > 0, "Token/currency costs show; buying works", currency .. " item(s)"),
		Line(limited > 0, "Limited stock greys out when sold out", limited .. " item(s)"),
		Line(true, "Search box hides on the Buyback tab", "any vendor"),
	}, "\n"))
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_CLOSED")
events:SetScript("OnEvent", function(_, event, arg)
	if event == "ADDON_LOADED" then
		if arg == "VendorFilter" then
			VendorFilterDB = VendorFilterDB or {}
			db = VendorFilterDB
		end
	elseif event == "MERCHANT_SHOW" then
		if db and not db.neverShowChecklist then
			never:SetChecked(false)
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", MerchantFrame, "TOPRIGHT", 8, 0)
			Refresh()
			f:Show()
		end
	else
		f:Hide()
	end
end)

SLASH_VENDORFILTER1 = "/vendorfilter"
SlashCmdList.VENDORFILTER = function(msg)
	if msg == "checklist" and db then
		db.neverShowChecklist = false
		print("VendorFilter: checklist will show at the next vendor.")
	else
		print("VendorFilter: /vendorfilter checklist  - re-enable the vendor test checklist")
	end
end
