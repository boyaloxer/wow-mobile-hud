-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The action bars, the menu and the bags in glass, and the bar of experience under it
local _, H = ...
if H.old then return end
local app, UI = H.app, WoWMobile.UI
local G = function(n) return rawget(_G, n) end
local BARS = { { "ActionButton", "MainActionBar", 12 }, { "MultiBarBottomLeftButton", "MultiBarBottomLeft", 12 }, { "MultiBarBottomRightButton", "MultiBarBottomRight", 12 }, { "MultiBarRightButton", "MultiBarRight", 12 }, { "MultiBarLeftButton", "MultiBarLeft", 12 },
	{ "MultiBar5Button", "MultiBar5", 12 }, { "MultiBar6Button", "MultiBar6", 12 }, { "MultiBar7Button", "MultiBar7", 12 }, { "PetActionButton", "PetActionBar", 10 }, { "StanceButton", "StanceBar", 10 } }

local function art(bar, stay) -- the metal around a bar
	for _, k in ipairs({ "BorderArt", "BackgroundArt", "EndCaps" }) do H.Fade("bars", bar[k]) end
	for _, k in ipairs({ "HorizontalDividersPool", "VerticalDividersPool" }) do
		local pool = bar[k]
		if type(pool) == "table" and pool.EnumerateActive then for d in pool:EnumerateActive() do H.Fade("bars", d, stay) end end
	end
end
-- the menu: a white symbol for each, where we know which it is. One we don't know keeps its picture, without the box around it
local MENU = { Character = "person", Profession = "hammer", PlayerSpells = "book", Spellbook = "book", Talent = "target", Achievement = "shield", QuestLog = "exclaim", Guild = "flag", LFD = "eye", LFG = "eye", Collections = "horseshoe", Legacy = "shield", EJ = "news", Housing = "layers", Store = "cart", MainMenu = "gear", Help = "question", PVP = "flag", Social = "person", WorldMap = "search" }
local signs = {}
local function menuButton(b)
	local name = b.GetName and H.Try(b.GetName, b)
	local kind = type(name) == "string" and name:match("^(%a+)MicroButton$")
	if not kind then return end
	local glyph = MENU[kind]
	if not glyph then
		for _, k in ipairs({ "Background", "PushedBackground", "Shadow", "PushedShadow" }) do H.Blank("bars", b, b[k]) end
		return
	end
	H.Bare("bars", b, "Performance") -- (the green line under the last one: how good the connection is)
	local g = signs[b]
	if not g then
		g = CreateFrame("Frame", nil, b)
		g:SetAllPoints(b)
		g:SetFrameLevel(b:GetFrameLevel() + 1)
		g.sign = UI.Glyph(g, glyph, 19, "white")
		g.sign:SetPoint("CENTER")
		if b.HookScript then
			b:HookScript("OnEnter", function() UI.Paint(g.sign, "SetVertexColor", { .5, .88, 1 }) end)
			b:HookScript("OnLeave", function() UI.Paint(g.sign, "SetVertexColor", "white") end)
		end
		signs[b] = g
	end
	g.sign:SetAlpha(b.IsEnabled and H.Try(b.IsEnabled, b) == false and .35 or .92)
	g:Show()
end
local pages
local grooves = {}
local function groove(c) -- what experience and reputation lie in
	if not grooves[c] then
		local f = CreateFrame("Frame", nil, c)
		f:SetPoint("TOPLEFT", c, "TOPLEFT", 2, -2)
		f:SetPoint("BOTTOMRIGHT", c, "BOTTOMRIGHT", -2, 2)
		f:SetFrameLevel(math.max(0, c:GetFrameLevel() - 1))
		UI.Box(f, 4, { 0, 0, 0 }, .45)
		grooves[c] = f
	end
	grooves[c]:Show()
end
-- The arrows that turn the main bar to another page: one wrong click in a fight, and your abilities are gone. Keys for it still work, and so does
-- what the game does by itself, as in stealth
function pages(bar, on)
	local p = bar and bar.ActionBarPageNumber
	if not p then return end
	if not on then H.Fade("bars", p) end
	for _, k in ipairs({ "UpButton", "DownButton" }) do if p[k] and p[k].EnableMouse then p[k]:EnableMouse(on) end end
end
-- Edit Mode makes the bar of experience no narrower than half its size: a little more than a row of buttons. Then it is made to fit the row, so the
-- glass closes around both alike
local fitted = {}
local function size(c, k) -- and it stays where it is: how far it lies from its corner is counted in its own size
	local was = c:GetScale()
	if math.abs(was - k) < .001 then return end
	local p, rel, rp, x, y = c:GetPoint(1)
	c:SetScale(k)
	if p and c:GetNumPoints() == 1 then c:SetPoint(p, rel, rp, x * was / k, y * was / k) end
end
local function fit(c)
	local bar = G("MainActionBar") or G("MainMenuBar")
	local w, row = H.Read(c:GetWidth()), bar and H.Read(bar:GetWidth())
	if not w or not row or w <= 0 then return end
	row = row * bar:GetEffectiveScale() / c:GetParent():GetEffectiveScale()
	local k = row < w and row > w * .85 and row / w or nil
	if k then fitted[c] = true size(c, k) elseif fitted[c] then fitted[c] = nil size(c, 1) end
end
local function tracks()
	local l = {}
	for _, n in ipairs({ "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }) do l[#l + 1] = G(n) end
	return l
end
local function plain(c) H.Fade("bars", c.BarFrameTexture, true) art(c, true) end -- without its frame and the lines across it
-- While the game starts it draws those lines anew more than once, as late as two seconds after the loading screen. Until it is done we look before
-- every picture.
local watch
function watch()
	local f, t = H.lines or CreateFrame("Frame"), 0
	if not H.lines then
		H.lines = f
		f:RegisterEvent("PLAYER_ENTERING_WORLD") -- every loading screen
		f:SetScript("OnEvent", function() watch() end)
	end
	f:SetScript("OnUpdate", function(_, dt)
		t = t + dt
		if t > 15 or not H.running.bars then return f:SetScript("OnUpdate", nil) end
		for _, c in ipairs(tracks()) do plain(c) end
	end)
end
local groups = {} -- for the glass behind them
local function glass() H.Panes("bars", groups, 5) end
local function draw()
	if InCombatLockdown() then return end
	groups = {}
	for _, d in ipairs(BARS) do
		local bar = G(d[2]) or d[2] == "MainActionBar" and G("MainMenuBar")
		if bar and bar.GetLeft then
			local list = {}
			for i = 1, d[3] do
				local b = G(d[1] .. i)
				if b then H.Glass("bars", b, true) list[#list + 1] = b end
			end
			art(bar)
			if d[2] == "MainActionBar" then pages(bar, false) end
			groups[#groups + 1] = list
		end
	end
	local bags, list = G("BagsBar"), {}
	if bags then
		art(bags)
		for _, n in ipairs({ "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot", "KeyRingButton" }) do
			local b = G(n)
			if b then H.Glass("bars", b, true) list[#list + 1] = b end
		end
		groups[#groups + 1] = list
	end
	local menu = G("MicroMenu")
	if menu then
		art(menu)
		if G("MicroMenuContainer") then art(MicroMenuContainer) end
		for _, b in ipairs({ menu:GetChildren() }) do menuButton(b) end
		groups[#groups + 1] = { menu }
	end
	for _, c in ipairs(tracks()) do fit(c) plain(c) groove(c) groups[#groups + 1] = { c } end
	glass()
end
H.Part({
	id = "bars", name = "Action bars", about = "With the menu and the bags", glyph = "grid",
	on = function()
		if not G("ActionButton1") then return false end
		draw()
		app:After(0, watch)
		if H.barsKept == app.epoch then return end
		H.barsKept = app.epoch
		app:Every(1, function() if H.running.bars then glass() end end) -- bars come and go: in a vehicle, with a pet, in Edit Mode
		local function soon() if not InCombatLockdown() then app:After(.05, function() if H.running.bars then draw() end end) end end
		for e in ("EDIT_MODE_LAYOUTS_UPDATED ACTIONBAR_SHOWGRID ACTIONBAR_HIDEGRID UPDATE_SHAPESHIFT_FORMS PET_BAR_UPDATE PLAYER_SPECIALIZATION_CHANGED UPDATE_BONUS_ACTIONBAR UI_SCALE_CHANGED"):gmatch("%S+") do app:RegisterEvent(e, soon) end
	end,
	off = function()
		H.Unglass("bars") H.NoPanes("bars")
		pages(G("MainActionBar"), true)
		for _, g in pairs(signs) do g:Hide() end
		for _, f in pairs(grooves) do f:Hide() end
		for c in pairs(fitted) do fitted[c] = nil size(c, 1) end
	end,
	refresh = draw, peace = draw,
})
