-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Glass HUD: the game screen in the look of the phone. The game's own frames stay where they are and keep working: their clicks, debuffs, cast
-- bars and places in Edit Mode. Only their artwork is made invisible, and ours lies over it. So everything can be turned off again at once.
--   Glass.lua: a game icon under glass. Units.lua: your frame and your target's. Map.lua: the minimap. Quests.lua: the quests you follow.
--   Bars.lua: the action bars, the menu and the bags. Buffs.lua, Chat.lua.
local _, H = ...
if not WoWMobile:Supports(6) then H.old = true return print("Glass HUD needs a newer WoW Mobile. Update that one too.") end
local UI, AT = WoWMobile.UI, "Interface\\AddOns\\WoWMobile_HUD\\"
H.parts, H.running = {}, {}

-- A value the game hides from addons is nothing to us. Bars and texts may be given it all the same.
function H.Read(v)
	local hidden = rawget(_G, "issecretvalue")
	if hidden and hidden(v) then return nil end
	return v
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

app = WoWMobile:RegisterApp({
	id = "hud", name = "Glass HUD", icon = AT .. "icon", mark = AT .. "mark", marks = true, color = { .13, .43, .5 }, version = "0.2", author = "boyaloxer", tablet = true,
	onInit = function(app)
		app.db.fault = nil
		app:RegisterEvent("PLAYER_REGEN_ENABLED", function() H.Apply() for _, p in ipairs(H.parts) do if H.running[p.id] and p.peace then p.peace() end end end)
		app:RegisterEvent("PLAYER_ENTERING_WORLD", function() app:After(1, function() H.Apply() for _, p in ipairs(H.parts) do if H.running[p.id] then p.refresh() end end end) end)
		app:After(1, H.Apply) -- the game has put its frames in their places by then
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
		body.put = scroll:Add(UI.Button(scroll.body, { text = "Put the quests back", style = "soft", onClick = function() app.db.at = nil if H.running.quests then H.parts.quests.refresh() end body.Draw() end }), 14)
		scroll:Paragraph("Edit Mode moves everything, as always. Only the quests are dragged by their title.")
		function body.Draw()
			for i, p in ipairs(H.parts) do body.rows[i]:Set({ sub = wanted(p) and p.missing and "Not in this version of the game." or p.about }) end
			body.put:SetShown(app.db.at ~= nil)
			scroll:Layout()
		end
	end,
	onShow = function(body) body.Draw() end,
})
