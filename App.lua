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
	id = "hud", name = "Glass HUD", icon = AT .. "icon", mark = AT .. "mark", marks = true, color = { .13, .43, .5 }, version = "0.20", author = "boyaloxer", tablet = true, early = true,
	onInit = function(app)
		app.db.fault = nil
		app:RegisterEvent("PLAYER_REGEN_ENABLED", function() H.Apply() for _, p in ipairs(H.parts) do if H.running[p.id] and p.peace then p.peace() end end end)
		-- All of it is put in place while the loading screen still covers the world: nobody is to see the game's frames first. Some of what it
		-- needs comes a moment later, though: names, the places of Edit Mode, the windows of Details, and texts written while a font was still
		-- loading stay empty. So it is gone over again, often in the first second.
		local function pass()
			H.Apply()
			UI.Rewrite()
			for _, p in ipairs(H.parts) do if H.running[p.id] then if p.anew then p.anew() end if not InCombatLockdown() then p.refresh() end end end
		end
		-- how the start went, for whoever looks into it: seconds since the interface was there, parts in place, pictures still missing
		local began, note = GetTime(), {}
		app.db.start = note
		local function say(what)
			local parts, wait = 0, 0
			for _ in pairs(H.running) do parts = parts + 1 end
			for _, t in pairs(H.early) do if t.IsObjectLoaded and not H.Try(t.IsObjectLoaded, t) then wait = wait + 1 end end
			note[#note + 1] = ("%s %.2f: %d of %d parts, %d pictures missing%s"):format(what, GetTime() - began, parts, #H.parts, wait, InCombatLockdown() and ", in a fight" or "")
		end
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
	end,
	onStop = function()
		for _, p in ipairs(H.parts) do if H.running[p.id] then H.running[p.id] = nil p.off() back(p.id) end end
	end,
})
H.app = app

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
		body.open = scroll:Add(UI.Button(scroll.body, { text = "Show the quests", onClick = function() H.QuestView("open") body.Draw() end }), 14)
		body.put = scroll:Add(UI.Button(scroll.body, { text = "Put the quests back", style = "soft", onClick = function() app.db.at = nil if H.running.quests then H.parts.quests.refresh() end body.Draw() end }), 14)
		body.track = scroll:Add(UI.Button(scroll.body, { text = "Set up the tracker", style = "soft", onClick = function() app:Open("tracker") end }), 14)
		scroll:Paragraph("Edit Mode moves everything, as always. Only the quests are dragged by their title.")
		function body.Draw()
			for i, p in ipairs(H.parts) do body.rows[i]:Set({ sub = wanted(p) and p.missing and (p.why or "Not in this version of the game.") or p.about }) end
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
SlashCmdList = SlashCmdList or {}
SlashCmdList.WOWMOBILEHUD = function(text)
	if tostring(text):lower():find("app") or not H.running.quests then return WoWMobile:OpenApp("hud") end
	H.QuestView(H.QuestView() == "open" and "closed" or "open")
end
