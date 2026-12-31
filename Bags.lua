-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The bags on one pane of glass, those for reagents and keys with them: the game's own "combined bags" leaves these out. The windows, the slots, the
-- search and the coins stay the game's, with their clicks. We only lay them out and give them our look, and never call its functions for bags:
-- it would then take what you click there for something an addon did, and refuse it.
local _, H = ...
if H.old then return end
local app, UI = H.app, WoWMobile.UI
local G = function(n) return rawget(_G, n) end
local GLOW, REAGENTS, STEP = "Interface\\AddOns\\WoWMobile_HUD\\glow", 5, 42 -- a slot and the space beside it
local KEYS = G("KEYRING_CONTAINER") or -2
local PARTS = { { REAGENTS, "Reagents" }, { KEYS, "Keys" } } -- what goes under the other bags, in this order
local skins, joined, quiet, raised = {}, false, {}, {} -- raised: the windows that are a part of the big one now

local function frames() -- all of its windows for bags
	local l = { G("ContainerFrameCombinedBags") }
	for i = 1, 13 do l[#l + 1] = G("ContainerFrame" .. i) end
	return l
end
local function id(f) return H.Try(f.GetID, f) or 0 end
local function window(bag) -- the one that has this bag now
	for i = 1, 13 do
		local f = G("ContainerFrame" .. i)
		if f and f:IsShown() and id(f) == bag then return f end
	end
end
local function free(from, to)
	local n = 0
	for b = from, to do n = n + (C_Container and H.Try(C_Container.GetContainerNumFreeSlots, b) or 0) end
	return n
end

---------------------------------------------------------------------------
-- The slots
---------------------------------------------------------------------------
-- what the game lays over a slot is square: cut to the shape of ours
local TRIM = { "NewItemTexture", "BattlepayItemTexture", "BagIndicator", "flash", "IconQuestTexture", "searchOverlay", "ItemContextOverlay", "ExtendedSlot", "Highlight", "IconOverlay" }
local rings, trimmed = {}, {}
local function slot(b)
	local s = H.skins[b]
	if not s or not s.on then
		s = H.Glass("bags", b, true)
		if not s then return end
		H.Blank("bags", b, b.EmptyBagIcon)
		for _, k in ipairs(TRIM) do
			local t = b[k]
			if type(t) == "table" and t.AddMaskTexture and not trimmed[t] then t:AddMaskTexture(s.mask) trimmed[t] = s.mask end
		end
	end
	local ring = rings[b]
	if not ring then
		ring = b:CreateTexture(nil, "OVERLAY", nil, 2)
		ring:SetTexture(GLOW)
		ring:SetAllPoints(s.icon)
		rings[b] = ring
		-- An empty slot has a picture of its own, and only the glass is to be left of it. The game says itself which one it draws, each time it does:
		-- while the bags are sorted, asking what lies in a slot can give another answer than what is drawn there a moment later.
		if type(b.SetItemButtonTexture) == "function" then
			hooksecurefunc(b, "SetItemButtonTexture", function(_, picture)
				if not H.running.bags then return end
				s.icon:SetAlpha(H.Has(picture) and 1 or 0)
				if H.Has(picture) then s.icon:SetTexCoord(.07, .93, .07, .93) end
			end)
		end
	end
	local bag = b.GetBagID and H.Try(b.GetBagID, b)
	local info = bag and C_Container and H.Try(C_Container.GetContainerItemInfo, bag, b:GetID())
	s.icon:SetAlpha(info and 1 or 0)
	if info then s.icon:SetTexCoord(.07, .93, .07, .93) end
	local q = info and H.Read(info.quality)
	local c = q and q > 1 and rawget(_G, "ITEM_QUALITY_COLORS") and ITEM_QUALITY_COLORS[q]
	ring:SetShown(c and true or false)
	if c then ring:SetVertexColor(c.r, c.g, c.b) end
end
local function slots(f)
	if not H.running.bags or not f:IsShown() then return end
	for _, b in ipairs(type(f.Items) == "table" and f.Items or {}) do if b:IsShown() then slot(b) end end
	local s = skins[f]
	if s then
		local whole = f == G("ContainerFrameCombinedBags")
		s.count:SetText(whole and free(0, 4) .. " free" or free(id(f), id(f)) .. " free")
		for i, d in ipairs(PARTS) do s.more[i].n:SetText(free(d[1], d[1]) .. " free") end
	end
end

---------------------------------------------------------------------------
-- The window around them
---------------------------------------------------------------------------
local layout, aim
local function dress(f)
	local s = skins[f]
	if not s then
		s = { pane = CreateFrame("Frame", nil, f) }
		skins[f] = s
		s.pane:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
		s.pane:EnableMouse(true)
		UI.Over(s.pane, 18, .92)
		s.head = CreateFrame("Frame", nil, f)
		s.head:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		s.head:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
		s.head:SetHeight(34)
		s.title = UI.Text(s.head, "", { size = 14, weight = "bold", color = "white" })
		s.title:SetPoint("LEFT", s.head, "TOPLEFT", 37, -20)
		s.count = UI.Text(s.head, "", { size = 11, weight = "medium", color = { .72, .78, .82 } })
		s.count:SetPoint("LEFT", s.title, "RIGHT", 7, 0)
		-- the lines over the reagents and the keys, where they belong to it
		s.more = {}
		for i, d in ipairs(PARTS) do
			local m = CreateFrame("Frame", nil, f)
			m:SetHeight(18)
			m.t = UI.Text(m, d[2], { size = 12, weight = "bold", color = "white" })
			m.t:SetPoint("LEFT", m, "LEFT", 2, -1)
			m.n = UI.Text(m, "", { size = 11, weight = "medium", color = { .72, .78, .82 } })
			m.n:SetPoint("LEFT", m.t, "RIGHT", 7, 0)
			m:Hide()
			s.more[i] = m
		end
		s.foot = CreateFrame("Frame", nil, f) -- for the coins, under them
		s.foot:SetHeight(18)
		if type(f.UpdateItems) == "function" then hooksecurefunc(f, "UpdateItems", function() slots(f) end) end
		f:HookScript("OnShow", function() if H.running.bags then dress(f) app:After(0, layout) end end)
		f:HookScript("OnHide", function() if H.running.bags then layout() end end)
	end
	for _, k in ipairs({ "NineSlice", "Bg", "PortraitContainer", "TitleContainer", "TopTileStreaks", "Background1Slot", "FilterIcon" }) do H.Fade("bags", f[k]) end
	if f.MoneyFrame then H.Fade("bags", f.MoneyFrame.Border) end
	local whole = f == G("ContainerFrameCombinedBags")
	if f.PortraitButton then
		H.Bare("bags", f.PortraitButton)
		H.Drop("bags", f.PortraitButton, "bag", 23, whole and -9 or 2, whole and 7 or -2)
	end
	if f.CloseButton then
		H.Bare("bags", f.CloseButton)
		H.Drop("bags", f.CloseButton, "close", 21, -8, -8)
	end
	s.title:SetText(whole and "Bags" or C_Container and H.Try(C_Container.GetBagName, id(f)) or "Bag")
	s.title:SetWidth(whole and 0 or 70)
	s.pane:Show() s.head:Show()
end
local function search() -- the field to search in, and the button that sorts
	local box, sort = G("BagItemSearchBox"), G("BagItemAutoSortButton")
	if box and box.GetParent and skins[box:GetParent()] and box:IsShown() then
		local f = box:GetParent()
		for _, k in ipairs({ "Left", "Middle", "Right" }) do H.Blank("bags", box, box[k]) end
		H.Font("bags", box, "", 12) H.Font("bags", box.Instructions, "", 12)
		if not skins.field then
			skins.field = CreateFrame("Frame", nil, box)
			skins.field:SetPoint("TOPLEFT", box, "TOPLEFT", -7, 2)
			skins.field:SetPoint("BOTTOMRIGHT", box, "BOTTOMRIGHT", 4, -2)
			skins.field:SetFrameLevel(math.max(0, box:GetFrameLevel() - 1))
			UI.Over(skins.field, 11, .5, "small")
		end
		skins.field:Show()
		box:ClearAllPoints()
		box:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -38)
		box:SetWidth(math.max(80, f:GetWidth() - 16 - 46))
	end
	if sort and sort:IsShown() then H.Bare("bags", sort) H.Drop("bags", sort, "list", 23, 2, -1) end
end

-- the slots of the reagent bag: the last one lies below on the right, as the game does it
local function grid(f, columns, right, bottom)
	local n = 0
	for i, b in ipairs(f.Items or {}) do
		b:ClearAllPoints()
		b:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -right - (i - 1) % columns * STEP, bottom + math.floor((i - 1) / columns) * STEP)
		n = i
	end
	return math.ceil(n / columns)
end
-- its own title and buttons sleep while it is a part of the other
local function hush(f, on)
	for _, c in ipairs({ f:GetChildren() }) do
		local ours = skins[f] and (c == skins[f].pane or c == skins[f].head or c == skins[f].more[1] or c == skins[f].more[2] or c == skins[f].foot)
		if not (c.GetBagID and c.icon) and not c.glass and not ours and c.EnableMouse and c.IsMouseEnabled then
			if on and quiet[c] == nil then quiet[c] = { H.Try(c.IsMouseEnabled, c) and true or false, c:GetAlpha() } c:EnableMouse(false) c:SetAlpha(0)
			elseif not on and quiet[c] then c:EnableMouse(quiet[c][1]) c:SetAlpha(quiet[c][2]) quiet[c] = nil end
		end
	end
	local s = skins[f]
	if s then s.pane:SetShown(not on) s.head:SetShown(not on) end
end
-- The glass behind the big window when others are a part of it. Which of the windows lies in front changes with every click, so none may have glass that
-- reaches behind another: each has only the piece behind its own slots. Every piece is the whole pane, seen through an opening of its own; so the
-- edges, the corners and the shade run on from one to the next.
--   from, to: how far under the lower edge of the big window it begins and ends; nil: with the end of the pane
local pieces = {}
local function piece(owner, all, below, from, to)
	pieces[owner] = pieces[owner] or { n = 0 }
	local l = pieces[owner]
	l.n = l.n + 1
	local c = l[l.n]
	if not c then
		c = CreateFrame("Frame", nil, owner)
		c.glass = true
		c:SetClipsChildren(true)
		c:EnableMouse(true)
		c.p = CreateFrame("Frame", nil, c)
		UI.Over(c.p, 18, .92)
		l[l.n] = c
	end
	c:SetFrameLevel(math.max(0, owner:GetFrameLevel() - 1))
	c:ClearAllPoints()
	if from then c:SetPoint("TOPLEFT", all, "BOTTOMLEFT", -24, -from) else c:SetPoint("TOPLEFT", all, "TOPLEFT", -24, 22) end
	c:SetPoint("BOTTOMRIGHT", all, "BOTTOMRIGHT", 24, -(to or below + 20))
	if c.SetHitRectInsets then c:SetHitRectInsets(20, 20, from and 0 or 20, to and 0 or 20) end
	c.p:SetPoint("TOPLEFT", all, "TOPLEFT", -4, 2)
	c.p:SetPoint("BOTTOMRIGHT", all, "BOTTOMRIGHT", 4, -below)
	c:Show()
end
local function glue(all, below, parts) -- parts: { window, from, to }, from above
	for _, l in pairs(pieces) do l.n = 0 end
	local from
	for _, d in ipairs(parts) do
		piece(all, all, below, from, d[2])
		piece(d[1], all, below, d[2], d[3])
		from = d[3]
	end
	if from then piece(all, all, below, from) end
	for _, l in pairs(pieces) do for i = l.n + 1, #l do l[i]:Hide() end end
end
H.bagPieces, H.skinsOf = pieces, function(f) return skins[f] end
local function coins(f) -- they go down with the end of the window
	local s, m = skins[f], f.MoneyFrame
	if joined and m and m.CopperButton and m.CopperButton:IsShown() then
		m.CopperButton:ClearAllPoints()
		m.CopperButton:SetPoint("RIGHT", s.foot, "RIGHT", -2, 0)
	elseif m and m.CopperButton and s.down then
		m.CopperButton:ClearAllPoints()
		m.CopperButton:SetPoint("RIGHT", m, "RIGHT", -13, 0)
	end
	s.down = joined
end
local function dock() -- how high our bars reach on the right
	local top = 0
	for _, p in ipairs(H.running.bars and H.panes.bars or {}) do
		if p:IsShown() and p:GetWidth() > p:GetHeight() and p:GetRight() > UIParent:GetWidth() * .72 then top = math.max(top, p:GetTop()) end
	end
	return top
end
function layout()
	if not H.running.bags then return end
	local all = G("ContainerFrameCombinedBags")
	if (all and all.IsProtected and all:IsProtected()) and InCombatLockdown() then return end
	joined = false
	local parts = {}
	local below, now = 0, {} -- how far it goes on under the big window; the windows that are a part of it
	for i, d in ipairs(PARTS) do
		local f, m = window(d[1]), skins[all] and skins[all].more[i]
		local here = all and all:IsShown() and m and f and skins[f] and type(f.Items) == "table" and #f.Items > 0
		if here then
			if joined then below = below + 24 end
			m:ClearAllPoints()
			m:SetPoint("BOTTOMLEFT", all, "BOTTOMLEFT", 8, 2 - below)
			m:SetPoint("BOTTOMRIGHT", all, "BOTTOMRIGHT", -8, 2 - below)
			hush(f, true)
			local rows = grid(f, 10, 8, 0)
			f:SetSize(all:GetWidth(), rows * STEP)
			joined, now[f], raised[f] = true, -below, true
			parts[#parts + 1] = { f, below, below + rows * STEP }
			below = below + rows * STEP
		end
		if m then m:SetShown(here and true or false) end
	end
	if joined then below = below + 28 end
	glue(all, below, parts)
	for f in pairs(raised) do
		if not now[f] then -- a window of its own again
			raised[f] = nil
			hush(f, false)
			if f:IsShown() then
				local rows = grid(f, 4, 7, 9)
				f:SetSize(178, rows * STEP - 5 + 57)
			end
		end
	end
	for f, s in pairs(skins) do
		if f ~= "field" and f:IsShown() then
			local more = joined and f == all
			s.pane:ClearAllPoints()
			s.pane:SetPoint("TOPLEFT", f, "TOPLEFT", -4, 2)
			s.pane:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, -4)
			if f == all then s.pane:SetShown(not more) end
			s.foot:ClearAllPoints()
			s.foot:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, -below + 7)
			s.foot:SetWidth(200)
			coins(f)
		end
	end
	-- over the bars, and no higher than the screen
	for _, f in ipairs(frames()) do
		if f:IsShown() then
			local p, rel, rp, x = f:GetPoint(1)
			if p == "BOTTOMRIGHT" and rp == p and rel == f:GetParent() then -- the first of them; the others hang on it
				local k, y, add = f:GetScale(), math.max(85, dock() + 10), f == all and below or 0
				local fits = (UIParent:GetHeight() - y - 12) / (f:GetHeight() + add)
				if fits < k then x = x * k / fits k = fits f:SetScale(k) end
				f:ClearAllPoints()
				f:SetPoint(p, rel, rp, x, y / k + add)
			elseif now[f] then
				f:SetScale(all:GetScale())
				f:ClearAllPoints()
				f:SetPoint("TOPRIGHT", all, "BOTTOMRIGHT", 0, now[f])
			end
		end
	end
	search()
	for _, f in ipairs(frames()) do slots(f) end
	aim()
end
H.BagsJoined = function() return joined end

---------------------------------------------------------------------------
-- One click on any bag of the bar opens all of them, the next closes them
---------------------------------------------------------------------------
-- Over each button of the bar lies one of ours that presses the game's own buttons for you. So it is the game that opens the bags, not an addon,
-- and what is in them can be used as ever.
local PACK, REAGENT = "MainMenuBarBackpackButton", "CharacterReagentBag0Slot"
local RING = "KeyRingButton"
local BAGS = { { PACK, 0 }, { "CharacterBag0Slot", 1, true }, { "CharacterBag1Slot", 2, true }, { "CharacterBag2Slot", 3, true }, { "CharacterBag3Slot", 4, true }, { REAGENT, REAGENTS }, { RING, KEYS } } -- true: the backpack's window has it
local covers, ears = {}, CreateFrame("Frame")
local function has(bag)
	if bag == KEYS then return G(RING) and G(RING):IsShown() and H.Try(G("GetCVarBool"), "showKeyring") and (H.Try(G("GetKeyRingSize")) or 0) > 0 end
	return C_Container and (H.Try(C_Container.GetContainerNumSlots, bag) or 0) > 0
end
local function press() -- which of the game's buttons are to be pressed now
	local open, shut = {}, {}
	local one = H.Try(G("GetCVarBool"), "combinedBags")
	local shown = {}
	for i = 1, 13 do
		local f = G("ContainerFrame" .. i)
		if f and f:IsShown() then shown[id(f)] = true end
	end
	local all = G("ContainerFrameCombinedBags")
	if one then shown[0] = all and all:IsShown() or nil end
	for _, b in ipairs(BAGS) do
		if not (one and b[3]) and has(b[2]) then local l = shown[b[2]] and open or shut l[#l + 1] = b[1] end
	end
	if #open == 0 then return shut end
	return not one and shown[0] and { PACK } or open -- (without the one window the backpack closes the others with it)
end
function aim()
	if InCombatLockdown() then return end -- the game lets nobody change such a button in a fight; what it does stays right then
	local text = "/click " .. table.concat(press(), "\n/click ")
	local carries = H.Try(G("CursorHasItem")) -- to put something into a bag, the button itself is needed
	for n, c in pairs(covers) do
		c:SetAttribute("macrotext", text)
		c:SetShown(H.running.bags and not carries or false)
	end
end
local function cover()
	if InCombatLockdown() then return end
	for _, d in ipairs(BAGS) do
		local n, b = d[1], G(d[1])
		if b and not covers[n] then
			local c = CreateFrame("Button", nil, b, "SecureActionButtonTemplate")
			c:SetAllPoints(b)
			c:SetFrameLevel(b:GetFrameLevel() + 5)
			c:RegisterForClicks("AnyUp")
			c:SetAttribute("useOnKeyDown", false)
			c:SetAttribute("type", "macro")
			c:SetAttribute("shift-macrotext*", "/click " .. n) -- as the game has it
			if c.SetPropagateMouseMotion then c:SetPropagateMouseMotion(true) end -- its tooltip, and the light under the mouse
			c:RegisterForDrag("LeftButton")
			c:SetScript("OnDragStart", function() if n ~= PACK and n ~= RING and G("PickupBagFromSlot") then PickupBagFromSlot(b:GetID()) end end)
			c:SetScript("OnReceiveDrag", function() if n == PACK then PutItemInBackpack() elseif n == RING then if CursorHasItem() then PutKeyInKeyRing() end else PutItemInBag(b:GetID()) end end)
			covers[n] = c
		end
	end
	aim()
end
local settle -- when the bags have come to rest: once more, all of them
ears:SetScript("OnEvent", function(_, event)
	if not H.running.bags then return end
	if event ~= "BAG_UPDATE_DELAYED" then return aim() end
	if settle then return end
	settle = true
	app:After(.3, function() settle = nil if H.running.bags then for _, f in ipairs(frames()) do slots(f) end end end)
end)
H.covers = covers

local hooked = false
local function draw()
	for _, f in ipairs(frames()) do dress(f) end
	cover()
	layout()
end
H.Part({
	id = "bags", name = "Bags", about = "One window, reagents and keys too", glyph = "bag",
	on = function()
		if not G("ContainerFrame1") or not hooksecurefunc then return false end
		H.running.bags = true
		for _, f in ipairs(frames()) do dress(f) end
		if not hooked then
			hooked = true
			if G("UpdateContainerFrameAnchors") then hooksecurefunc("UpdateContainerFrameAnchors", function() if H.running.bags then layout() end end) end
			if G("MoneyFrame_Update") then hooksecurefunc("MoneyFrame_Update", function() local f = G("ContainerFrameCombinedBags") if H.running.bags and joined and f and skins[f] then coins(f) end end) end
		end
		for _, e in ipairs({ "PLAYER_REGEN_ENABLED", "CURSOR_CHANGED", "BAG_CONTAINER_UPDATE", "CVAR_UPDATE", "BAG_UPDATE_DELAYED" }) do pcall(ears.RegisterEvent, ears, e) end
		cover()
		layout()
	end,
	off = function()
		H.running.bags = nil
		ears:UnregisterAllEvents()
		for _, c in pairs(covers) do c:Hide() end
		joined = false
		for _, f in ipairs(frames()) do
			hush(f, false)
			local s = skins[f]
			if s then s.pane:Hide() s.head:Hide() for _, m in ipairs(s.more) do m:Hide() end coins(f) end
			for _, b in ipairs(type(f.Items) == "table" and f.Items or {}) do if H.skins[b] then H.skins[b].icon:SetAlpha(1) end end
		end
		glue(nil, 0, {})
		raised = {}
		for _, t in pairs(rings) do t:Hide() end
		for t, m in pairs(trimmed) do t:RemoveMaskTexture(m) end
		trimmed = {}
		if skins.field then skins.field:Hide() end
		H.NoDrops("bags") H.Unglass("bags")
	end,
	refresh = draw,
})
