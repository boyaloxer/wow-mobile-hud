-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Glass HUD: the game screen in the look of the phone. The game's own frames stay where they are and keep working: their clicks, debuffs, cast
-- bars and places in Edit Mode. Only their artwork is made invisible, and ours lies over it. So everything can be turned off again at once.
--   Glass.lua: a game icon under glass. Units.lua: your frame and your target's. Map.lua: the minimap. Quests.lua: the quests you follow.
--   Bars.lua: the action bars, the menu and the bag buttons. Bags.lua: the bags themselves. Buffs.lua. Chat.lua: with a scroll of its own. Damage.lua: the windows of Details.
--   Tracker.lua: your abilities by the middle of the screen.
local _, H = ...
if not WoWMobile:Supports(7) then H.old = true return print("Glass HUD needs a newer WoW Mobile. Update that one too.") end
local UI, AT = WoWMobile.UI, "Interface\\AddOns\\WoWMobile_HUD\\"
H.parts, H.running = {}, {}

-- Our pictures, read while the loading screen is up. The game reads a picture in the background and shows nothing until it has it: without this the
-- glass would come a moment after the world does.
H.early = {}
do
	local host, MEDIA = CreateFrame("Frame"), "Interface\\AddOns\\WoWMobile\\Media\\"
	local _, high = (rawget(_G, "GetPhysicalScreenSize") or function() end)()
	local s = (tonumber(high) or 1080) < 1764 and "_s" or "" -- the size the phone takes on a screen like this one
	host:Hide()
	for _, f in ipairs({ MEDIA .. "circle", MEDIA .. "round" .. s, MEDIA .. "glyphs" .. s, MEDIA .. "glass\\tile_mask", MEDIA .. "glass\\icon", MEDIA .. "glass\\shade_card", MEDIA .. "glass\\shade_small",
		MEDIA .. "glass\\card" .. s, MEDIA .. "glass\\round" .. s, MEDIA .. "glass\\small" .. s, AT .. "bar", AT .. "bar_thin", AT .. "glow", AT .. "ring", AT .. "row", AT .. "gem", AT .. "socket", AT .. "flare", AT .. "wide", AT .. "hairline", AT .. "halo" }) do
		local t = host:CreateTexture()
		if t.SetBlockingLoadsRequested then t:SetBlockingLoadsRequested(true) end -- wait for it
		t:SetTexture(f)
		H.early[f] = t
	end
end

-- A value the game hides from addons is nothing to us. Bars and texts may be given it all the same.
function H.Read(v)
	local hidden = rawget(_G, "issecretvalue")
	if hidden and hidden(v) then return nil end
	return v
end
-- is there anything? A hidden value can't even be compared with nil
function H.Has(v)
	local hidden = rawget(_G, "issecretvalue")
	return hidden and hidden(v) or v ~= nil
end
function H.Try(f, ...)
	if not f then return nil end
	local ok, v = pcall(f, ...)
	if ok then return H.Read(v) end
end
-- makes a piece of the game's artwork invisible, and remembers it
local gone = {}
function H.Fade(part, f)
	if not f or not f.SetAlpha then return end
	gone[part] = gone[part] or {}
	if gone[part][f] == nil then gone[part][f] = f:GetAlpha() or 1 end
	f:SetAlpha(0)
end
local function back(part)
	for f, a in pairs(gone[part] or {}) do f:SetAlpha(a) end
	gone[part] = nil
end

-- After the loading screen the game goes on building for a moment: the layout of Edit Mode arrives, bars go to their places, some of its artwork is
-- shown anew. Until that is done the whole interface waits unseen, half a second or so, and then comes up at once in glass. Never in a fight, never
-- longer than a second.
local function curtain(done)
	if H.Try(rawget(_G, "UnitAffectingCombat"), "player") then return end
	local f, t, from, laid, up = CreateFrame("Frame"), 0, nil, nil, nil
	UIParent:SetAlpha(0)
	for _, e in ipairs({ "LOADING_SCREEN_DISABLED", "EDIT_MODE_LAYOUTS_UPDATED", "PLAYER_REGEN_DISABLED" }) do pcall(f.RegisterEvent, f, e) end
	local function open()
		UIParent:SetAlpha(1)
		f:UnregisterAllEvents()
		f:SetScript("OnUpdate", nil)
		f:SetScript("OnEvent", nil)
	end
	f:SetScript("OnEvent", function(_, e)
		if e == "PLAYER_REGEN_DISABLED" then open() elseif e == "LOADING_SCREEN_DISABLED" then from = from or t else laid = t end
	end)
	f:SetScript("OnUpdate", function(_, dt)
		t = t + math.min(dt, .1)
		if t > 4 then return open() end -- (whatever may have happened)
		if not up then
			local since = from and t - from or t - .7
			if since < .3 or laid and t - laid < .15 and since < 1 then return end
			up = t
			pcall(done, since, laid and from and laid - from)
		end
		local k = (t - up) / .18
		if k >= 1 then return open() end
		UIParent:SetAlpha(k)
	end)
	H.curtain = f
end
-- what of the game's artwork has come back by itself
local function returned()
	local o = {}
	for part, l in pairs(gone) do for f in pairs(l) do
		if (H.Read(f:GetAlpha()) or 0) > .01 and #o < 12 then o[#o + 1] = part .. ":" .. tostring(H.Try(f.GetDebugName, f) or "?") end
	end end
	return table.concat(o, " ")
end

-- a part: { id, name, about, glyph, on = function() -> false when this game hasn't got what it needs, off = function() }
function H.Part(p) H.parts[#H.parts + 1], H.parts[p.id] = p, p end
local app
local function wanted(p) return app.db[p.id] ~= false end
-- the game lets nobody touch its frames in a fight: what was switched then happens after it
function H.Apply()
	if InCombatLockdown() then return end
	for _, p in ipairs(H.parts) do
		if wanted(p) and not H.running[p.id] then
			local ok, r = pcall(p.on)
			H.running[p.id] = ok and r ~= false or nil
			p.missing = not H.running[p.id]
			if not H.running[p.id] then back(p.id) pcall(p.off) end
			if not ok then app.db.fault = p.id .. ": " .. tostring(r) end
		elseif not wanted(p) and H.running[p.id] then
			H.running[p.id] = nil
			p.off()
			back(p.id)
		end
	end
end

-- How the game's own frames are built in this version of it: their names, sizes and pictures, no texts. Written down once per version of this
-- addon, for whoever fits the glass to them. It stays in WTF/Account/.../SavedVariables/WoWMobile.lua.
local ROOTS = { "MicroMenuContainer", "QuickJoinToastButton", "ChatFrameMenuButton", "ChatFrameChannelButton", "BagsBar", "MainStatusTrackingBarContainer", "BuffFrame", "ChatFrame1", "ChatFrame1Tab", "ChatFrame1EditBox", "TargetFrame", "ObjectiveTrackerFrame", "ActionButton1", "MainMenuBarBackpackButton", "MinimapCluster" }
local function look()
	local o, seen = {}, {}
	local function say(depth, key, f)
		if #o >= 900 or key == "Selection" or type(f) ~= "table" or seen[f] or type(rawget(f, 0)) ~= "userdata" and not f.GetObjectType then return end
		seen[f] = true
		local kind = H.Try(f.GetObjectType, f) or "?"
		if kind == "FontString" or f.IsForbidden and H.Try(f.IsForbidden, f) then return end
		local pic = kind == "Texture" and H.Try(f.GetAtlas, f) or kind == "Texture" and H.Try(f.GetTexture, f) or ""
		if type(pic) == "number" and pic < 0 then return end -- one of an addon's
		local w, h = H.Try(f.GetWidth, f), H.Try(f.GetHeight, f)
		o[#o + 1] = ("%s%s %s %sx%s%s %s"):format(("."):rep(depth), key, kind, w and math.floor(w + .5) or "?", h and math.floor(h + .5) or "?", H.Try(f.IsShown, f) and "" or " hidden", tostring(pic))
		if depth >= 4 or not f.GetChildren then return end
		local names = {}
		for k, v in pairs(f) do if type(k) == "string" and type(v) == "table" then names[v] = k end end
		for _, get in ipairs({ "GetRegions", "GetChildren" }) do
			local ok = { pcall(f[get], f) }
			for i = 2, ok[1] and #ok or 1 do say(depth + 1, names[ok[i]] or H.Try(ok[i].GetName, ok[i]) or "-", ok[i]) end
		end
	end
	for _, n in ipairs(ROOTS) do say(0, n, rawget(_G, n)) end
	return o
end

app = WoWMobile:RegisterApp({
	id = "hud", name = "Glass HUD", icon = AT .. "icon", mark = AT .. "mark", marks = true, color = { .13, .43, .5 }, version = "0.29", author = "boyaloxer", tablet = true, early = true,
	onInit = function(app)
		app.db.fault = nil
		app:RegisterEvent("PLAYER_REGEN_ENABLED", function() H.Apply() H.Boss() for _, p in ipairs(H.parts) do if H.running[p.id] and p.peace then p.peace() end end end)
		-- All of it is put in place while the loading screen still covers the world: nobody is to see the game's frames first. Some of what it
		-- needs comes a moment later, though: names, the places of Edit Mode, the windows of Details, and texts written while a font was still
		-- loading stay empty. So it is gone over again, often in the first second.
		local began, note = GetTime(), {} -- how the start went, for whoever looks into it: see say()
		app.db.start = note
		local function pass()
			local again = returned()
			if again ~= "" and #note < 20 then note[#note + 1] = ("%.2f came back: %s"):format(GetTime() - began, again) end
			H.Apply()
			UI.Rewrite()
			for _, p in ipairs(H.parts) do if H.running[p.id] then if p.anew then p.anew() end if not InCombatLockdown() then p.refresh() end end end
		end
		-- seconds since the interface was there, parts in place, pictures still missing
		local function say(what)
			local parts, wait = 0, 0
			for _ in pairs(H.running) do parts = parts + 1 end
			for _, t in pairs(H.early) do if t.IsObjectLoaded and not H.Try(t.IsObjectLoaded, t) then wait = wait + 1 end end
			note[#note + 1] = ("%s %.2f: %d of %d parts, %d pictures missing%s"):format(what, GetTime() - began, parts, #H.parts, wait, InCombatLockdown() and ", in a fight" or "")
		end
		curtain(function(since, laid)
			pass()
			note[#note + 1] = ("shown %.2f after the loading screen, layout %s"):format(since, laid and ("%.2f after it"):format(laid) or "before it")
		end)
		-- the interface loaded anew in the middle of a fight: now is the only moment the game lets us
		if H.Try(UnitAffectingCombat, "player") then pass() say("login") end
		app:RegisterEvent("LOADING_SCREEN_DISABLED", function() say("seen") pass() end) -- the last moment before anybody sees it
		app:RegisterEvent("PLAYER_ENTERING_WORLD", function(login, reload)
			local clock = rawget(_G, "debugprofilestop")
			local from = clock and clock()
			pass()
			if from and (login or reload) then app.db.took = math.floor(clock() - from + .5) end -- thousandths of a second
			if login or reload then say("world") end
			for _, sec in ipairs({ 0, .1, .25, .5, 1 }) do app:After(sec, pass) end
		end)
		if app.db.lookAt ~= app.version then app:After(8, function() if not InCombatLockdown() then app.db.look, app.db.lookAt = look(), app.version end end) end
		for _, sec in ipairs({ 0, 1, 2.5, 6, 12 }) do app:After(sec, pass) end
		app:After(4, function() H.Boss() end) -- (it has read its own settings by then)
	end,
	onStop = function()
		for _, p in ipairs(H.parts) do if H.running[p.id] then H.running[p.id] = nil p.off() back(p.id) end end
	end,
})
H.app = app

---------------------------------------------------------------------------
-- A place for everything: a layout of Edit Mode of our own, beside those you have. It begins as a copy of the one you use, so all we don't name stays
-- as it is. Rows of twelve in the middle, you and your target on either side of the tracker, chat to the left, bags and menu to the right.
---------------------------------------------------------------------------
local MINE, WIDE, REV = "WoW Mobile", 1700, 5 -- REV: when the places below change
local function layout()
	local S, B, A = Enum.EditModeSystem, Enum.EditModeActionBarSystemIndices, Enum.EditModeActionBarSetting
	local U, F, C = Enum.EditModeUnitFrameSystemIndices, Enum.EditModeAuraFrameSetting, Enum.EditModeChatFrameSetting
	local row = { [A.Orientation] = 0, [A.NumRows] = 1, [A.NumIcons] = 12 }
	-- (the glass of all of them ends six dots over the lower edge of the screen)
	return { -- what, which of them, its corner, the corner of the screen, how far from that, settings, and what else than the screen it hangs on
		{ S.ActionBar, B.MainBar, "BOTTOM", "BOTTOM", 0, 29, row }, { S.ActionBar, B.Bar2, "BOTTOM", "BOTTOM", 0, 76, row }, { S.ActionBar, B.Bar3, "BOTTOM", "BOTTOM", 0, 123, row },
		{ S.ActionBar, B.RightBar1, "BOTTOMLEFT", "BOTTOMRIGHT", 60, 0, { [A.Orientation] = 0, [A.NumRows] = 3, [A.NumIcons] = 12 }, "MainActionBar" }, -- a block of four by three: it hangs on the main bar, so its rows are level with those in the middle
		{ S.ActionBar, B.StanceBar, "BOTTOMLEFT", "BOTTOM", 341, 180 }, { S.ActionBar, B.PossessActionBar, "BOTTOMLEFT", "BOTTOM", 341, 180 }, { S.ActionBar, B.PetActionBar, "BOTTOMLEFT", "BOTTOM", 341, 218 },
		{ S.StatusTrackingBar, 1, "BOTTOM", "BOTTOM", 0, 11, { [Enum.EditModeStatusTrackingBarSetting.Size] = 0 } }, { S.StatusTrackingBar, 2, "BOTTOM", "BOTTOM", 0, 171, { [Enum.EditModeStatusTrackingBarSetting.Size] = 0 } }, -- (half as wide)
		{ S.CastBar, nil, "BOTTOM", "BOTTOM", 0, 206, { [Enum.EditModeCastBarSetting.LockToPlayerFrame] = 0 } },
		{ S.UnitFrame, U.Player, "BOTTOM", "BOTTOM", -285, 288 }, { S.UnitFrame, U.Target, "BOTTOM", "BOTTOM", 285, 288 },
		{ S.AuraFrame, Enum.EditModeAuraFrameSystemIndices.DebuffFrame, "BOTTOMLEFT", "BOTTOM", -380, 383, { [F.Orientation] = 0, [F.IconWrap] = 1, [F.IconDirection] = 1 } }, -- over you, from the left
		{ S.ChatFrame, nil, "BOTTOMLEFT", "BOTTOMLEFT", 35, 9, { [C.WidthHundreds] = 4, [C.WidthTensAndOnes] = 30, [C.HeightHundreds] = 1, [C.HeightTensAndOnes] = 50 } },
		{ S.MicroMenu, nil, "BOTTOMRIGHT", "BOTTOMRIGHT", -21, 64 }, { S.Bags, nil, "BOTTOMRIGHT", "BOTTOMRIGHT", -15, 11 },
		{ S.Minimap, nil, "TOPRIGHT", "TOPRIGHT", 0, 0 }, -- as large as you have it
		{ S.LossOfControl, nil, "CENTER", "CENTER", 0, 190 }, -- stunned, silenced: over your head, not on you
		{ S.HudTooltip, nil, "BOTTOMRIGHT", "BOTTOMRIGHT", -9, 317 },
	}
end
local function change(systems)
	for _, w in ipairs(layout()) do
		for _, s in ipairs(systems) do
			if s.system == w[1] and s.systemIndex == w[2] then
				s.isInDefaultPosition, s.anchorInfo2 = false, nil
				s.anchorInfo = { point = w[3], relativeTo = w[8] and rawget(_G, w[8]) and w[8] or "UIParent", relativePoint = w[4], offsetX = w[5], offsetY = w[6] }
				for _, o in ipairs(s.settings) do if w[7] and w[7][o.setting] then o.value = w[7][o.setting] end end
			end
		end
	end
end
-- all layouts as the game's own Edit Mode counts them: the ones that come with the game first
local function layouts()
	local info = C_EditMode.GetLayouts()
	local all = EditModePresetLayoutManager:GetCopyOfPresetLayouts()
	local own = #all
	for _, l in ipairs(info.layouts) do all[#all + 1] = l end
	info.layouts = all
	return info, own
end
local function named(info, name) for i, l in ipairs(info.layouts) do if l.layoutName == name and l.layoutType ~= Enum.EditModeLayoutType.Preset then return i end end end
-- the first window of the addon Details lies where the bags go now
local function details(x, y)
	local f = rawget(_G, "DetailsBaseFrame1")
	local i = f and f.instance
	if not i or not i.SaveMainWindowPosition then return end
	local k = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
	local was = { f:GetLeft() * k, f:GetBottom() * k }
	f:ClearAllPoints()
	f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", (x or UIParent:GetWidth() - 14 - f:GetWidth() * k) / k, y / k)
	pcall(i.SaveMainWindowPosition, i)
	return was
end
-- then it gets as wide as the glass around the menu and the bags under it. Once: how you make it later, it stays
local function even()
	local b, f, bag = app.db.before, rawget(_G, "DetailsBaseFrame1"), rawget(_G, "MainMenuBarBackpackButton")
	if not b or b.even or not H.running.bars or not H.running.damage or InCombatLockdown() then return end
	local i, x = f and f:IsVisible() and f.instance, bag and bag:IsVisible() and H.Read(bag:GetLeft())
	if not i or not i.SaveMainWindowPosition or not x then return end
	local base = UIParent:GetEffectiveScale()
	x = (x + bag:GetWidth() / 2) * bag:GetEffectiveScale() / base
	for _, p in ipairs(H.panes.bars or {}) do
		if p:IsShown() and p:GetLeft() < x and p:GetRight() > x and p:GetBottom() < 60 then
			local k = f:GetEffectiveScale() / base
			local w = p:GetWidth() - 8 -- (its glass reaches four dots beyond it on each side)
			local was, bottom = f:GetWidth() * k, f:GetBottom() * k
			if math.abs(f:GetRight() * k + 4 - p:GetRight()) < 40 and math.abs(was - w) < 80 and bottom > p:GetTop() then
				b.even, b.wide = true, b.wide or was / k
				f:ClearAllPoints()
				f:SetWidth(w / k)
				f:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", (p:GetLeft() + 4) / k, bottom / k)
				pcall(i.SaveMainWindowPosition, i)
				if i.InstanceRefreshRows then pcall(i.InstanceRefreshRows, i) end
			end
			return
		end
	end
end
-- The addon DBM counts down to what a boss does next in large bars, by itself right where the tracker is. They go above your target, with its own
-- settings, and its lists above you. Only what lies over the middle is moved, and only once: where you put it later, it stays
local BOSS = { { "bars", "Huge", "Timer", 390, 60 }, { "small", "", "Timer", -385, -260 }, { "list", "InfoFrame", "", -350, 130 }, { "range", "RangeFrame", "", -350, -10 }, { "radar", "RangeFrameRadar", "", -350, -10 } }
local function boss(back)
	local bars, core = rawget(_G, "DBT"), rawget(_G, "DBM")
	bars, core = type(bars) == "table" and bars.Rearrange and bars.Options, type(core) == "table" and core.Options
	if not bars or not core or InCombatLockdown() then return end
	local kept = app.db.before.dbm or {}
	for _, b in ipairs(BOSS) do
		local small = b[1] == "small" -- those lie beside the minimap, where the quests are now
		local o, k = (small or b[1] == "bars") and bars or core, b[2] .. b[3]
		local x, y = o[k .. "X"], o[k .. "Y"]
		if back then
			local was = kept[b[1]]
			if was then o[k .. "Point"], o[k .. "X"], o[k .. "Y"] = was[1], was[2], was[3] end
		elseif kept[b[1]] == nil and type(x) == "number" and type(y) == "number" and (small and o.TimerPoint == "TOPRIGHT" and x > -330
			or not small and o[k .. "Point"] == "CENTER" and math.abs(x) < 260 and y < 40 and y > -320) then
			kept[b[1]] = { o[k .. "Point"], x, y }
			o[k .. "X"], o[k .. "Y"] = b[4], b[5]
		end
	end
	kept.rev = REV
	app.db.before.dbm = not back and kept or nil
	pcall(DBT.Rearrange, DBT)
end
function H.Boss()
	if app.db.before and (app.db.before.dbm or {}).rev ~= REV then boss() end
	even()
end
function H.Arranged()
	if not (rawget(_G, "C_EditMode") and C_EditMode.GetLayouts and rawget(_G, "EditModePresetLayoutManager")) then return nil end
	local ok, info = pcall(layouts)
	if not ok then return nil end
	return named(info, MINE) == info.activeLayout and app.db.arranged == REV, info
end
-- nil when it's done; otherwise why it can't be
function H.Arrange()
	if InCombatLockdown() then return "You're in a fight. Try again when it's over." end
	if UIParent:GetWidth() < WIDE then return "Your interface is too large for it. Make the UI scale smaller in the game's settings first." end
	local _, info = H.Arranged()
	if not info then return "This version of the game has no Edit Mode." end
	local now = info.layouts[info.activeLayout]
	local at = named(info, MINE)
	if not at then
		local kind, count, last = Enum.EditModeLayoutType.Account, 0, 0
		for i, l in ipairs(info.layouts) do if l.layoutType == kind then count, last = count + 1, i elseif l.layoutType == Enum.EditModeLayoutType.Preset then last = i end end
		if count >= (rawget(_G, "Constants") and Constants.EditModeConsts and Constants.EditModeConsts.EditModeMaxLayoutsPerType or 5) then return "Edit Mode has no room for another layout. Delete one there first." end
		local l = CopyTable(now)
		l.layoutName, l.layoutType = MINE, kind
		change(l.systems)
		at = last + 1
		table.insert(info.layouts, at, l)
		C_EditMode.SaveLayouts(info)
		C_EditMode.OnLayoutAdded(at, true, false)
	elseif app.db.arranged ~= REV then -- one from before: its places anew, and the size of the map from your own
		local l, own = info.layouts[at], info.layouts[named(info, app.db.before and app.db.before.names and app.db.before.names[H.Me()] or now.layoutName) or 1]
		change(l.systems)
		for _, s in ipairs(l.systems) do
			if s.system == Enum.EditModeSystem.Minimap then for _, o in ipairs(own.systems) do if o.system == s.system then s.settings = CopyTable(o.settings) end end end
		end
		C_EditMode.SaveLayouts(info)
	end
	app.db.arranged = REV
	C_EditMode.SetActiveLayout(at)
	-- what isn't the game's: once, and remembered for the way back
	local was = details(nil, 124)
	app.db.before = app.db.before or { quests = app.db.at or false, details = was }
	app.db.before.names, app.db.before.even = app.db.before.names or {}, nil
	if now.layoutName ~= MINE then app.db.before.names[H.Me()] = now.layoutName end
	app.db.at = { -12, "map" }
	H.Boss()
end
function H.Unarrange()
	if InCombatLockdown() then return "You're in a fight. Try again when it's over." end
	local _, info = H.Arranged()
	local b = app.db.before or {}
	local name = b.names and b.names[H.Me()]
	local at = 1
	for i, l in ipairs(info.layouts) do if l.layoutName == name then at = i end end
	C_EditMode.SetActiveLayout(at)
	app.db.at = b.quests or nil
	if b.wide and rawget(_G, "DetailsBaseFrame1") then DetailsBaseFrame1:SetWidth(b.wide) end
	if b.details then details(b.details[1], b.details[2]) end
	if b.dbm then boss(true) end
	app.db.before = nil
end
-- who you are: players have two names here
function H.Me()
	local a, b = UnitName("player")
	return ("%s %s-%s"):format(H.Read(a) or "?", H.Read(b) or "", H.Try(rawget(_G, "GetRealmName")) or "")
end

app:AddScreen("main", {
	title = "Glass HUD",
	build = function(body)
		local scroll = UI.Scroll(body)
		local group = scroll:Add(UI.Group(scroll.body), 10)
		body.rows = {}
		for i, p in ipairs(H.parts) do
			body.rows[i] = group:Row({ glyph = p.glyph, title = p.name, sub = p.about, toggle = { get = function() return wanted(p) end, set = function(on)
				app.db[p.id] = on and true or false
				if InCombatLockdown() then app:Alert({ title = "You're in a fight", text = "This happens when it's over." }) end
				H.Apply()
				body.Draw()
			end } })
		end
		body.arrange = scroll:Add(UI.Button(scroll.body, { text = "Arrange my screen", onClick = function()
			local on = H.Arranged()
			app:Alert({ title = on and "Back to your own layout?" or "Arrange your screen?", text = on and "Everything goes back to where it was. The layout WoW Mobile stays in Edit Mode."
				or "Your bars go to the middle, you and your target beside the tracker, bags and menu to the right. It's a new layout in Edit Mode, called WoW Mobile. Yours stays as it is.",
				buttons = { { "Cancel" }, { on and "Go back" or "Arrange", function()
					local why = (on and H.Unarrange or H.Arrange)()
					if why then return app:Alert({ title = "Not now", text = why }) end
					ReloadUI()
				end, primary = true } } })
		end }), 14)
		body.open = scroll:Add(UI.Button(scroll.body, { text = "Show the quests", onClick = function() H.QuestView("open") body.Draw() end }), 14)
		body.put = scroll:Add(UI.Button(scroll.body, { text = "Put the quests back", style = "soft", onClick = function() app.db.at = nil if H.running.quests then H.parts.quests.refresh() end body.Draw() end }), 14)
		body.track = scroll:Add(UI.Button(scroll.body, { text = "Set up the tracker", style = "soft", onClick = function() app:Open("tracker") end }), 14)
		scroll:Paragraph("Edit Mode moves everything, as always. Only the quests are dragged by their title.")
		function body.Draw()
			for i, p in ipairs(H.parts) do body.rows[i]:Set({ sub = wanted(p) and p.missing and (p.why or "Not in this version of the game.") or p.about }) end
			local on = H.Arranged()
			body.arrange:SetShown(on ~= nil)
			body.arrange:SetText(on and "Back to my own layout" or "Arrange my screen")
			body.open:SetShown(H.running.quests ~= nil and H.QuestView() ~= "open")
			body.track:SetShown(H.running.tracker ~= nil)
			body.put:SetShown(app.db.at ~= nil)
			scroll:Layout()
		end
	end,
	onShow = function(body) body.Draw() end,
})

-- /hud: the quests come and go. /hud app: the switches
SLASH_WOWMOBILEHUD1 = "/hud"
-- (the table of commands itself is never written anew: the game would count it as ours, and refuse /tm and others in your macros)
SlashCmdList.WOWMOBILEHUD = function(text)
	if tostring(text):lower():find("app") or not H.running.quests then return WoWMobile:OpenApp("hud") end
	H.QuestView(H.QuestView() == "open" and "closed" or "open")
end
