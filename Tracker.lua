-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Your abilities by the middle of the screen: combo points, swings, the global cooldown, energy, and what of yours is ready, on its way back or at work.
-- It only shows; it never says what to press, and presses nothing.
-- In a fight the game may hide numbers from addons. So nothing here reckons with them: a cooldown is handed on as the game's own duration object, and
-- what lies on you or your target is shown by the game's own aura containers, which know when it's there while we don't.
local _, H = ...
if H.old then return end
local app, UI = H.app, WoWMobile.UI
local AT, GLASS = "Interface\\AddOns\\WoWMobile_HUD\\", "Interface\\AddOns\\WoWMobile\\Media\\glass\\"
local W, BIG, SMALL, GCD = 320, 45, 27, 61304

---------------------------------------------------------------------------
-- What there is to show. ids: all ranks of a spell. on: whom its effect lies on, where that is worth a clock; aura: the effect's own ids, if they
-- are others. low = false: only in the big row. quiet: gray as long as its effect isn't there.
---------------------------------------------------------------------------
local ROGUE = {
	{ "slice", { 5171, 6774 }, on = "player", low = false, quiet = true, line = true },
	{ "shank", { 1329283, 1329549 }, low = false },
	{ "garrote", { 703, 8631, 8632, 8633, 11289, 11290 }, on = "target", low = false },
	{ "rupture", { 1943, 8639, 8640, 11273, 11274, 11275 }, on = "target", low = false },
	{ "ghostly", { 14278 }, on = "player", low = false },
	{ "riposte", { 14251 }, on = "target", low = false },
	{ "kick", { 1766, 1767, 1768, 1769 } },
	{ "gouge", { 1776, 1777, 8629, 11285, 11286 }, on = "target" },
	{ "kidney", { 408, 8643 }, on = "target" },
	{ "hemorrhage", { 16511, 17347, 17348 }, on = "target" },
	{ "cold", { 14177 }, on = "player" },
	{ "blade", { 13877 }, on = "player" },
	{ "adrenaline", { 13750 }, on = "player" },
	{ "premeditation", { 14183 }, on = "player" },
	{ "preparation", { 14185 } },
	{ "sprint", { 2983, 8696, 11305 }, on = "player" },
	{ "evasion", { 5277, 26669 }, on = "player" },
	{ "blind", { 2094, 21060 }, on = "target" },
	{ "vanish", { 1856, 1857 }, on = "player", aura = { 11327, 11329 } },
	{ "poised", { 1328825 }, on = "player", aura = { 1328826 } },
	{ "distract", { 1725 } },
	{ "deathmark", { 1316709, 1325756, 1325757, 1325758 }, on = "target" },
	-- what your people can do
	{ "shadowmeld", { 20580 }, on = "player" }, { "elune", { 1259799 }, on = "player" }, { "skysight", { 1259686 }, on = "player", aura = { 1259688 } }, { "air", { 1259416 }, on = "player" }, { "leyline", { 1259705 }, on = "player", aura = { 1270842 } },
	{ "bloodfury", { 20572 }, on = "player" }, { "berserking", { 20554 }, on = "player" }, { "forsaken", { 7744 } }, { "stoneform", { 20594 }, on = "player" }, { "escape", { 20589 } }, { "perception", { 20600 }, on = "player" }, { "shatter", { 1299026 }, on = "player" },
	{ "regeneration", { 1260270 }, on = "player" }, { "cannibalize", { 20577 }, on = "player", aura = { 20578 } }, { "eureka", { 1259812 }, on = "player" }, { "survive", { 1259718 } },
}
-- the big row: of each place the first one you know
local ROWS = {
	subtlety = { { "slice" }, { "shank" }, { "garrote" }, { "rupture" }, { "ghostly" }, { "deathmark", "cold", "premeditation", "preparation" } },
	combat = { { "slice" }, { "shank" }, { "riposte" }, { "blade" }, { "adrenaline" }, { "cold" } },
	assassination = { { "slice" }, { "shank" }, { "cold" }, { "vanish" }, { "kick" } },
	base = { { "slice" }, { "shank" }, { "kick" }, { "vanish" } },
}
local FILL = { "kick", "vanish", "evasion", "sprint" }
local EXPOSE = { 8647, 8649, 8650, 11197, 11198 }
local PROCS = { 14143, 14149, 1310703, 1329326 } -- Remorseless Attacks and its like: they get a place of their own
-- what others may give you that you want to know of
local GIFTS = { 1022, 5599, 10278, 6940, 20729, 1044, 19752, 19753, 6346, 20707, 20762, 20763, 20764, 20765, 10060, 29166, 552, 1277456, 401877, 431624, 408120, 408521,
	139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315, 17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901,
	774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299, 8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858 }
local function set(...) local o = {} for _, l in ipairs({ ... }) do for _, id in ipairs(l) do o[id] = true end end return o end
local list = {}
for i, s in ipairs(ROGUE) do s.key, s.ids, s.n = s[1], s[2], i list[i], list[s.key] = s, s end

local function knows(id) return H.Try(C_SpellBook and C_SpellBook.IsSpellKnown or rawget(_G, "IsPlayerSpell"), id) or H.Try(rawget(_G, "IsPlayerSpell"), id) or false end
-- the rank you use: its name alone stands for that one
local function known(s)
	local name = H.Try(C_Spell.GetSpellName, s.ids[1])
	local info = name and H.Try(C_Spell.GetSpellInfo, name)
	local id = type(info) == "table" and H.Read(info.spellID)
	if id and knows(id) then return id end
	for i = #s.ids, 1, -1 do if knows(s.ids[i]) then return s.ids[i] end end
end
local function role()
	if list.hemorrhage.id or list.deathmark.id then return "subtlety" end
	if list.blade.id or list.adrenaline.id then return "combat" end
	if knows(399956) then return "assassination" end
	return "base"
end
-- what you chose, for each character: { x, y, size, as = { key = "big", "small" or "off" } }
local function mine()
	local who = H.Me()
	app.db.trackers = app.db.trackers or {}
	app.db.trackers[who] = app.db.trackers[who] or { as = {} }
	return app.db.trackers[who]
end

---------------------------------------------------------------------------
-- What happened in the last fights: what the game told and what it hid. For whoever looks into it; it stays in WTF/Account/.../SavedVariables/WoWMobile.lua
---------------------------------------------------------------------------
local fight
local function count(what, key) if fight then local t = fight[what] or {} fight[what], t[key] = t, (t[key] or 0) + 1 end end
local function fault(where, e)
	app.db.trackerFaults = app.db.trackerFaults or {}
	local t, k = app.db.trackerFaults, where .. ": " .. tostring(e)
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	if t[k] or n < 30 then t[k] = (t[k] or 0) + 1 end
end
local function try(where, f, ...)
	if not f then return end
	local ok, v = pcall(f, ...)
	if ok then return v end
	fault(where, v)
end
local function secrets()
	local o, c = {}, rawget(_G, "C_Secrets")
	for _, k in ipairs({ "HasSecretRestrictions", "ShouldAurasBeSecret", "ShouldCooldownsBeSecret", "ShouldUnitStatsBeSecret" }) do o[k] = c and H.Try(c[k]) or false end
	return o
end

---------------------------------------------------------------------------
-- Clocks: the game writes the time that is left by itself, also where we may not know it
---------------------------------------------------------------------------
local format_, tone
local function dress()
	if format_ or not (rawget(_G, "C_StringUtil") and C_StringUtil.CreateNumericRuleFormatter) then return end
	local up, down = Enum.NumericRuleFormatRounding.Up, Enum.NumericRuleFormatRounding.Down
	local f = C_StringUtil.CreateNumericRuleFormatter()
	f:SetBreakpoints({
		{ threshold = 0, step = .1, rounding = up, format = "%.1f" }, { threshold = 3, step = 1, rounding = up, format = "%.0f" },
		{ threshold = 60, step = 1, rounding = up, format = "%.0f:%02.0f", components = { { div = 60, step = 1, rounding = down }, { mod = 60 } } },
		{ threshold = 600, step = 60, rounding = up, format = "%.0fm", components = { { div = 60 } } },
	})
	format_ = f
	if rawget(_G, "C_CurveUtil") and C_CurveUtil.CreateColorCurve and rawget(_G, "CreateColor") then
		local c = C_CurveUtil.CreateColorCurve()
		c:SetType(Enum.LuaCurveType.Step)
		c:AddPoint(0, CreateColor(1, .85, .2, 1)) -- the last three seconds
		c:AddPoint(3, CreateColor(1, 1, 1, 1))
		tone = c
	end
end
-- (not one of the phone's own texts: those are written anew when a font arrives, and nobody may touch these in a fight)
local function letters(f, size, at, x, y)
	local t = f:CreateFontString(nil, "OVERLAY", nil, 7)
	t:SetFont(H.Letters(), size, "OUTLINE")
	t:SetPoint(at or "CENTER", f, at or "CENTER", x or 0, y or 0)
	return t
end
-- the time left, in a button of the game's containers
local function timed(b, size)
	local t = letters(b, size)
	dress()
	local ours, why = pcall(b.SetDurationText, b, t, { textFormatter = format_, textColor = tone and { curve = tone, property = Enum.DurationTextBindingProperty.RemainingDuration } or nil })
	if not ours then fault("text", why) b:SetDurationText(t, {}) end -- then as the game writes it
end
local function clock(text)
	dress()
	if not (format_ and rawget(_G, "C_DurationUtil") and C_DurationUtil.CreateDurationTextBinding) then return end
	local b = C_DurationUtil.CreateDurationTextBinding()
	b:SetFormatter(format_)
	b:SetExpiredText("")
	b:SetZeroDurationText("")
	if tone then b:SetTextColorCurve(tone, Enum.DurationTextBindingProperty.RemainingDuration) end
	b:SetFontString(text)
	return b
end

---------------------------------------------------------------------------
-- One ability. Below: its picture, and how it stands with it. Above, put there and taken away by the game: the same picture lit, while its effect is there
---------------------------------------------------------------------------
local pane
local function picture(f, file)
	local t = f:CreateTexture(nil, "ARTWORK")
	t:SetAllPoints(f)
	t:SetTexture(file)
	t:SetTexCoord(.07, .93, .07, .93)
	local m = f:CreateMaskTexture()
	m:SetTexture(GLASS .. "tile_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	m:SetAllPoints(f)
	t:AddMaskTexture(m)
	local e = f:CreateTexture(nil, "OVERLAY", nil, 1)
	e:SetTexture(GLASS .. "icon")
	e:SetAllPoints(f)
	return t
end
local function filter(s)
	local ids = {}
	for _, id in ipairs(s.aura or s.ids) do ids[id] = true end
	if s.id and not s.aura then ids[s.id] = true end
	for id in pairs(app.db.learned and app.db.learned[s.key] or {}) do ids[id] = true end
	return { includeSpellIDs = ids }
end
local function cover(s)
	if not rawget(_G, "CustomAuraContainerAuraProcessingPolicy") then return end
	local c = s.cell
	local ok, box = pcall(CreateFrame, "AuraContainer", nil, c, "CustomAuraContainerTemplate")
	if not ok then return fault("container", box) end
	box:SetPoint("CENTER", c, "CENTER", 0, 0)
	box:SetSize(1, 1)
	box:SetFrameLevel(c:GetFrameLevel() + 4)
	local file = s.file or H.Try(C_Spell.GetSpellTexture, s.id)
	box:SetUnit(s.on)
	try("slot", box.AddAuraSlot, box, "it", s.on == "player" and "HELPFUL" or "HARMFUL|PLAYER", { candidateFilters = filter(s), initializeFrame = function(b)
		-- once, now: later, in a fight, the game lets nobody at it
		local fine, e = pcall(function()
			b:ClearAllPoints()
			b:SetAllPoints(c)
			b:EnableMouse(false)
			picture(b, file)
			local g = b:CreateTexture(nil, "OVERLAY", nil, 3)
			g:SetTexture(AT .. "glow")
			g:SetVertexColor(1, .82, .3)
			g:SetAllPoints(b)
			timed(b, 18)
			if s.line then -- its time once more, as a line over the whole width
				local l = CreateFrame("StatusBar", nil, b)
				l:SetAllPoints(pane.line)
				l:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
				l:SetStatusBarColor(1, .82, .3)
				local m = l:CreateMaskTexture()
				m:SetTexture(AT .. "hairline", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
				m:SetAllPoints(l)
				l:GetStatusBarTexture():AddMaskTexture(m)
				b:SetDurationBar(l, { interpolation = Enum.StatusBarInterpolation.Immediate, direction = Enum.StatusBarTimerDirection.RemainingTime })
			end
		end)
		if not fine then fault("cover", e) end
	end })
	try("container", box.SetEnabled, box, true)
	s.box = box
end
local function build(s)
	local c = CreateFrame("Frame", nil, pane)
	s.cell = c
	c:SetSize(BIG, BIG)
	c:SetFrameLevel(pane:GetFrameLevel() + 3)
	c.icon = picture(c, s.file or H.Try(C_Spell.GetSpellTexture, s.id))
	c.dark = c:CreateTexture(nil, "ARTWORK", nil, 3)
	c.dark:SetTexture(GLASS .. "tile_mask")
	c.dark:SetVertexColor(0, 0, 0, .62)
	c.dark:SetAllPoints(c)
	c.dark:Hide()
	c.text = letters(c, 18)
	c.clock = try("clock", clock, c.text)
	if s.hand then
		c.none = letters(c, 26)
		c.none:SetText("!")
		c.none:SetTextColor(1, .5, .42)
		c.none:Hide()
	end
	if s.on then cover(s) end
	return c
end

local PLAIN, UNFIT, POOR, FAR = { 1, 1, 1 }, { .5, .48, .46 }, { .42, .52, .9 }, { .95, .26, .24 }
-- is it coming back? The global cooldown doesn't count. fresh: the game just told of a change, only then does it say truly which of the two it is
local function away(s, fresh)
	local i = try("cooldown", C_Spell.GetSpellCooldown, s.id)
	if type(i) ~= "table" then return false end
	if H.Read(i.isActive) == false then s.away = false return false end
	local d = C_Spell.GetSpellCooldownDuration and try("duration", C_Spell.GetSpellCooldownDuration, s.id, true)
	local real
	if d and d.IsZero then real = H.Try(d.IsZero, d) if real ~= nil then real = not real and H.Try(d.HasExpired, d) ~= true end end
	if fresh then count(real == nil and "cooldownHidden" or "cooldownRead", s.key) end
	if real ~= nil then s.away = real
	elseif fresh then s.away = H.Read(i.isOnGCD) ~= true end
	return s.away or false
end
local function look(s, fresh)
	local c = s.cell
	if s.look then return s.look(s, c, fresh) end
	local gone = away(s, fresh)
	if fresh and c.clock then
		local d = C_Spell.GetSpellCooldownDuration and try("duration", C_Spell.GetSpellCooldownDuration, s.id, true)
		if d then try("clock", c.clock.SetDuration, c.clock, d) try("clock", c.clock.SetEnabled, c.clock, true) end
	end
	local ok, fit, poor = pcall(C_Spell.IsSpellUsable, s.id)
	fit, poor = ok and H.Read(fit), ok and H.Read(poor)
	local far = H.Try(UnitExists, "target") and H.Try(C_Spell.IsSpellInRange, s.id, "target") == false
	local kind = gone and "away" or s.quiet and "quiet" or far and "far" or poor and "poor" or fit == false and "unfit" or "plain"
	if c.kind == kind then return end
	c.kind = kind
	local t = kind == "far" and FAR or kind == "poor" and POOR or kind == "unfit" and UNFIT or PLAIN
	c.icon:SetVertexColor(t[1], t[2], t[3])
	c.icon:SetDesaturated(kind == "away" or kind == "quiet")
	c.dark:SetShown(kind == "away" or kind == "quiet")
	c.dark:SetVertexColor(0, 0, 0, kind == "away" and .62 or .4)
	c.text:SetShown(kind == "away")
end
local shown = {}
local function each(fresh) for _, s in ipairs(shown) do look(s, fresh) end end

---------------------------------------------------------------------------
-- What you wear: trinkets that can be used, and the poison on each weapon
---------------------------------------------------------------------------
local function dim(c, kind, tint, dark)
	if c.kind == kind then return end
	c.kind = kind
	c.icon:SetVertexColor(tint[1], tint[2], tint[3])
	c.icon:SetDesaturated(dark)
	c.dark:SetShown(dark)
end
local function run(c, from, long)
	if c.from == from and c.long == long or not c.clock then return end
	c.from, c.long = from, long
	c.d = c.d or C_DurationUtil.CreateDuration()
	try("clock", c.d.SetTimeFromStart, c.d, from, long)
	try("clock", c.clock.SetDuration, c.clock, c.d)
	try("clock", c.clock.SetEnabled, c.clock, true)
end
local function trinket(s, c)
	local ok, from, long = pcall(GetInventoryItemCooldown, "player", s.slot)
	from, long = ok and H.Read(from), ok and H.Read(long)
	local wait = from and long and long > 1.5 and from + long > GetTime()
	if ok and not from then count("cooldownHidden", s.key) end
	run(c, wait and from or 0, wait and long or 0)
	dim(c, wait and "away" or "plain", PLAIN, wait and true or false)
end
local gear = {} -- each trinket once seen, by its item
local function trinkets(add)
	for slot = 13, 14 do
		local item = H.Try(GetInventoryItemID, "player", slot)
		local ok, name, spell = pcall(C_Item and C_Item.GetItemSpell or error, item or 0)
		spell = ok and item and H.Read(name) and H.Read(spell)
		if spell then
			local s = gear[item] or { key = "trinkets", ids = { spell }, id = spell, on = "player", file = H.Try(C_Item.GetItemIconByID, item), look = trinket }
			gear[item], s.slot = s, slot
			add(s)
		end
	end
end
local VIAL = "Interface\\Icons\\Ability_Poisons"
local function poison(s, c)
	local ok, l = pcall(C_Item.GetWeaponEnchantInfo, s.hand)
	local left, icon
	if not s.told then -- how the game says it, for whoever looks into it
		s.told = true
		local o = {}
		for _, e in ipairs(ok and type(H.Read(l)) == "table" and l or {}) do for k, v in pairs(e) do o[#o + 1] = k .. "=" .. tostring(H.Read(v)) end end
		app.db.vials = app.db.vials or {}
		app.db.vials[s.slot] = ok and table.concat(o, " ") or tostring(l)
	end
	for _, e in ipairs(ok and type(H.Read(l)) == "table" and l or {}) do
		local t = H.Read(e.timeLeft)
		if H.Read(e.hasEnchant) and t and t > 0 then left, icon = t > 7200 and t / 1000 or t, H.Read(e.enchantIconID) end -- (thousandths of a second)
	end
	c.icon:SetTexture(icon and icon ~= 0 and icon or VIAL)
	if left then
		if not c.long or math.abs((c.from + c.long) - (GetTime() + left)) > 2 then run(c, GetTime(), left) end
		dim(c, "on", PLAIN, false)
	else
		run(c, 0, 0)
		dim(c, "missing", FAR, true)
	end
	c.none:SetShown(not left)
end
local vials = { { key = "poisons", slot = 16, hand = 0, file = VIAL, look = poison }, { key = "poisons", slot = 17, hand = 1, file = VIAL, look = poison } }
local function poisons(add)
	if not (C_Item and C_Item.GetWeaponEnchantInfo) or (H.Try(UnitLevel, "player") or 0) < 20 then return end
	for _, s in ipairs(vials) do
		local item = H.Try(GetInventoryItemID, "player", s.slot)
		local ok, _, _, _, _, _, class = pcall(C_Item.GetItemInfoInstant or error, item or 0)
		if item and ok and H.Read(class) == 2 then add(s) end
	end
end

---------------------------------------------------------------------------
-- Around the glass: what lies on you for a short time, what of yours lies on the target, what others gave you, and what just came up. All of it is
-- shown by the game's containers, which know in a fight what we don't
---------------------------------------------------------------------------
local shows -- which of these parts you want: see PARTS below
local function drop(size) -- a button of a row
	return function(b)
		local fine, e = pcall(function()
			b:SetSize(size, size)
			b:EnableMouse(false)
			b:SetIcon(picture(b))
			timed(b, size * .4)
			b:SetApplicationCount(letters(b, 10, "BOTTOMRIGHT", -1, 2), {})
		end)
		if not fine then fault("row", e) end
	end
end
local rows
local function taken() -- what has its place inside, or was sent away by you
	local ids = {}
	for _, s in ipairs(list) do
		if s.shown or mine().as[s.key] == "off" then for id in pairs(filter(s).includeSpellIDs) do ids[id] = true end end
	end
	for _, s in pairs(gear) do if s.shown then ids[s.id] = true end end
	for _, id in ipairs(PROCS) do ids[id] = true end
	return ids
end
local function frame(unit, corner, x, y, at)
	local ok, box = pcall(CreateFrame, "AuraContainer", nil, pane, "CustomAuraContainerTemplate")
	if not ok then return fault("container", box) end
	box:SetSize(1, 1)
	box:SetPoint(corner, pane, at or corner:gsub("BOTTOM", "TOP"), x, y)
	box:SetUnit(unit)
	try("flow", function()
		box:SetFlowLayoutAnchorPoint(corner)
		box:SetFlowLayoutGrowthDirection(corner:find("RIGHT") and AnchorUtil.FlowDirection.Left or AnchorUtil.FlowDirection.Right, at and AnchorUtil.FlowDirection.Down or AnchorUtil.FlowDirection.Up)
		box:SetFlowLayoutMaximumLineSize(66) -- two in a row, then upwards: between the two sides stands your character
	end)
	return box
end
local SPACE = { elementSpacing = 4, lineSpacing = 4, groupSpacing = 4, groupLineSpacing = 4 }
local function filters()
	local ids = taken()
	return { mine = { maxDuration = 60, excludeSpellIDs = ids }, theirs = { includeSpellIDs = set(GIFTS) }, bleeds = { excludeSpellIDs = ids }, expose = { includeSpellIDs = set(EXPOSE) }, procs = { includeSpellIDs = set(PROCS) } }
end
local function surround()
	if not rawget(_G, "CustomAuraContainerAuraProcessingPolicy") then return end
	local f = filters()
	if not rows then
		rows = {}
		local you, it, pop = frame("player", "BOTTOMLEFT", 10, 8), frame("target", "BOTTOMRIGHT", -10, 8), frame("player", "TOPRIGHT", -8, 12, "TOPLEFT") -- (beside it, over your frame)
		local function group(box, key, how, size, most)
			if not box then return end
			rows[key] = box
			try("group", box.AddAuraGroup, box, key, how, { candidateFilters = f[key], initializeFrame = drop(size), maxFrameCount = most, layout = SPACE })
		end
		group(you, "mine", "HELPFUL|PLAYER", 30, 4)
		group(you, "theirs", "HELPFUL", 30, 4)
		group(it, "bleeds", "HARMFUL|PLAYER", 30, 4)
		group(it, "expose", "HARMFUL", 30, 1) -- also when it's another rogue's
		group(pop, "procs", "HELPFUL", 40, 2)
	end
	for key, box in pairs(rows) do
		try("filter", box.SetAuraGroupCandidateFilters, box, key, f[key])
		try("group", box.SetAuraGroupEnabled, box, key, shows(key == "bleeds" and "target" or key == "expose" and "target" or key == "procs" and "procs" or "you"))
		try("group", box.SetEnabled, box, true)
	end
end

---------------------------------------------------------------------------
-- The words beside the points: how far your target is, how far your two swings are apart, and lockpicking as long as it can still grow
---------------------------------------------------------------------------
local GREEN, SOFT, GOLD, WARN = { .45, .92, .56 }, { .82, .87, .9 }, { 1, .82, .34 }, { 1, .4, .35 }
local function say(t, words, c)
	if t.words == words and t.tint == c then return end
	t.words, t.tint = words, c
	t:SetText(words)
	if c then t:SetTextColor(c[1], c[2], c[3]) end
end
-- things to measure with, by how far they reach: items need not be in your bags for it
local ITEMS = { { 10, 17626 }, { 20, 10645 }, { 25, 13289 }, { 30, 835 }, { 35, 18904 } }
local function distance(fighting)
	local lo, hi = 0
	local function put(yards, near, any) if near == true then hi = math.min(hi or yards, yards) elseif near == false and not any then lo = math.max(lo, yards) end end
	put(5, H.Try(C_SwingTimer and C_SwingTimer.IsTargetWithinSwingRange, 0))
	for _, id in ipairs({ list.gouge.id or 1752, list.blind.id or 2094, 2764 }) do
		local i = H.Try(C_Spell.GetSpellInfo, id)
		local far = type(i) == "table" and H.Read(i.maxRange)
		if far and far > 0 then put(far, H.Try(C_Spell.IsSpellInRange, id, "target"), (H.Read(i.minRange) or 0) > 0) end
	end
	local inside, kind
	if rawget(_G, "IsInInstance") then inside, kind = IsInInstance() end
	if not fighting and kind ~= "party" and kind ~= "raid" then -- the game gives these only outside of fights
		for _, t in ipairs(ITEMS) do put(t[1], H.Try(C_Item and C_Item.IsItemInRange, t[2], "target")) end
		put(10, H.Try(rawget(_G, "CheckInteractDistance"), "target", 3))
		put(28, H.Try(rawget(_G, "CheckInteractDistance"), "target", 4))
	end
	if hi and hi < lo then hi = nil end
	return lo, hi
end
local function apart() -- seconds between the two hands, the shorter way around
	local a, b, now = pane.main.hit, pane.off.hit, GetTime()
	if not a or not b or a[1] + a[2] < now or b[1] + b[2] < now then return end
	local d = a[1] + a[2] - b[1] - b[2]
	return math.min(math.abs(d), math.abs(d - a[2]), math.abs(d + b[2]))
end
local function words()
	local l, r = pane.left, pane.right
	local fighting = InCombatLockdown() or H.Try(UnitAffectingCombat, "player") or false
	local text, c = "", SOFT
	if shows("range") and H.Try(UnitExists, "target") and H.Try(UnitCanAttack, "player", "target") and not H.Try(UnitIsDeadOrGhost, "target") then
		local lo, hi = distance(fighting)
		if fighting and lo >= 5 then text, c = "Out of range", WARN
		elseif fighting and H.Try(C_Spell.IsCurrentSpell, 6603) == false and H.Try(rawget(_G, "IsStealthed")) ~= true then text, c = "Not attacking", WARN
		elseif hi and hi <= 5 then text, c = "Melee", GREEN
		elseif hi and lo > 0 then text = ("%d\226\128\147%d yd"):format(lo, hi)
		elseif hi then text = ("%d yd"):format(hi)
		elseif lo > 5 then text = ("%d+ yd"):format(lo) end
	end
	say(l, text, c)
	text, c = "", SOFT
	local lock
	if fighting then
		local d = shows("sync") and apart()
		if d then text, c = ("%.2f apart"):format(d), d <= .3 and GOLD or SOFT end
	elseif shows("locks") then
		local s = rawget(_G, "C_SkillInfo") and H.Try(C_SkillInfo.GetSkillLineInfoByID, 633)
		local n, most = s and H.Read(s.rank), s and H.Read(s.maxRank)
		if n and most and n < most then lock, text, c = true, ("%d/%d"):format(n, most), n * 3 < most and WARN or n * 3 < most * 2 and GOLD or GREEN end
	end
	say(r, text, c)
	pane.lock:SetShown(lock or false)
	pane.stealth:SetShown(shows("stealth") and H.Try(rawget(_G, "IsStealthed")) == true)
end

---------------------------------------------------------------------------
-- The bars and the points
---------------------------------------------------------------------------
local HAND = { "main", "off" }
local BLUE, RED = { .5, .88, 1 }, { .9, .26, .22 }
local function paint(b, c) b:SetStatusBarColor(c[1], c[2], c[3]) end
local function timer(b, d, way) return try("bar", b.SetTimerDuration, b, d, Enum.StatusBarInterpolation.Immediate, Enum.StatusBarTimerDirection[way]) end
local function empty(b) b:SetMinMaxValues(0, 1) b:SetValue(0) end
local function energy()
	local b = pane.energy
	b:SetMinMaxValues(0, UnitPowerMax("player"))
	local now = UnitPower("player")
	b:SetValue(now)
	pane.number:SetText(now)
	if H.Read(now) == nil then count("hidden", "energy") end
end
local function points()
	local ok, n = pcall(rawget(_G, "GetComboPoints") or error, "player", "target")
	if not ok or not H.Has(n) then n = 0 end
	local v = H.Read(n)
	if v == nil then count("hidden", "points") end
	for i, d in ipairs(pane.gems) do
		d.bar:SetValue(n)
		d.full:SetValue(n)
		if v and pane.had and i <= v and i > pane.had then d:Flash() end
	end
	pane.had = v
end
local function global()
	local i = try("gcd", C_Spell.GetSpellCooldown, GCD)
	local on = type(i) == "table" and H.Read(i.isActive) == true
	if on then
		local d = C_Spell.GetSpellCooldownDuration and try("gcd", C_Spell.GetSpellCooldownDuration, GCD)
		if d then timer(pane.gcd, d, "RemainingTime") pane.gcd.on = true end
	elseif pane.gcd.on then pane.gcd.on = nil empty(pane.gcd) end
end
local function hand(kind)
	local e = Enum.PlayerSwingType
	return kind == e.MainHand and pane.main or kind == e.OffHand and pane.off or nil
end
local function swing(seconds, kind)
	local b = hand(H.Read(kind))
	if H.Read(seconds) == nil then return count("hidden", "swing") end
	if not b then return end
	count("swings", b.name)
	b.d = b.d or C_DurationUtil.CreateDuration()
	try("swing", b.d.SetTimeFromStart, b.d, GetTime(), seconds)
	timer(b, b.d, "ElapsedTime")
	b.on, b.hit = true, { GetTime(), seconds }
end
local function unsure() pane.main.hit, pane.off.hit = nil, nil end -- something shifted the swings: wait for the next of both
local function reach()
	for _, k in ipairs({ "MainHand", "OffHand" }) do
		local kind = Enum.PlayerSwingType[k]
		local far = H.Try(UnitExists, "target") and H.Try(UnitCanAttack, "player", "target") and H.Try(C_SwingTimer.IsTargetWithinSwingRange, kind) == false
		paint(hand(kind), far and RED or BLUE)
	end
end
local function hands() -- one weapon, one bar
	local ok, _, off = pcall(UnitAttackSpeed, "player")
	pane.off:SetShown(ok and H.Has(off))
end

local function keep(s, id)
	for _, p in ipairs(PROCS) do if p == id then return end end
	app.db.learned = app.db.learned or {}
	app.db.learned[s.key] = app.db.learned[s.key] or {}
	app.db.learned[s.key][id] = true
	if s.box then try("filter", s.box.SetAuraSlotCandidateFilters, s.box, "it", filter(s)) end
end
---------------------------------------------------------------------------
-- The effects as far as the game lets us read them: only to learn ids we don't know yet (a new rank), and for the notes about a fight
---------------------------------------------------------------------------
local function learn(unit)
	if not C_UnitAuras or not H.Try(UnitExists, unit) then return end
	local how = unit == "player" and "HELPFUL" or "HARMFUL|PLAYER"
	for i = 1, 40 do
		local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, how)
		if not ok or not H.Has(a) then return end
		local id, name = H.Read(a) and H.Read(a.spellId), H.Read(a) and H.Read(a.name)
		if not id or not name then count("auraHidden", unit)
		else
			count("auraRead", unit)
			local mineToo
			for _, s in ipairs(shown) do
				if s.on == unit then
					local set = filter(s).includeSpellIDs
					if set[id] then mineToo = true
					elseif H.Try(C_Spell.GetSpellName, (s.aura or s.ids)[1]) == name and id ~= 6434 then -- (that one is another Slice and Dice)
						mineToo = true
						keep(s, id)
					end
				end
			end
			if not mineToo and unit == "target" then count("others", ("%s %d"):format(name, id)) end
		end
	end
end

---------------------------------------------------------------------------
-- Which go where
---------------------------------------------------------------------------
local as
local function arrange()
	if not pane then return end
	as = mine().as
	for _, s in ipairs(list) do s.id = known(s) end
	local big, small, taken = {}, {}, {}
	local function add(k)
		local s = list[k]
		if #big < 6 and s.id and not taken[k] and as[k] ~= "off" and as[k] ~= "small" then taken[k] = true big[#big + 1] = s return true end
	end
	for _, place in ipairs(ROWS[role()]) do for _, k in ipairs(place) do if add(k) then break end end end
	for _, s in ipairs(list) do -- those you want big yourself: a seventh and an eighth have room too
		if as[s.key] == "big" and s.id and not taken[s.key] and #big < 8 then taken[s.key] = true big[#big + 1] = s end
	end
	for _, k in ipairs(FILL) do add(k) end
	for _, s in ipairs(list) do s.shown = nil if s.id and not taken[s.key] and as[s.key] ~= "off" and (s.low ~= false or as[s.key]) then small[#small + 1] = s end end
	-- what you wear comes last
	local function last(s) small[#small + 1] = s end
	if as.trinkets ~= "off" then trinkets(last) end
	if as.poisons ~= "off" then poisons(last) end
	for _, l in ipairs({ gear, vials }) do for _, s in pairs(l) do s.shown = nil if s.cell then s.cell:Hide() end end end
	wipe(shown)
	for _, s in ipairs(list) do if s.cell then s.cell:Hide() end end
	local y = 73 + (list.slice.id and as.slice ~= "off" and 6 or 0)
	pane.line:SetShown(y > 73)
	local function row(from, first, n, size, gap)
		local k = size / BIG
		local x = (W - n * size - (n - 1) * gap) / 2
		for i = 0, n - 1 do
			local s = from[first + i]
			local c = s.cell or build(s)
			c:SetScale(k)
			c:ClearAllPoints()
			c:SetPoint("TOPLEFT", pane, "TOPLEFT", (x + i * (size + gap)) / k, -y / k)
			c:Show()
			c.kind, s.shown = nil, true
			shown[#shown + 1] = s
		end
		y = y + size
	end
	if #big > 0 then
		local size = math.min(BIG, math.floor((W - 24 - (#big - 1) * 5) / #big))
		row(big, 1, #big, size, 5)
		y = y + 5
	end
	for first = 1, #small, 10 do row(small, first, math.min(10, #small - first + 1), SMALL, 3) y = y + 3 end
	pane:SetHeight(y + 7)
	H.places = { big = big, small = small }
	each(true)
	surround()
end

---------------------------------------------------------------------------
-- Its place
---------------------------------------------------------------------------
-- Someone may have AnoUI's displays for rogues in the same place already. Ours takes the middle and theirs become invisible: nothing of theirs is
-- changed, and one switch brings them back, with ours beside them
local THEIRS, hushed = "[AnoUI] Rogue Classpack", {}
local function theirs()
	local w = rawget(_G, "WeakAuras") or rawget(_G, "ForeverAuras")
	if type(w) ~= "table" or not w.GetData or not w.GetRegion then return end
	local root = H.Try(w.GetData, THEIRS)
	return type(root) == "table" and root or nil, w
end
local function both() return mine().as["+theirs"] == "on" end
local function hush(on)
	if not on then
		for f, a in pairs(hushed) do hushed[f] = nil pcall(f.SetAlpha, f, a) end
		return
	end
	local root, w = theirs()
	if not root then return end
	local seen = {}
	local function go(id)
		if seen[id] then return end
		seen[id] = true
		local f = H.Try(w.GetRegion, id)
		if type(f) == "table" and f.SetAlpha then
			local a = H.Read(f:GetAlpha())
			if a ~= 0 then hushed[f] = hushed[f] or a or 1 pcall(f.SetAlpha, f, 0) end
		end
		local d = H.Try(w.GetData, id)
		for _, child in ipairs(type(d) == "table" and type(d.controlledChildren) == "table" and d.controlledChildren or {}) do go(child) end
	end
	go(THEIRS)
end
local function settle()
	if not pane then return end
	local m = mine()
	-- in the middle, under you, or beside the other one
	local x, y = m.x, m.y
	if not x then if both() and theirs() then x, y = -570, -30 else x, y = 0, -118 end end
	local k = m.size or 1
	pane:SetScale(k)
	pane:ClearAllPoints()
	pane:SetPoint("TOP", UIParent, "CENTER", x / k, y / k)
	hush(not both())
end
function H.MoveTracker(on)
	if not pane then return end
	if on and InCombatLockdown() then return end
	local v = pane.veil
	if not v then
		v = CreateFrame("Frame", nil, pane)
		pane.veil = v
		v:SetAllPoints(pane)
		v:SetFrameLevel(pane:GetFrameLevel() + 30)
		UI.Over(v, 20, .55)
		v.t = UI.Text(v, "Drag me", { size = 17, weight = "bold", color = "white", justify = "CENTER" })
		v.t:SetPoint("CENTER", v, "CENTER", 0, 9)
		UI.Text(v, "Click when it's right", { size = 12, weight = "medium", color = "white", justify = "CENTER" }):SetPoint("CENTER", v, "CENTER", 0, -12)
		v:SetScript("OnMouseUp", function() if not v.going then H.MoveTracker(false) end end)
		v:EnableMouse(true)
		v:RegisterForDrag("LeftButton")
		v:SetScript("OnDragStart", function() v.going = true pane:StartMoving() end)
		v:SetScript("OnDragStop", function()
			pane:StopMovingOrSizing()
			app:After(.1, function() v.going = nil end)
			local x, _ = pane:GetCenter()
			local k, m = pane:GetScale(), mine()
			local ux, uy = UIParent:GetCenter()
			m.x, m.y = math.floor(x * k - ux + .5), math.floor(pane:GetTop() * k - uy + .5)
			settle()
		end)
	end
	v:SetShown(on and true or false)
end

local function make()
	pane = CreateFrame("Frame", nil, UIParent)
	H.tracker = pane
	pane:SetSize(W, 100)
	pane:SetFrameStrata("LOW")
	pane:SetMovable(true)
	pane:SetClampedToScreen(true)
	pane.x, pane.bar = 12, W - 24
	UI.Over(pane, 20, .62)
	pane.gems = {}
	for i = 1, 5 do
		local d = H.Gem(pane, i, 18)
		d:SetPoint("CENTER", pane, "TOP", (i - 3) * 30, -17)
		-- all five: a ring of gold around each. A bar as well, from four to five, so a hidden number does it too
		d.full = CreateFrame("StatusBar", nil, d)
		d.full:SetSize(26, 26)
		d.full:SetPoint("CENTER")
		d.full:SetFrameLevel(d.bar:GetFrameLevel() + 1)
		d.full:SetStatusBarTexture(AT .. "halo")
		d.full:SetStatusBarColor(1, .84, .36)
		d.full:SetMinMaxValues(4, 5)
		pane.gems[i] = d
	end
	pane.main, pane.off, pane.gcd = H.Bar(pane, 32, 4, "hairline"), H.Bar(pane, 38, 4, "hairline"), H.Bar(pane, 44, 4, "hairline")
	pane.main.name, pane.off.name = HAND[1], HAND[2]
	pane.energy = H.Bar(pane, 51, 16, "wide")
	pane.line = CreateFrame("Frame", nil, pane) -- where Slice and Dice runs out
	pane.line:SetPoint("TOPLEFT", pane, "TOPLEFT", 12, -70)
	pane.line:SetSize(W - 24, 4)
	UI.Box(pane.line, 2, { 0, 0, 0 }, .5)
	pane.left, pane.right = letters(pane, 11, "TOPLEFT", 13, -11), letters(pane, 11, "TOPRIGHT", -13, -11)
	pane.lock = pane:CreateTexture(nil, "OVERLAY")
	pane.lock:SetTexture(136058)
	pane.lock:SetTexCoord(.07, .93, .07, .93)
	pane.lock:SetSize(12, 12)
	pane.lock:SetPoint("RIGHT", pane.right, "LEFT", -4, 0)
	pane.stealth = CreateFrame("Frame", nil, pane)
	pane.stealth:SetSize(30, 30)
	pane.stealth:SetPoint("TOPLEFT", pane, "TOPRIGHT", 8, 0)
	picture(pane.stealth, H.Try(C_Spell.GetSpellTexture, 1784))
	pane.stealth:Hide()
	paint(pane.energy, { .98, .78, .24 }) paint(pane.main, BLUE) paint(pane.off, BLUE) paint(pane.gcd, { .78, .82, .86 })
	for _, b in ipairs({ pane.main, pane.off, pane.gcd }) do empty(b) end
	local over = CreateFrame("Frame", nil, pane)
	over:SetAllPoints(pane.energy)
	over:SetFrameLevel(pane.energy:GetFrameLevel() + 3)
	pane.number = letters(over, 13)
	local wait = 0
	pane:SetScript("OnUpdate", function(_, dt) wait = wait + dt if wait > .1 then wait = 0 each() global() pane.turn = not pane.turn if pane.turn then try("words", words) end pane.round = (pane.round or 0) + 1 if pane.round >= 10 then pane.round = 0 if not both() then try("hush", hush, true) end end end end)
end

local ears, FROM = CreateFrame("Frame"), {}
local function hear(events, fn) for e in events:gmatch("%S+") do FROM[e] = fn end end
hear("UNIT_POWER_FREQUENT UNIT_POWER_UPDATE UNIT_MAXPOWER UNIT_DISPLAYPOWER", function(u) if H.Read(u) == "player" then energy() points() end end)
hear("COMBO_TARGET_CHANGED", points)
hear("PLAYER_TARGET_CHANGED", function()
	pane.had = nil
	points()
	-- the game's containers follow a unit's changes, not a change of the unit
	for _, s in ipairs(shown) do if s.on == "target" and s.box then try("target", s.box.UpdateAllAuras, s.box) end end
	if rows and rows.bleeds then try("target", rows.bleeds.UpdateAllAuras, rows.bleeds) end
	each()
	if C_SwingTimer then reach() end
	learn("target")
end)
hear("SPELL_UPDATE_COOLDOWN", function() global() each(true) end)
hear("SPELL_UPDATE_USABLE", function() each() end)
hear("PLAYER_SWING", swing)
hear("PLAYER_SWING_RANGE_UPDATE", reach)
hear("WEAPON_SLOT_CHANGED", function() unsure() hands() end)
hear("UNIT_ATTACK_SPEED", function(u) if H.Read(u) == "player" then unsure() end end)
hear("UNIT_COMBAT", function(u, what) if H.Read(u) == "player" and H.Read(what) == "PARRY" then unsure() end end)
hear("PLAYER_ENTER_COMBAT PLAYER_LEAVE_COMBAT", unsure)
hear("UPDATE_STEALTH", words)
hear("PLAYER_EQUIPMENT_CHANGED", function() unsure() hands() if InCombatLockdown() then pane.late = true else arrange() end end)
hear("SPELLS_CHANGED PLAYER_TALENT_UPDATE CHARACTER_POINTS_CHANGED", function() if InCombatLockdown() then pane.late = true else arrange() end end)
hear("UNIT_AURA", function(u)
	u = H.Read(u)
	if u ~= "player" and u ~= "target" or pane[u .. "Soon"] then return end
	pane[u .. "Soon"] = true
	app:After(.3, function() pane[u .. "Soon"] = nil if H.running.tracker then learn(u) end end)
end)
hear("UNIT_SPELLCAST_SUCCEEDED", function(u, _, id)
	if H.Read(u) ~= "player" then return end
	id = H.Read(id)
	local name = id and H.Try(C_Spell.GetSpellName, id)
	count("casts", id and ("%s %d"):format(name or "?", id) or "hidden")
	-- a rank we don't know: what it leaves has that number too
	for _, s in ipairs(name and shown or {}) do
		if s.on and not s.aura and s.ids and not filter(s).includeSpellIDs[id] and H.Try(C_Spell.GetSpellName, s.ids[1]) == name then keep(s, id) end
	end
end)
hear("PLAYER_REGEN_DISABLED", function()
	fight = { at = date("%m/%d %H:%M:%S"), began = GetTime(), zone = H.Try(rawget(_G, "GetInstanceInfo")), secrets = secrets(), version = app.version }
	H.MoveTracker(false)
	app:After(1, function() if fight then fight.later = secrets() end end)
end)
hear("PLAYER_REGEN_ENABLED PLAYER_DEAD", function()
	for _, b in ipairs({ pane.main, pane.off }) do b.on, b.hit = nil, nil empty(b) end
	if fight then
		fight.seconds, fight.began = math.floor(GetTime() - fight.began + .5), nil
		local f = app.db.fights or {}
		app.db.fights = f
		table.insert(f, 1, fight)
		for i = #f, 4, -1 do f[i] = nil end
		fight = nil
	end
	if pane.late and not InCombatLockdown() then pane.late = nil arrange() end
end)
ears:SetScript("OnEvent", function(_, e, ...) try(e, FROM[e], ...) end)

H.Part({
	id = "tracker", name = "Tracker", about = "Points, energy, swings and your abilities", glyph = "bolt", why = "Only for rogues so far.",
	on = function()
		local _, class = UnitClass("player")
		if H.Read(class) ~= "ROGUE" or not (rawget(_G, "C_Spell") and C_Spell.GetSpellCooldown and C_Spell.IsSpellUsable and C_Spell.GetSpellName) then return false end
		for _, l in pairs(app.db.learned or {}) do for _, id in ipairs(PROCS) do l[id] = nil end end -- (0.22 took one of them for a rank)
		if not pane then make() end
		pane:Show()
		for e in pairs(FROM) do pcall(ears.RegisterEvent, ears, e) end
		local swings = rawget(_G, "C_SwingTimer") ~= nil and Enum.PlayerSwingType ~= nil
		shows = function(k) return mine().as["+" .. k] ~= "off" end
		if swings then for _, k in ipairs({ "MainHand", "OffHand" }) do try("reach", C_SwingTimer.EnableRangeCheck, Enum.PlayerSwingType[k], true) end end
		pane.main:SetShown(swings)
		settle()
		arrange()
		hands()
		if not swings then pane.off:Hide() end
		energy() points()
	end,
	off = function() ears:UnregisterAllEvents() fight = nil hush(false) if pane then H.MoveTracker(false) pane:Hide() end end,
	refresh = function() settle() arrange() hands() energy() points() learn("player") end,
	peace = function() arrange() end,
})
-- Edit Mode moves it like everything else
if rawget(_G, "EventRegistry") and EventRegistry.RegisterCallback then
	pcall(function()
		EventRegistry:RegisterCallback("EditMode.Enter", function() if H.running.tracker then H.MoveTracker(true) end end, H)
		EventRegistry:RegisterCallback("EditMode.Exit", function() H.MoveTracker(false) end, H)
	end)
end

---------------------------------------------------------------------------
-- Its page on the phone
---------------------------------------------------------------------------
local PARTS = { { "you", "On you", "Trinkets, potions, others' help, food" }, { "target", "On your target", "Poisons and what else is yours" }, { "procs", "Procs", "Large, beside the tracker" }, { "range", "Distance", "And when you're not attacking" },
	{ "sync", "Swings apart", "Seconds between your two hands" }, { "stealth", "Stealth" }, { "locks", "Lockpicking", "Until it's at its highest" }, { "trinkets", "Trinkets you can use", nil, true }, { "poisons", "Poisons on your weapons", nil, true } }
local NEXT, WORD = { big = "small", small = "off", off = "big" }, { big = "Big", small = "Small", off = "Hidden" }
app:AddScreen("tracker", {
	title = "Tracker",
	build = function(body)
		local scroll = UI.Scroll(body)
		body.move = scroll:Add(UI.Button(scroll.body, { text = "Move it", onClick = function()
			if InCombatLockdown() then return app:Alert({ title = "You're in a fight", text = "Move it when that's over." }) end
			if pane then H.MoveTracker(not (pane.veil and pane.veil:IsShown())) end
			body.Draw()
		end }), 10)
		scroll:Add(UI.Segment(scroll.body, { options = { { .85, "Small" }, { 1, "Normal" }, { 1.2, "Large" } }, width = UI.Wide(scroll.body), get = function() return mine().size or 1 end, set = function(v) mine().size = v settle() end }), 14)
		local group = scroll:Add(UI.Group(scroll.body), 14)
		body.rows = {}
		for _, s in ipairs(list) do
			local r = group:Row({ picture = "Interface\\Icons\\INV_Misc_QuestionMark", title = "", value = "", onClick = function()
				if InCombatLockdown() then return app:Alert({ title = "You're in a fight", text = "Change this when that's over." }) end
				mine().as[s.key] = NEXT[body.now[s.key] or "off"]
				arrange()
				body.Draw()
			end })
			body.rows[#body.rows + 1] = r
			r.spell = s
		end
		scroll:Paragraph("Tap an ability to make it big, small or hidden. This is kept for each character.")
		local more = scroll:Add(UI.Group(scroll.body), 14)
		if theirs() then
			more:Row({ title = "AnoUI's tracker too", sub = "Then this one goes beside it", toggle = { get = both, set = function(on) mine().as["+theirs"] = on and "on" or nil settle() end } })
		end
		for _, p in ipairs(PARTS) do
			local k = p[4] and p[1] or "+" .. p[1]
			more:Row({ title = p[2], sub = p[3], toggle = { get = function() return mine().as[k] ~= "off" end, set = function(on)
				if InCombatLockdown() then return app:Alert({ title = "You're in a fight", text = "Change this when that's over." }) end
				mine().as[k] = not on and "off" or nil
				arrange()
				words()
			end } })
		end
		function body.Draw()
			body.now = {}
			for k, l in pairs(H.places or {}) do for _, s in ipairs(l) do body.now[s.key] = k end end
			for _, r in ipairs(body.rows) do
				local s = r.spell
				r:SetShown(s.id ~= nil)
				if s.id then r:Set({ picture = H.Try(C_Spell.GetSpellTexture, s.id), title = H.Try(C_Spell.GetSpellName, s.id) or s.key, value = WORD[body.now[s.key] or "off"] }) end
			end
			body.move.label:SetText(pane and pane.veil and pane.veil:IsShown() and "Done moving" or "Move it")
			group:Layout()
			scroll:Layout()
		end
	end,
	onShow = function(body) body.Draw() end,
})
