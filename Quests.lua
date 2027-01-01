-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The quests you follow, on a card of glass in the place of the game's own list. A click on one opens it in the quest log.
local _, H = ...
if H.old then return end
local app, UI = H.app, WoWMobile.UI
local W, TOP, MOST = 280, 42, 500
local card, away, home, due
local rows = {}
local GREEN, BLUE = { .35, .85, .5 }, { .5, .88, 1 }

local function fill(f, color, alpha)
	local t = f:CreateTexture(nil, "ARTWORK")
	t:SetTexture("Interface\\Buttons\\WHITE8X8")
	t:SetVertexColor(color[1], color[2], color[3], alpha or 1)
	return t
end
-- -> { { id, title, done, lines = { { text, count } }, share = 0 to 1 or nil }, ... }: what can be handed in, then what is to do here, then the rest.
-- Many that can be handed in become one entry with all their names, or they would push out what you are doing.
local FEW = 2
function H.Quests()
	local Q, list = C_QuestLog, {}
	for i = 1, H.Try(Q.GetNumQuestWatches) or 0 do
		local id = H.Try(Q.GetQuestIDForQuestWatchIndex, i)
		local title = id and H.Try(Q.GetTitleForQuestID, id)
		if title then
			local q = { id = id, title = title, lines = {} }
			local have, need, open = 0, 0, false
			local ok, all = pcall(Q.GetQuestObjectives, id)
			for _, o in ipairs(ok and type(all) == "table" and all or {}) do
				local n, m = tonumber(o.numFulfilled) or 0, tonumber(o.numRequired) or 0
				have, need = have + math.min(n, m), need + m
				if not o.finished then
					open = true
					local text = tostring(o.text or ""):gsub("^%s*%d+/%d+%s*", ""):gsub("%s*:%s*%d+/%d+%s*$", "")
					if text:find("%S") then q.lines[#q.lines + 1] = { text, m > 1 and n .. "/" .. m or "" } end -- (some have no words)
				end
			end
			q.done = H.Try(Q.IsComplete, id) or H.Try(Q.ReadyForTurnIn, id) or not open and need > 0
			q.share = not q.done and need > 1 and have > 0 and have / need or nil -- (a bar with nothing in it is only one line more)
			list[#list + 1], q.n, q.here = q, i, H.Try(Q.IsOnMap, id) and true or false
		end
	end
	local all = #list
	table.sort(list, function(a, b)
		if (a.done and true or false) ~= (b.done and true or false) then return a.done and true or false end
		if a.here ~= b.here then return a.here end
		return a.n < b.n
	end)
	local n, names = 0, {}
	for _, q in ipairs(list) do if q.done then n = n + 1 names[n] = q.title end end
	if n > FEW then
		for _ = 1, n do table.remove(list, 1) end
		table.insert(list, 1, { title = n .. " ready to turn in", done = true, lines = { { table.concat(names, ", "), "" } }, many = true })
	end
	return list, all
end

local function row(i)
	local r = CreateFrame("Button", nil, card)
	r:SetWidth(W)
	r.line = fill(r, { 1, 1, 1 }, .12)
	if UI.Hair then UI.Hair(r.line) else r.line:SetHeight(1) end
	r.line:SetPoint("TOPLEFT", 16, 0)
	r.line:SetPoint("TOPRIGHT", -16, 0)
	r.over = fill(r, { 1, 1, 1 }, .06)
	r.over:SetPoint("TOPLEFT", 6, -3)
	r.over:SetPoint("BOTTOMRIGHT", -6, 2)
	r.over:Hide()
	r.title = UI.Text(r, "", { size = 14, weight = "medium", color = "white", width = W - 54 })
	r.title:SetPoint("TOPLEFT", 16, -9)
	r.check = UI.Glyph(r, "check", 15, GREEN)
	r.check:SetPoint("TOPRIGHT", -16, -9)
	r.lines = {}
	r.back, r.bar = fill(r, { 0, 0, 0 }, .5), fill(r, BLUE)
	r.back:SetSize(W - 32, 4) r.bar:SetHeight(4)
	r.back:SetPoint("BOTTOMLEFT", 16, 9)
	r.bar:SetPoint("LEFT", r.back, "LEFT")
	r:RegisterForClicks("LeftButtonUp")
	r:SetScript("OnEnter", function(self) self.over:Show() end)
	r:SetScript("OnLeave", function(self) self.over:Hide() end)
	r:SetScript("OnClick", function(self)
		local open = rawget(_G, "QuestMapFrame_OpenToQuestDetails")
		if open and self.id and not InCombatLockdown() then pcall(open, self.id) end
	end)
	rows[i] = r
	return r
end
local function set(r, q)
	r.id = q.id
	r.title:SetText(q.title)
	r.check:SetShown(q.done and true or false)
	local y, list = 29, q.done and not q.many and { { "Ready to turn in", "" } } or q.lines
	for i = 1, math.max(#list, #r.lines) do
		local l, t = list[i], r.lines[i]
		if not t then
			t = { UI.Text(r, "", { size = 12, color = "white", width = W - 82, lines = 3 }), UI.Text(r, "", { size = 12, weight = "medium", color = "white", justify = "RIGHT", width = 44 }) }
			r.lines[i] = t
		end
		t[1]:SetShown(l ~= nil) t[2]:SetShown(l ~= nil)
		if l then
			t[1]:SetWidth(l[2] == "" and W - 32 or W - 82)
			t[1]:SetText(l[1]) t[2]:SetText(l[2])
			t[1]:SetPoint("TOPLEFT", r, "TOPLEFT", 16, -y)
			t[2]:SetPoint("TOPRIGHT", r, "TOPRIGHT", -16, -y)
			if q.done and not q.many then t[1]:SetTextColor(GREEN[1], GREEN[2], GREEN[3]) else t[1]:SetTextColor(1, 1, 1, .75) end
			y = y + t[1]:GetStringHeight() + 3
		end
	end
	r.back:SetShown(q.share ~= nil) r.bar:SetShown(q.share ~= nil and q.share > 0)
	if q.share then r.bar:SetWidth(math.max(1, (W - 32) * q.share)) y = y + 9 end
	r:SetHeight(y + 7)
end
local function draw()
	due = nil
	if not card or not H.running.quests and not H.starting then return end
	local list, all = H.Quests()
	local y, shown = TOP, 0
	local how = H.QuestView()
	card:SetShown(how ~= "closed")
	card.count:SetText("") card.count:SetText(all)
	UI.SetGlyph(card.fold.g, how == "small" and "down" or "up")
	if how ~= "open" then
		for _, r in ipairs(rows) do r:Hide() end
		card.more:Hide()
		card.left = 0
		card:SetWidth(168)
		card:SetHeight(38)
		card:SetAlpha(1)
		return
	end
	card:SetWidth(W)
	card.from = math.max(0, math.min(card.from or 0, #list - 1)) -- how far it was turned with the mouse wheel
	for i = 1, math.max(#list - card.from, #rows) do
		local r = rows[i] or row(i)
		local q = list[i + card.from]
		if q and shown == i - 1 then
			set(r, q)
			if y + r:GetHeight() <= MOST then
				r:SetPoint("TOPLEFT", card, "TOPLEFT", 0, -y)
				y, shown = y + r:GetHeight(), i
			end
		end
		r:SetShown(shown == i)
	end
	card.left = #list - card.from - shown
	card.more:SetShown(card.left > 0 or card.from > 0)
	card.more:SetText(card.left > 0 and "Scroll for " .. card.left .. " more" or "Scroll up for the first ones")
	if card.more:IsShown() then y = y + 22 end
	card:SetHeight(y + 6)
	card:SetAlpha(#list > 0 and 1 or 0)
end
-- how the card is: "open", "small" (its title only) or "closed". H.QuestView(how) changes and keeps it
function H.QuestView(how)
	if how then
		app.db.view = how ~= "open" and how or nil
		if card then card.from = 0 draw() end
	end
	return app.db.view or "open"
end
local function soon() if not due then due = true app:After(.2, draw) end end

local function place()
	card:ClearAllPoints()
	local at = app.db.at or home
	local y = at[2]
	if y == "map" then -- under the minimap, however large that is
		local low = Minimap and H.Read(Minimap:GetBottom())
		y = low and low * Minimap:GetEffectiveScale() / UIParent:GetEffectiveScale() - UIParent:GetTop() - 28 or -300
	end
	card:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", at[1], y)
end
local function build()
	card = CreateFrame("Frame", nil, UIParent)
	card.from, card.left = 0, 0
	card:SetSize(W, 60)
	card:SetFrameStrata("LOW")
	card:SetClampedToScreen(true)
	card:SetMovable(true)
	card:EnableMouseWheel(true)
	card:SetScript("OnMouseWheel", function(_, d)
		if d < 0 and card.left <= 0 or d > 0 and card.from == 0 then return end
		card.from = card.from - d
		draw()
	end)
	UI.Over(card, 20, .52)
	local top = CreateFrame("Frame", nil, card) -- to drag it by
	top:SetPoint("TOPLEFT") top:SetPoint("TOPRIGHT")
	top:SetHeight(TOP)
	top:EnableMouse(true)
	top:RegisterForDrag("LeftButton")
	top:SetScript("OnDragStart", function() card:StartMoving() end)
	top:SetScript("OnDragStop", function()
		card:StopMovingOrSizing()
		app.db.at = { card:GetRight() - UIParent:GetRight(), card:GetTop() - UIParent:GetTop() }
		place()
	end)
	local title = UI.Text(card, "Quests", { size = 16, weight = "bold", color = "white" })
	title:SetPoint("LEFT", card, "TOPLEFT", 16, -20)
	card.count = UI.Text(card, "", { size = 13, color = { .72, .76, .79 } })
	card.count:SetPoint("LEFT", title, "RIGHT", 8, 0)
	-- smaller, and away: it stays so, also after a /reload
	local function button(glyph, x, tip, fn)
		local b = CreateFrame("Button", nil, card)
		b:SetSize(26, 26)
		b:SetPoint("CENTER", card, "TOPRIGHT", x, -20)
		b:SetFrameLevel(top:GetFrameLevel() + 3)
		b.g = UI.Glyph(b, glyph, 14, { .8, .84, .87 })
		b.g:SetPoint("CENTER")
		b:SetScript("OnEnter", function(self)
			UI.Paint(b.g, "SetVertexColor", { .5, .88, 1 })
			if GameTooltip and GameTooltip.SetOwner then GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT") GameTooltip:SetText(tip()) GameTooltip:Show() end
		end)
		b:SetScript("OnLeave", function() UI.Paint(b.g, "SetVertexColor", { .8, .84, .87 }) if GameTooltip then GameTooltip:Hide() end end)
		b:SetScript("OnClick", fn)
		return b
	end
	card.shut = button("close", -20, function() return "Close. /hud brings it back" end, function() H.QuestView("closed") print("|cff8576ffGlass HUD|r Quests closed. |cffffd100/hud|r brings them back.") end)
	card.fold = button("up", -46, function() return H.QuestView() == "open" and "Make it small" or "Show the quests" end, function() H.QuestView(H.QuestView() == "open" and "small" or "open") end)
	card.more = UI.Text(card, "", { size = 11, color = { .8, .83, .85 }, justify = "CENTER", width = W - 32 })
	card.more:SetPoint("BOTTOM", card, "BOTTOM", 0, 10)
	away = CreateFrame("Frame")
	away:Hide()
	H.card = card
end
-- out of sight; in a fight only invisible, as nothing may be moved then
local hiding
function H.Hide()
	local game = rawget(_G, "ObjectiveTrackerFrame")
	if hiding or not game then return end
	hiding = true
	H.Fade("quests", game)
	if not InCombatLockdown() and game:GetParent() ~= away then
		card.parent = game:GetParent() or card.parent
		game:SetParent(away)
	end
	hiding = nil
end
H.Part({
	id = "quests", name = "Quests", about = "The ones you follow", glyph = "list",
	on = function()
		local game = rawget(_G, "ObjectiveTrackerFrame")
		if not game or not C_QuestLog or not C_QuestLog.GetQuestIDForQuestWatchIndex then return false end
		if not card then build() end
		card.parent = game:GetParent()
		local right, top = game:GetRight(), game:GetTop()
		local k = game:GetEffectiveScale() / UIParent:GetEffectiveScale()
		home = right and top and { right * k - UIParent:GetRight(), top * k - UIParent:GetTop() } or { -60, -260 }
		H.Hide()
		if not card.hooked then -- the game's own layout takes its list back at times
			card.hooked = true
			hooksecurefunc(game, "SetParent", function() if H.running.quests then H.Hide() end end)
			hooksecurefunc(game, "SetAlpha", function(_, a) if H.running.quests and H.Read(a) ~= 0 then H.Hide() end end)
		end
		place()
		H.starting = true
		for e in ("ZONE_CHANGED_NEW_AREA QUEST_LOG_UPDATE QUEST_WATCH_LIST_CHANGED QUEST_WATCH_UPDATE QUEST_ACCEPTED QUEST_REMOVED"):gmatch("%S+") do app:RegisterEvent(e, soon) end
		draw()
		H.starting = nil
	end,
	off = function()
		if not card then return end
		card:Hide()
		if card.parent then ObjectiveTrackerFrame:SetParent(card.parent) card.parent = nil end
	end,
	refresh = function() H.Hide() place() draw() end,
	peace = function() H.Hide() end,
})
