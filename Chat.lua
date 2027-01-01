-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The chat on glass, with a scroll of its own: smooth, and never half a line. The game's chat goes on underneath as it was, only unseen: its tabs,
-- channels, colors and what you type. We only show its lines. The combat log is one of the windows, with a bar of its filters on top; a raid
-- writes hundreds of lines a second into it, so they are taken together, ten times a second.
--   A window's lines: v.list = { { text, r, g, b, h = height, n = lines of it }, ... }, the newest last. v.at: how far it is scrolled up, in units;
--   v.to: where it is going. Some lines the game hides from addons in a fight ("secret"): they can be shown but not measured, so they hang on each other.
local _, H = ...
if H.old then return end
local app, UI = H.app, WoWMobile.UI
local BACK = { "Background", "TopLeftTexture", "TopRightTexture", "BottomLeftTexture", "BottomRightTexture", "LeftTexture", "RightTexture", "TopTexture", "BottomTexture" }
local TAB = { "Left", "Middle", "Right", "ActiveLeft", "ActiveMiddle", "ActiveRight" }
local MOST, GAP, SPACE, STEP = 250, 5, 2, 3 -- lines kept; between two messages; between the lines of one; lines for one turn of the wheel
local away, moved, panes, views, edits = CreateFrame("Frame"), {}, {}, {}, {}
away:Hide()
local function G(n) return rawget(_G, n) end

---------------------------------------------------------------------------
-- One window's lines
---------------------------------------------------------------------------
local function letters(v) -- ours, a little smaller than the game's: they are wider
	local file, size = v.chat:GetFont()
	size = H.Read(size)
	v.native = H.Read(file)
	v.size = math.max(11, math.min(18, math.floor((type(size) == "number" and size or 14) * .9 + .5)))
	v.file = H.Letters()
	v.line, v.one = v.size * 1.2 + SPACE, v.size * 1.2
	-- how high a line really is: the game rounds it to whole dots, in its own way for every size
	if v.ruler then
		v.ruler:SetFont(v.file, v.size, "")
		v.ruler:SetSpacing(SPACE)
		v.ruler.file, v.ruler.size = v.file, v.size
		v.ruler:SetWidth(0)
		v.ruler:SetText("Ag") local one = H.Try(v.ruler.GetStringHeight, v.ruler)
		v.ruler:SetText("Ag\nAg") local two = H.Try(v.ruler.GetStringHeight, v.ruler)
		if type(one) == "number" and type(two) == "number" and one > 4 and two > one then v.one, v.line = one, two - one end
	end
end
local function dress(v, fs, text)
	local file = v.file
	text = H.Read(text)
	if type(text) == "string" and v.native and text:find("[\228-\237]") then file = v.native end -- Chinese, Japanese and Korean aren't in ours
	if fs.file ~= file or fs.size ~= v.size then
		fs.file, fs.size = file, v.size
		fs:SetFont(file, v.size, "")
		fs:SetSpacing(SPACE)
	end
end
local function make(v)
	local fs = v.clip:CreateFontString(nil, "ARTWORK")
	fs:SetFont(v.file, v.size, "")
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("TOP") -- (its box is as high as its words, so for those it is all the same. But the game counts icons in a text from the top: from below they lie too high)
	fs:SetWordWrap(true)
	if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
	fs:SetShadowColor(0, 0, 0, .85)
	fs:SetShadowOffset(1, -1)
	return fs
end
local function measure(v, m)
	local fs = v.ruler
	dress(v, fs, m[1])
	fs:SetWidth(v.wide)
	fs:SetText(m[1])
	local h = H.Try(fs.GetStringHeight, fs)
	m.n = type(h) == "number" and h > 0 and math.max(1, math.floor((h - v.one) / v.line + 1.5)) or 1
	m.h = v.one + (m.n - 1) * v.line + GAP
end
local function soft(r, g, b) -- the game's plain yellow and green glare on glass
	r, g, b = H.Read(r), H.Read(g), H.Read(b)
	if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return 1, 1, 1 end
	return r + (1 - r) * .18, g + (1 - g) * .18, b + (1 - b) * .18
end
local function total(v) local t = 0 for _, m in ipairs(v.list) do t = t + m.h end return t end
local function top(v) return math.max(0, v.all - v.high) end -- as far up as it goes

local function draw(v)
	-- only whole lines: where the view ends above lies on the edge of one
	local y, edge, used, last = 0, 0, 0, nil
	local from, to = v.at, v.at + v.high
	for i = #v.list, 1, -1 do
		local m = v.list[i]
		if y >= to then break end
		if y + m.h > from then
			used = used + 1
			local fs = v.pool[used] or make(v)
			v.pool[used] = fs
			if fs.m ~= m or fs.stamp ~= v.stamp then
				fs.m, fs.stamp = m, v.stamp
				dress(v, fs, m[1])
				fs:SetWidth(v.wide)
				fs:SetText(m[1])
				fs:SetTextColor(soft(m[2], m[3], m[4]))
			end
			fs:ClearAllPoints()
			if last then fs:SetPoint("BOTTOMLEFT", last, "TOPLEFT", 0, GAP) else fs:SetPoint("BOTTOMLEFT", v.clip, "BOTTOMLEFT", 0, y - from) end
			fs:Show()
			last = fs
			for k = 1, m.n do
				local up = y + v.one + (k - 1) * v.line
				if up <= to + 1 then edge = math.max(edge, up) end
			end
		end
		y = y + m.h
	end
	for i = used + 1, #v.pool do v.pool[i]:Hide() v.pool[i].m = nil end
	v.clip:SetHeight(math.max(1, math.min(v.high, edge - from - 1))) -- (above its letters a line has some room, and the tails of the line before hang into it)
	-- where in all of it this is
	local reach = top(v)
	if v.at > .5 and reach > 0 then
		local high = math.max(18, v.high * v.high / v.all)
		v.thumb:SetHeight(high)
		v.thumb:SetPoint("BOTTOMRIGHT", v, "BOTTOMRIGHT", 5, (v.low or 4) + v.at / reach * (v.high - high))
		v.thumb:Show()
	else v.thumb:Hide() end
	v.down:SetShown(v.to > .5)
	v.down.t:SetText(v.new > 0 and (v.new > 99 and "99+" or v.new) .. " new" or "")
	v.down:SetWidth(v.new > 0 and v.down.t:GetStringWidth() + 34 or 24)
end
local function glide(v, dt)
	local d = v.to - v.at
	if math.abs(d) < .4 then
		v.at = v.to
		v:SetScript("OnUpdate", nil)
	else v.at = v.at + d * math.min(1, dt * 14) end
	draw(v)
end
local function go(v, to)
	v.to = math.max(0, math.min(top(v), to))
	if v.to == 0 then v.new = 0 end
	v:SetScript("OnUpdate", glide)
end
-- the edge of a line nearest to a place, so that it always comes to rest on one
local function edgeAt(v, want)
	local y = 0
	for i = #v.list, 1, -1 do
		local m = v.list[i]
		if y + m.h > want then return y + math.min(m.n, math.floor((want - y) / v.line + .5)) * v.line end
		y = y + m.h
	end
	return y
end
local function wheel(v, d)
	if IsShiftKeyDown and IsShiftKeyDown() then return go(v, d > 0 and 1e9 or 0) end
	local step = IsControlKeyDown and IsControlKeyDown() and v.high * .85 or STEP * v.line
	local want = v.to + d * step
	go(v, want <= v.line * .5 and 0 or edgeAt(v, want))
end

local function add(v, text, r, g, b)
	local m = { text, r, g, b }
	measure(v, m)
	v.list[#v.list + 1] = m
	v.all = v.all + m.h
	if #v.list > MOST then v.all = v.all - table.remove(v.list, 1).h end
	return m
end
local function fill(v) -- all of what the game's window has
	for i = #v.list, 1, -1 do v.list[i] = nil end
	v.all, v.at, v.to, v.new = 0, 0, 0, 0
	local n = H.Try(v.chat.GetNumMessages, v.chat) or 0
	for i = math.max(1, n - MOST + 1), n do
		local ok, text, r, g, b = pcall(v.chat.GetMessageInfo, v.chat, i)
		if ok and H.Has(text) then add(v, text, r, g, b) end
	end
	draw(v)
end
local function size(v)
	local w, h = H.Read(v.chat:GetWidth()), H.Read(v.chat:GetHeight())
	if type(w) ~= "number" or type(h) ~= "number" or w < 20 or h < 20 then return end
	h = h - (v.low or 4)
	if v.wide == w - 6 and v.high == h then return end
	v.wide, v.high = w - 6, h
	v.clip:SetPoint("BOTTOMLEFT", v, "BOTTOMLEFT", 0, v.low or 4)
	v.down:SetPoint("BOTTOMRIGHT", v, "BOTTOMRIGHT", -2, 2 + (v.low or 4))
	v.stamp = v.stamp + 1
	v.clip:SetWidth(w)
	for _, m in ipairs(v.list) do measure(v, m) end
	v.all = total(v)
	v.at, v.to = 0, 0
	draw(v)
end
local function many(v) -- the combat log: all that came since the last look
	v.soon = nil
	local n, all = v.more or 0, H.Try(v.chat.GetNumMessages, v.chat) or 0
	v.more = 0
	if not v.on or n == 0 then return end
	if not v:IsVisible() or n >= MOST or n >= all then v.stale = not v:IsVisible() or nil if not v.stale then fill(v) end return end
	local high = 0
	for i = all - n + 1, all do
		local ok, text, r, g, b = pcall(v.chat.GetMessageInfo, v.chat, i)
		if ok and H.Has(text) then high = high + add(v, text, r, g, b).h end
	end
	if v.to > .5 then
		v.to = math.min(top(v), v.to + high)
		v.at, v.new = v.to, v.new + n
		draw(v)
	else v.at, v.to, v.new = 0, 0, 0 draw(v) end -- (no gliding: it would never come to rest)
end
local function came(v) -- the game's window has a new line
	if not v.on then return end
	if v.log then
		v.more = (v.more or 0) + 1
		if not v.soon then v.soon = true app:After(.1, function() many(v) end) end
		return
	end
	local n = H.Try(v.chat.GetNumMessages, v.chat) or 0
	local ok, text, r, g, b = pcall(v.chat.GetMessageInfo, v.chat, n)
	if not ok or not H.Has(text) then return end
	local m = add(v, text, r, g, b)
	v.at = v.at + m.h -- what is on the screen stays there...
	if v.to > .5 then
		v.to = math.min(top(v), v.to + m.h)
		v.at = math.min(top(v), v.at)
		v.new = v.new + 1
		draw(v)
	else go(v, 0) end -- ...or glides up to make room
end
local function view(chat)
	local v = CreateFrame("Frame", nil, chat)
	v.log = chat == G("ChatFrame2")
	v.chat, v.list, v.pool, v.stamp, v.all, v.at, v.to, v.new = chat, {}, {}, 0, 0, 0, 0, 0
	v.wide, v.high = 100, 100
	v:SetAllPoints(chat)
	v:SetFrameLevel(chat:GetFrameLevel() + 6)
	v:EnableMouse(true)
	v:EnableMouseWheel(true)
	v:SetScript("OnMouseWheel", wheel)
	v.clip = CreateFrame("Frame", nil, v)
	v.clip:SetPoint("BOTTOMLEFT", v, "BOTTOMLEFT", 0, 0)
	v.clip:SetClipsChildren(true)
	-- names, items and quests in the lines can be clicked, as before
	if v.clip.SetHyperlinksEnabled then
		v.clip:EnableMouse(true)
		v.clip:SetHyperlinksEnabled(true)
		v.clip:SetScript("OnHyperlinkClick", function(_, link, text, button) if SetItemRef then SetItemRef(link, text, button, chat) end end)
	end
	letters(v)
	v.ruler = make(v)
	v.ruler:Hide()
	letters(v)
	v.thumb = CreateFrame("Frame", nil, v)
	v.thumb:SetWidth(3)
	UI.Box(v.thumb, 1.5, { 1, 1, 1 }, .45)
	v.down = CreateFrame("Button", nil, v) -- back to the newest
	v.down:SetSize(24, 24)
	v.down:SetPoint("BOTTOMRIGHT", v, "BOTTOMRIGHT", -2, 2)
	v.down:SetFrameLevel(v:GetFrameLevel() + 6)
	UI.Over(v.down, 12, .86, "small")
	v.down.g = UI.Glyph(v.down, "down", 14, "white")
	v.down.g:SetPoint("RIGHT", v.down, "RIGHT", -5, -1)
	v.down.t = UI.Text(v.down, "", { size = 11, weight = "medium", color = { .5, .88, 1 }, justify = "RIGHT" })
	v.down.t:SetPoint("RIGHT", v.down.g, "LEFT", -4, 1)
	v.down:SetScript("OnClick", function() go(v, 0) end)
	v:SetScript("OnSizeChanged", function() if v.on then size(v) end end)
	v:SetScript("OnShow", function() if v.on and v.stale then v.stale = nil fill(v) end end)
	hooksecurefunc(chat, "AddMessage", function() came(v) end)
	for _, k in ipairs({ "Clear", "RemoveMessagesByPredicate", "TransformMessages", "BackFillMessage" }) do
		if type(chat[k]) == "function" then hooksecurefunc(chat, k, function()
			if v.on and not v.due then v.due = true app:After(.1, function() v.due, v.more = nil, 0 if v.on then fill(v) end end) end
		end) end
	end
	for _, k in ipairs({ "SetFont", "SetFontObject" }) do
		if type(chat[k]) == "function" then hooksecurefunc(chat, k, function() if v.on then letters(v) v.wide = 0 size(v) end end) end
	end
	views[chat] = v
	return v
end
H.views = views

---------------------------------------------------------------------------
-- What is around it
---------------------------------------------------------------------------
local places = {} -- where the boxes to type in were
local function room(v, on) -- the lines go up while you type below them
	v.low = on and 32 or 4
	v.wide = 0
	size(v)
end
local function put(t, f) if t and t.SetParent and not moved[t] then moved[t] = f t:SetParent(away) end end
local function side() -- the small buttons beside it
	for _, d in ipairs({ { "ChatFrameChannelButton", "sound" }, { "ChatFrameMenuButton", "chat" }, { "QuickJoinToastButton", "person", 0, 5 } }) do
		local b = G(d[1])
		if b and b.GetFrameLevel then
			H.Bare("chat", b)
			local n = b.FriendCount
			local p = H.Drop("chat", b, d[2], 22, d[3], n and 4 or 0)
			if type(n) == "table" and n.GetFont then
				H.Font("chat", n, "OUTLINE", 10)
				if p then p:SetFrameLevel(math.max(0, b:GetFrameLevel() - 1)) end
			end
		end
	end
end
-- The words of the tabs are ours, as the game cuts them to the width of its own letters. They stay readable when the game lets the tabs grow faint
local words = {}
local function tabWord(tab, t)
	if type(t) ~= "table" or not t.GetText then return end
	if not words[tab] then
		local f = CreateFrame("Frame", nil, tab)
		f:SetAllPoints(tab)
		if f.SetIgnoreParentAlpha then f:SetIgnoreParentAlpha(true) end
		f.t = UI.Text(f, "", { size = 12, weight = "medium", color = "white" })
		f.t:SetPoint("LEFT", t, "LEFT", 0, 0)
		f.t:SetShadowColor(0, 0, 0, .8)
		f.t:SetShadowOffset(1, -1)
		words[tab] = f
	end
	H.Fade("chat", t)
	local name = H.Read(t:GetText())
	words[tab].t:SetText(name or "")
	words[tab]:Show()
	local i = tab.GetID and H.Try(tab.GetID, tab)
	local f = i and G("ChatFrame" .. i)
	words[tab].t:SetAlpha(f and f:IsShown() and 1 or .55)
end
-- The filters of the combat log: on the glass of its window, in our letters. The game makes their buttons as it needs them
local filters, ours
local function bar() return G("CombatLogQuickButtonFrame_Custom") end
local function buttons(f) local i = 1 while G("CombatLogQuickButtonFrameButton" .. i) do f(G("CombatLogQuickButtonFrameButton" .. i)) i = i + 1 end end
local function filterBar()
	local q = bar()
	if not q or not CreateFont then return end
	if not filters then
		filters, ours = {}, {}
		for k, a in pairs({ off = .55, on = 1 }) do
			local f = CreateFont("WoWMobileHUDFilter" .. k)
			f:SetFont(H.Letters(), 12, "")
			f:SetTextColor(1, 1, 1, a)
			f:SetShadowColor(0, 0, 0, .8)
			f:SetShadowOffset(1, -1)
			filters[k] = f
		end
	end
	if q.SetIgnoreParentAlpha then q:SetIgnoreParentAlpha(true) end -- it hangs on the tab, and that grows faint
	H.Fade("chat", G("CombatLogQuickButtonFrame_CustomTexture"))
	H.Fade("chat", G("CombatLogQuickButtonFrame_CustomProgressBar"))
	buttons(function(b)
		if ours[b] then return end
		ours[b] = true
		b:SetNormalFontObject(filters.off)
		b:SetHighlightFontObject(filters.on)
		local w = b.GetTextWidth and H.Read(b:GetTextWidth())
		if type(w) == "number" and w > 0 then b:SetWidth(w + 13) end
	end)
	local more = G("CombatLogQuickButtonFrame_CustomAdditionalFilterButton")
	if more and more.CreateTexture then H.Bare("chat", more) H.Drop("chat", more, "down", 18) end
end
local function filtersBack()
	local q = bar()
	if not q or not filters then return end
	if q.SetIgnoreParentAlpha then q:SetIgnoreParentAlpha(false) end
	buttons(function(b) if ours[b] then ours[b] = nil b:SetNormalFontObject(G("GameFontDisable")) b:SetHighlightFontObject(G("GameFontHighlight")) end end)
end
-- all windows: the game's ten, and those it opens for a whisper
local function windows()
	local l, had = {}, {}
	for i = 1, G("NUM_CHAT_WINDOWS") or 10 do l[i] = "ChatFrame" .. i had[l[i]] = true end
	for _, n in pairs(type(G("CHAT_FRAMES")) == "table" and G("CHAT_FRAMES") or {}) do if type(n) == "string" and not had[n] then l[#l + 1] = n had[n] = true end end
	return l
end
local function around(f, p) -- the glass of a window. The combat log's goes up around its filters, and so is as high as the others
	local q = f == G("ChatFrame2") and bar()
	local high = q and H.Read(q:GetHeight())
	high = type(high) == "number" and high or 0
	if p.up == high then return end
	p.up = high
	p:SetPoint("TOPLEFT", f, "TOPLEFT", -8, 7 + high)
end
local function draws()
	for _, n in ipairs(windows()) do
		local f = G(n)
		if f and f.GetObjectType then
			if not panes[f] then
				local p = CreateFrame("Frame", nil, f)
				p:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 14, -3)
				p:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
				UI.Over(p, 18, .5)
				panes[f] = p
			end
			around(f, panes[f])
			panes[f]:Show()
			-- the game fades its own background in and out as the mouse comes and goes, so it is moved away instead of made invisible
			for _, k in ipairs(BACK) do put(G(n .. k), f) end
			if f.GetMessageInfo and f.GetNumMessages and f.FontStringContainer and hooksecurefunc then
				local v = views[f] or view(f)
				if not v.on then
					v.on = true
					H.Fade("chat", f.FontStringContainer)
					put(f.ScrollBar, f) put(f.ScrollToBottomButton, f)
					v:Show()
					size(v)
					fill(v)
				end
			end
			local e = G(n .. "EditBox")
			if e then
				if not edits[e] then
					local p = CreateFrame("Frame", nil, e)
					p:SetPoint("TOPLEFT", e, "TOPLEFT", 2, -2)
					p:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", -2, 2)
					p:SetFrameLevel(math.max(0, e:GetFrameLevel() - 1))
					UI.Over(p, 12, .8, "small")
					p:Hide()
					edits[e] = p
					if e.HookScript then -- only while you type: an empty box lies there all the time otherwise
						e:HookScript("OnEditFocusGained", function() e:EnableMouse(true) p:SetShown(H.running.chat and true or false) if views[f] and H.running.chat then room(views[f], true) end end)
						e:HookScript("OnEditFocusLost", function() if H.running.chat then e:EnableMouse(false) end p:Hide() if views[f] then room(views[f], false) end end)
					end
				end
				if not places[e] then
					places[e] = {}
					for k = 1, e:GetNumPoints() do places[e][k] = { e:GetPoint(k) } end
				end
				-- it lies unseen over the newest lines while nobody types: a click there is for an item or a name in them, not for it
				if e.EnableMouse then e:EnableMouse(e.HasFocus and H.Try(e.HasFocus, e) or false) end
				e:ClearAllPoints()
				e:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", -6, -4)
				e:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 12, -4)
				e:SetFrameLevel(f:GetFrameLevel() + 14)
				for _, k in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do H.Fade("chat", G(n .. "EditBox" .. k)) end
			end
			local tab = G(n .. "Tab")
			if tab then
				for _, k in ipairs(TAB) do H.Blank("chat", tab, tab[k] or G(n .. "Tab" .. k)) end
				tabWord(tab, tab.Text or G(n .. "TabText"))
			end
		end
	end
	filterBar()
	side()
end
H.Part({
	id = "chat", name = "Chat", about = "On glass, with a smooth scroll", glyph = "chat",
	on = function()
		if not G("ChatFrame1") then return false end
		draws()
		if H.tabsKept == app.epoch then return end
		H.tabsKept = app.epoch
		app:Every(.5, function() -- which tab is open, and what they are called
			if not H.running.chat then return end
			local new = bar() and not filters
			for _, n in ipairs(windows()) do
				local f, tab = G(n), G(n .. "Tab")
				if f and f.GetObjectType and not panes[f] then new = true end
				if tab and words[tab] and tab:IsVisible() then tabWord(tab, tab.Text or G(n .. "TabText")) end
			end
			if new then draws() elseif bar() and panes[G("ChatFrame2")] then filterBar() around(G("ChatFrame2"), panes[G("ChatFrame2")]) end
		end)
	end,
	off = function()
		for _, v in pairs(views) do v.on = nil v:Hide() v:SetScript("OnUpdate", nil) end
		for t, f in pairs(moved) do t:SetParent(f) end
		moved = {}
		for e, l in pairs(places) do if e.EnableMouse then e:EnableMouse(true) end if #l > 0 then e:ClearAllPoints() for _, p in ipairs(l) do e:SetPoint(unpack(p)) end end end
		places = {}
		for _, l in ipairs({ panes, edits, words }) do for _, p in pairs(l) do p:Hide() end end
		filtersBack()
		H.NoDrops("chat")
		H.Unglass("chat")
	end,
	refresh = draws,
	anew = function() for _, v in pairs(views) do if v.on then letters(v) v.stamp = v.stamp + 1 for _, m in ipairs(v.list) do measure(v, m) end v.all = total(v) for _, fs in ipairs(v.pool) do fs:SetText("") end draw(v) end end end,
})
