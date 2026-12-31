-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The frames of you, your target, its target, your focus and your pet, and the cast bars. Ours is a child of the game's frame, so it comes and goes with it, and a click goes through to the real one.
local _, H = ...
if H.old then return end
local app, UI = H.app, WoWMobile.UI
-- the size of the box Edit Mode draws around either frame: the glass fills it, so what lines up there lines up here
local W, HIGH, BAR, X = 195, 69, 116, 66
local AT = "Interface\\AddOns\\WoWMobile_HUD\\"
local GREEN, GRAY = { .24, .78, .42 }, { .55, .55, .55 }
local REACTION = { { .9, .26, .22 }, { .9, .26, .22 }, { .95, .5, .2 }, { .96, .8, .25 } } -- hated to neutral; friends are green
local POWER = { MANA = { .27, .55, .98 }, RAGE = { .9, .26, .22 }, ENERGY = { .98, .8, .22 }, FOCUS = { .95, .55, .28 } }
local THREAT = { [0] = { 1, 1, 1 }, { 1, .9, .45 }, { 1, .66, .3 }, { 1, .42, .34 } }
local frames = {}

local function masked(f, t, file)
	local m = f:CreateMaskTexture()
	m:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	t:AddMaskTexture(m)
	return m
end
local function bar(f, y, high, file)
	local b = CreateFrame("StatusBar", nil, f)
	b.file = file
	b:SetSize(f.bar, high)
	b:SetPoint("TOPLEFT", f, "TOPLEFT", f.x, -y)
	UI.Box(b, high / 2, { 0, 0, 0 }, .5)
	b:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	local fill = b:GetStatusBarTexture()
	masked(b, fill, AT .. file):SetAllPoints(b)
	local light = b:CreateTexture(nil, "OVERLAY") -- light along its top
	light:SetTexture("Interface\\Buttons\\WHITE8X8")
	light:SetVertexColor(1, 1, 1, .16)
	light:SetPoint("TOPLEFT", fill, "TOPLEFT", 0, -1)
	light:SetPoint("TOPRIGHT", fill, "TOPRIGHT", 0, -1)
	light:SetHeight(high * .36)
	masked(b, light, AT .. file):SetAllPoints(b)
	return b
end
H.Bar = bar
-- What comes on top of the health: heals on their way, and shields. Each is a bar of its own that begins where the one before it ends, so nothing has
-- to be reckoned: the game may hide the numbers from addons
local function onTop(b, after, c, a)
	local o = CreateFrame("StatusBar", nil, b)
	o:SetSize(b:GetSize())
	o:SetPoint("TOPLEFT", after, "TOPRIGHT", 0, 0)
	o:SetFrameLevel(b:GetFrameLevel() + 1)
	o:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
	o:SetStatusBarColor(c[1], c[2], c[3], a)
	o.fill = o:GetStatusBarTexture()
	masked(o, o.fill, AT .. b.file):SetAllPoints(b)
	o:SetMinMaxValues(0, 1)
	o:SetValue(0)
	return o
end
-- the last piece of what a bar shows, in another color
local function lastOf(b, c, a)
	local o = onTop(b, b:GetStatusBarTexture(), c, a)
	o:ClearAllPoints()
	o:SetPoint("TOPRIGHT", b:GetStatusBarTexture(), "TOPRIGHT", 0, 0)
	o:SetReverseFill(true)
	return o
end
local function extras(f)
	local b = f.health
	b.eaten = lastOf(b, { .36, .05, .13 }, .85) -- what will swallow heals before they reach the health
	if f.unit == "player" then f.power.cost = lastOf(f.power, { 1, 1, 1 }, .55) end -- what the spell you are casting will take
	b.heal = onTop(b, b:GetStatusBarTexture(), { .3, .8, .46 }, .5)
	b.shield = onTop(b, b.heal.fill, { .3, .56, .9 }, .95)
	local stripes = b.shield:CreateTexture(nil, "OVERLAY") -- the game's own pattern for shields
	stripes:SetTexture("Interface\\RaidFrame\\Shield-Overlay", true, true)
	stripes:SetAlpha(.4)
	if stripes.SetHorizTile then stripes:SetHorizTile(true) stripes:SetVertTile(true) end
	stripes:SetAllPoints(b.shield.fill)
	masked(b.shield, stripes, AT .. b.file):SetAllPoints(b)
end
local function amount(fn, u)
	if not fn then return 0 end
	local ok, v = pcall(fn, u)
	return ok and H.Has(v) and v or 0
end
local function onTheWay(f)
	local b, u = f.health, f.unit
	if not b.heal then return end
	local most, now = UnitHealthMax(u), UnitHealth(u)
	local heal, shield = amount(rawget(_G, "UnitGetIncomingHeals"), u), amount(rawget(_G, "UnitGetTotalAbsorbs"), u)
	local eaten = amount(rawget(_G, "UnitGetTotalHealAbsorbs"), u)
	local e, w = H.Read(eaten), H.Read(heal)
	if e and w and e > 0 then heal, eaten = math.max(0, w - e), math.max(0, e - w) end -- one is used up by the other
	b.eaten:SetMinMaxValues(0, most) b.eaten:SetValue(eaten)
	b.heal:SetMinMaxValues(0, most) b.heal:SetValue(heal)
	b.shield:SetMinMaxValues(0, most) b.shield:SetValue(shield)
	-- no room after the health for all of the shield: it lies over the end of the bar, so that you see one at full health too
	local n, m, h, a = H.Read(now), H.Read(most), H.Read(heal), H.Read(shield)
	local full = n and m and h and a and a > 0 and n + h + a > m or false
	if full ~= b.full then
		b.full = full
		b.shield:ClearAllPoints()
		if full then b.shield:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0) else b.shield:SetPoint("TOPLEFT", b.heal.fill, "TOPRIGHT", 0, 0) end
		if b.shield.SetReverseFill then b.shield:SetReverseFill(full) end
	end
end
-- spec: { w, high, face, faceX, bar, x: where the bars begin, title = { size, y }, health = { y, high }, power = { y, high } }
local BIG = { w = W, high = HIGH, face = 51, faceX = 34.5, bar = BAR, x = X, corner = 22, title = { 13, 19 }, health = { 30, 14 }, power = { 49, 8 } }
local SMALL = { w = 118, high = 38, face = 28, faceX = 19, bar = 70, x = 39, corner = 14, title = { 11, 11.5 }, health = { 19, 8 }, power = { 29, 4 }, small = true } -- your target's target, your pet
-- In the middle of the box Edit Mode draws around it. Right at login the game hasn't given that box its size yet: then where it is going to be
local function settle(f)
	local box = f.host.Selection
	f:ClearAllPoints()
	if not f.small and type(box) == "table" and (H.Try(box.GetWidth, box) or 0) > 100 then f:SetPoint("CENTER", box, "CENTER", 0, 0)
	else f:SetPoint("CENTER", f.host, "CENTER", 0, f.small and 0 or 1) end
end
local function build(unit, host, flip, spec)
	spec = spec or BIG
	local w, high = spec.w, spec.high
	local f = CreateFrame("Frame", nil, host)
	f:SetSize(w, high)
	f:SetFrameLevel(host:GetFrameLevel() + 4)
	f.host, f.flip, f.small = host, flip, spec.small
	settle(f)
	f.unit, f.x, f.bar = unit, flip and w - spec.x - spec.bar or spec.x, spec.bar
	UI.Over(f, spec.corner, nil, spec.small and "small" or nil)
	local px = flip and w - spec.faceX or spec.faceX
	f.face = f:CreateTexture(nil, "ARTWORK")
	f.face:SetSize(spec.face, spec.face)
	f.face:SetPoint("CENTER", f, "TOPLEFT", px, -high / 2)
	masked(f, f.face, "Interface\\AddOns\\WoWMobile\\Media\\circle"):SetAllPoints(f.face)
	f.ring = UI.GlassRing(f, spec.face + (spec.small and 3 or 4))
	f.ring:SetPoint("CENTER", f.face, "CENTER", 0, 0)
	f.mark = f:CreateTexture(nil, "OVERLAY", nil, 6) -- skull, cross...
	f.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
	f.mark:SetSize(spec.small and 13 or 20, spec.small and 13 or 20)
	f.mark:SetPoint("CENTER", f.face, "TOP", 0, 0)
	f.title = UI.Text(f, "", { size = spec.title[1], weight = "bold", color = "white", width = spec.bar })
	f.title:SetPoint("LEFT", f, "TOPLEFT", f.x, -spec.title[2])
	f.health, f.power = bar(f, spec.health[1], spec.health[2], "bar"), bar(f, spec.power[1], spec.power[2], "bar_thin")
	extras(f)
	if spec.small then return f end
	f.badge = CreateFrame("Frame", nil, f)
	f.badge:SetSize(24, 15)
	f.badge:SetPoint("CENTER", f.face, "BOTTOM", flip and 17 or -17, 5)
	f.badge:SetFrameLevel(f:GetFrameLevel() + 6)
	UI.Box(f.badge, 7, { .03, .05, .06 }, .92)
	f.badge.t = UI.Text(f.badge, "", { size = 10, weight = "bold", color = "white", justify = "CENTER" })
	f.badge.t:SetPoint("CENTER")
	local over = CreateFrame("Frame", nil, f) -- the number lies on the bar
	over:SetAllPoints(f.health)
	over:SetFrameLevel(f.health:GetFrameLevel() + 3)
	f.value = UI.Text(over, "", { size = 10, weight = "bold", color = "white", justify = "RIGHT", width = 60 })
	f.value:SetShadowColor(0, 0, 0, .75)
	f.value:SetShadowOffset(1, -1)
	f.value:SetPoint("RIGHT", over, "RIGHT", -6, 0)
	if unit == "player" then
		f.mana = bar(f, 60, 4, "bar_thin") -- a druid's mana, in the shape of an animal
		f.mana:SetStatusBarColor(POWER.MANA[1], POWER.MANA[2], POWER.MANA[3])
		f.mana:Hide()
		-- what hits and heals you, over your picture, as the game reckons it
		if rawget(_G, "CombatFeedback_Initialize") then
			f.hits = CreateFrame("Frame", nil, f)
			f.hits:SetAllPoints(f.face)
			f.hits:SetFrameLevel(f:GetFrameLevel() + 5)
			f.hits.t = f.hits:CreateFontString(nil, "OVERLAY", "NumberFontNormalHuge")
			f.hits.t:SetPoint("CENTER")
			f.hits.t:Hide()
			CombatFeedback_Initialize(f.hits, f.hits.t, 24)
			f.hits:SetScript("OnUpdate", function(h, dt) if h.t:IsShown() then pcall(CombatFeedback_OnUpdate, h, dt) end end)
		end
	end
	return f
end

-- Small signs on the upper edge: who leads, a role, the PvP flag, rest, a ready check, a quest...
local GOLD, SILVER = { 1, .82, .32 }, { .78, .86, .95 }
local READY = { ready = { "check", { .35, .9, .5 } }, notready = { "close", { 1, .4, .34 } }, waiting = { "question", GOLD } }
local ask = function(k, ...) return H.Try(rawget(_G, k), ...) end
local function signs(f)
	local u, l = f.unit, {}
	local function add(glyph, c, words) l[#l + 1] = { glyph, c, words } end
	local ready = ask("GetReadyCheckStatus", u) or f.ready
	if READY[ready] then add(READY[ready][1], READY[ready][2]) end
	if ask("UnitIsQuestBoss", u) then add("exclaim", GOLD) end
	if ask("UnitIsGroupLeader", u) then add("star", GOLD) end
	local role = ask("UnitGroupRolesAssigned", u)
	if role == "TANK" then add("shield", { .5, .75, 1 }) elseif role == "HEALER" then add("plus", { .45, .95, .6 }) end
	local kind = ask("UnitClassification", u)
	if kind == "rare" or kind == "rareelite" then add("star", SILVER) end
	if ask("UnitIsPVPFreeForAll", u) then add("flag", GOLD)
	elseif ask("UnitIsPVP", u) then add("flag", ask("UnitFactionGroup", u) == "Horde" and { 1, .42, .36 } or { .45, .72, 1 }) end
	if u == "player" then
		if ask("IsResting") then add("moon", { .75, .82, 1 }) end
		local n = ask("IsInRaid") and ask("UnitInRaid", "player")
		local ok, _, _, group = pcall(rawget(_G, "GetRaidRosterInfo") or error, n or 0)
		if n and ok and H.Read(group) then add(nil, "white", "G" .. group) end
	else -- how much the game says you have of its attention, where that is switched on
		local c = f.host.TargetFrameContent
		local t = c and c.TargetFrameContentContextual and c.TargetFrameContentContextual.NumericalThreat
		if t and t:IsShown() and t.text then add(nil, "white", ask("strtrim", t.text:GetText() or "")) end
	end
	return l
end
local function chips(f)
	f.chips = f.chips or {}
	local l, at = signs(f), 15
	for i = 1, math.max(#l, #f.chips) do
		local c, d = f.chips[i], l[i]
		if d and not c then
			c = CreateFrame("Frame", nil, f)
			c:SetHeight(17)
			c:SetFrameLevel(f:GetFrameLevel() + 7)
			UI.Over(c, 8.5, .8, "small")
			c.g = UI.Glyph(c, "star", 11, "white")
			c.g:SetPoint("CENTER")
			c.t = UI.Text(c, "", { size = 9, weight = "bold", color = "white", justify = "CENTER" })
			c.t:SetPoint("CENTER")
			f.chips[i] = c
		end
		if c then c:SetShown(d ~= nil) end
		if d then
			c.g:SetShown(d[1] ~= nil)
			if d[1] then UI.SetGlyph(c.g, d[1]) UI.Paint(c.g, "SetVertexColor", d[2]) end
			c.t:SetText(d[3] or "")
			local w = d[3] and math.max(17, c.t:GetStringWidth() + 9) or 17
			c:SetWidth(w)
			c:ClearAllPoints()
			if f.flip then c:SetPoint("LEFT", f, "TOPLEFT", at, 0) else c:SetPoint("RIGHT", f, "TOPRIGHT", -at, 0) end
			at = at + w + 2
		end
	end
end

local function health(f)
	local u = f.unit
	local now, most = UnitHealth(u), UnitHealthMax(u)
	f.health:SetMinMaxValues(0, most)
	f.health:SetValue(now)
	onTheWay(f)
	if not f.value then return end
	if H.Try(UnitIsDeadOrGhost, u) then return f.value:SetText("Dead") end
	if H.Read(now) and H.Read(most) then
		f.value:SetText(u == "player" and BreakUpLargeNumbers(now) or most > 0 and ("%d%%"):format(math.ceil(now / most * 100)) or "")
	elseif u ~= "player" and rawget(_G, "UnitHealthPercent") and rawget(_G, "CurveConstants") then
		f.value:SetFormattedText("%.0f%%", UnitHealthPercent(u, true, CurveConstants.ScaleTo100))
	elseif not pcall(f.value.SetFormattedText, f.value, "%d", now) then
		f.value:SetText(AbbreviateNumbers and AbbreviateNumbers(now) or "")
	end
end
local function power(f)
	local u = f.unit
	local most = UnitPowerMax(u)
	f.power:SetShown(H.Read(most) ~= 0)
	f.power:SetMinMaxValues(0, most)
	f.power:SetValue(UnitPower(u))
	local ok, _, kind = pcall(UnitPowerType, u)
	local c = POWER[ok and H.Read(kind) or "MANA"] or POWER.MANA
	f.power:SetStatusBarColor(c[1], c[2], c[3])
	if f.power.cost then f.power.cost:SetMinMaxValues(0, most) end
	if u == "player" and f.combo then f.combo() end
	if f.mana then
		local mana = ok and H.Read(kind) and kind ~= "MANA" and H.Read(UnitPowerMax(u, 0))
		f.mana:SetShown(mana and mana > 0 or false)
		if mana and mana > 0 then f.mana:SetMinMaxValues(0, mana) f.mana:SetValue(UnitPower(u, 0)) end
	end
end
-- Combo points, as the game has them: five drops around the upper corner by the picture of your target, filled from above. They follow the edge of the
-- glass a little outside it, so they lie over nothing. Each is a bar of its own from one point to the next, so a hidden number fills them too
local DROP, AWAY, APART, CORNER = 14, 9, 14.5, 22 -- how large, how far from the edge, from one to the next; and the corner of the glass
local HERE = "Interface\\AddOns\\WoWMobile_HUD\\"
local function around(i) -- where the drop lies, from the upper left of the frame
	local r = CORNER + AWAY
	local turn = r * math.pi / 2 -- the way around the corner; what it is too short for goes on straight at both ends
	local at = (i - 1) * APART - (4 * APART - turn) / 2
	local x, y = W - CORNER, -CORNER
	if at < 0 then return x + at, y + r end
	if at > turn then return x + r, y - (at - turn) end
	return x + r * math.sin(at / r), y + r * math.cos(at / r)
end
-- one drop: the i-th point. drop.bar takes the number, drop:Flash() is the light when it arrives
function H.Gem(f, i, size)
	local d = CreateFrame("Frame", nil, f)
	d:SetSize(size, size)
	local under = d:CreateTexture(nil, "BACKGROUND")
	under:SetTexture(HERE .. "socket")
	under:SetAllPoints(d)
	d.bar = CreateFrame("StatusBar", nil, d)
	d.bar:SetSize(size - 1, size - 1)
	d.bar:SetPoint("CENTER")
	d.bar:SetStatusBarTexture(HERE .. "gem")
	d.bar:SetMinMaxValues(i - 1, i)
	-- it grows out of the drop and is gone
	d.flare = CreateFrame("Frame", nil, d)
	d.flare:SetPoint("CENTER")
	d.flare:SetFrameLevel(d.bar:GetFrameLevel() + 1)
	d.flare:Hide()
	local light = d.flare:CreateTexture(nil, "OVERLAY")
	light:SetTexture(HERE .. "flare")
	light:SetBlendMode("ADD")
	light:SetAllPoints(d.flare)
	d.flare:SetScript("OnShow", function(self) self.t = 0 self:SetSize(size, size) self:SetAlpha(1) end)
	d.flare:SetScript("OnUpdate", function(self, dt)
		self.t = self.t + dt
		local k = self.t / .4
		if k >= 1 then return self:Hide() end
		local wide = size * (1 + 1.5 * (1 - (1 - k) ^ 3))
		self:SetSize(wide, wide)
		self:SetAlpha((1 - k) ^ 1.5)
	end)
	function d:Flash() self.flare:Hide() self.flare:Show() end
	return d
end
local function points(f)
	if not f.gems then
		f.gems = {}
		for i = 1, 5 do
			f.gems[i] = H.Gem(f, i, DROP)
			f.gems[i]:SetPoint("CENTER", f, "TOPLEFT", around(i))
		end
	end
	local ok, n = pcall(rawget(_G, "GetComboPoints") or error, "player", "target")
	local most = H.Try(UnitPowerMax, "player", 4) or 0
	local shown = ok and H.Has(n) and most > 0 and (H.Read(n) or 1) > 0
	for i, d in ipairs(f.gems) do
		d:SetShown(shown and i <= most or false)
		if shown then d.bar:SetValue(n) end
		-- (not for the points that were there when you chose this target)
		if shown and f.had and H.Read(n) and i <= n and i > f.had then d:Flash() end
	end
	f.had = ok and H.Read(n) or nil
end
local function combo() if frames[2] and frames[2]:IsVisible() then points(frames[2]) end end
-- a cast begins, or one ends. Something instant in the middle of a cast changes nothing
local function cost(f, spell)
	local o, sum = f.power.cost, 0
	if not o then return end
	if spell then
		local list = C_Spell and H.Try(C_Spell.GetSpellPowerCost, spell)
		local kind = H.Try(UnitPowerType, f.unit)
		for _, c in ipairs(type(list) == "table" and list or {}) do if H.Read(c.type) == kind and H.Has(c.cost) then sum = c.cost break end end
	elseif H.Try(rawget(_G, "UnitCastingInfo"), f.unit) then return end
	o:SetValue(sum)
end
local function colour(u)
	if u == "player" then return GREEN end
	if H.Try(UnitIsPlayer, u) then
		local ok, _, class = pcall(UnitClass, u)
		class = ok and H.Read(class)
		local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
		if c then
			local k = math.min(c.r, c.g, c.b) > .8 and .68 or 1 -- (a priest is white: no number could be read on that)
			return { c.r * k, c.g * k, c.b * k }
		end
	end
	if H.Try(rawget(_G, "UnitIsTapDenied"), u) then return GRAY end
	return REACTION[H.Try(UnitReaction, u, "player") or 5] or GREEN
end
local function all(f)
	local u = f.unit
	if not H.Try(UnitExists, u) then return end
	local first, last = UnitName(u) -- players have two names here
	if H.Has(last) and H.Read(last) ~= "" then f.title:SetFormattedText("%s %s", first, last) else f.title:SetText(first) end
	if f.badge then
		local n, kind = H.Try(UnitLevel, u), H.Try(UnitClassification, u)
		f.badge.t:SetText(n and (n < 1 and "??" or n .. ((kind == "elite" or kind == "rareelite" or kind == "worldboss") and "+" or "")) or "")
		f.badge:SetWidth(math.max(22, f.badge.t:GetStringWidth() + 10))
		f.badge:SetShown(n ~= nil and n ~= 0)
		chips(f)
	end
	pcall(SetPortraitTexture, f.face, u)
	if f.flip then f.face:SetTexCoord(1, 0, 0, 1) end -- the two look at each other
	local c = colour(u)
	f.health:SetStatusBarColor(c[1], c[2], c[3])
	local mark = H.Try(GetRaidTargetIndex, u)
	f.mark:SetShown(mark ~= nil)
	if mark and SetRaidTargetIconTexture then SetRaidTargetIconTexture(f.mark, mark) end
	-- red around you: you are in a fight. Around an enemy: how much it is after you, from yellow to red
	local t = u ~= "player" and ask("UnitThreatSituation", "player", u) or u == "player" and H.Try(UnitAffectingCombat, u) and 3 or 0
	local c2 = THREAT[t] or THREAT[0]
	f.ring:SetVertexColor(c2[1], c2[2], c2[3])
	health(f) power(f)
	if f == frames[2] then points(f) end
end

local function each(fn, u) for _, f in ipairs(frames) do if f:IsVisible() and (u == nil or f.unit == u) then fn(f) end end end
-- What of the game's we hide, piece by piece. Its buffs and debuffs of a target lie in the same frame as its artwork: those stay
local ABOVE = { "PvpBackgroundIcon", "HighLevelTexture", "LeaderIcon", "GuideIcon", "RaidTargetIcon", "BossIcon", "QuestIcon", "PvpIcon", "PrestigePortrait", "PetBattleIcon", "PrestigeBadge", "NumericalThreat" }
local lowered = {}
local function hide(host)
	if host == PlayerFrame then H.Fade("units", host.PlayerFrameContainer) H.Fade("units", host.PlayerFrameContent)
	elseif host.TargetFrameContent then
		local c, art = host.TargetFrameContent, host.TargetFrameContainer.FrameTexture
		H.Fade("units", host.TargetFrameContainer) H.Fade("units", c.TargetFrameContentMain)
		for _, k in ipairs(ABOVE) do if c.TargetFrameContentContextual then H.Fade("units", c.TargetFrameContentContextual[k]) end end
		-- the game hangs those buffs from its artwork, a little inside it: that goes a bit lower, so that they begin under the glass
		if art and not lowered[art] then
			pcall(function() -- (should the game not allow it, they only begin a little higher)
				if art:GetNumPoints() ~= 1 then return end
				local p, rel, rp, x, y = art:GetPoint(1)
				art:SetPoint(p, rel, rp, x, y + (host.buffsOnTop and 9 or -13))
				lowered[art] = { p, rel, rp, x, y }
			end)
		end
	elseif host == rawget(_G, "PetFrame") then
		for _, n in ipairs({ "PetPortrait", "PetFrameTexture", "PetFrameFlash", "PetAttackModeTexture", "PetFrameHealthBar", "PetFrameManaBar" }) do H.Fade("units", rawget(_G, n)) end
		local name = rawget(_G, "PetName") -- in a frame of its own, with the numbers of hits
		if name and name:GetParent() ~= host then H.Fade("units", name:GetParent()) else H.Fade("units", name) end
	else for _, k in ipairs({ "Portrait", "FrameTexture", "Name", "HealthBar", "ManaBar" }) do H.Fade("units", host[k]) end end
end
local function fade()
	for _, f in ipairs(frames) do hide(f.host) settle(f) end
	local c = rawget(_G, "ComboFrame") -- the game's combo points, around the picture
	for _, b in ipairs(c and type(c.ComboPoints) == "table" and c.ComboPoints or {}) do H.Bare("units", b) end
end
local function add(unit, host, flip, spec)
	if not host or not host.GetFrameLevel then return end
	local f = build(unit, host, flip, spec)
	frames[#frames + 1] = f
	f:SetScript("OnShow", all)
	if spec then -- the game tells nothing of these by itself: they are looked at while they are there
		local wait = 0
		f:SetScript("OnUpdate", function(_, dt) wait = wait + dt if wait > .15 then wait = 0 all(f) end end)
	end
end
-- the numbers and words of hits, in our letters and never wider than your picture
local function fit(t)
	local words = H.Read(t:GetText())
	local n = type(words) == "string" and #words or 4
	local size = n <= 3 and 20 or n <= 4 and 17 or n <= 6 and 13 or 11
	t:SetFont(H.Letters(), size, "OUTLINE")
	if t.SetTextHeight then t:SetTextHeight(size) end
end
H.Part({
	id = "units", name = "You and your target", about = "With your pet, focus and target's target", glyph = "person",
	on = function()
		local p, t = rawget(_G, "PlayerFrame"), rawget(_G, "TargetFrame")
		if not (p and p.PlayerFrameContainer and p.PlayerFrameContent and t and t.TargetFrameContainer and t.TargetFrameContent and t.TargetFrameContent.TargetFrameContentMain) then return false end
		if not frames[1] then
			add("player", p)
			add("target", t, true)
			frames[1].combo = combo
			add("targettarget", t.totFrame, nil, SMALL)
			add("pet", rawget(_G, "PetFrame"), nil, SMALL)
			local o = rawget(_G, "FocusFrame")
			if o and o.TargetFrameContainer and o.TargetFrameContent then
				add("focus", o, true)
				add("focustarget", o.totFrame, nil, SMALL)
			end
		end
		for _, f in ipairs(frames) do f:Show() end
		fade()
		local function on(events, fn) for e in events:gmatch("%S+") do app:RegisterEvent(e, function(u) each(fn, u) end) end end
		on("UNIT_HEALTH UNIT_MAXHEALTH", health)
		on("UNIT_HEAL_PREDICTION UNIT_ABSORB_AMOUNT_CHANGED UNIT_HEAL_ABSORB_AMOUNT_CHANGED", onTheWay)
		app:RegisterEvent("UNIT_SPELLCAST_START", function(u, _, spell) if u == "player" then cost(frames[1], spell) end end)
		for e in ("UNIT_SPELLCAST_STOP UNIT_SPELLCAST_FAILED UNIT_SPELLCAST_INTERRUPTED UNIT_SPELLCAST_SUCCEEDED"):gmatch("%S+") do app:RegisterEvent(e, function(u) if u == "player" then cost(frames[1]) end end) end
		on("UNIT_POWER_UPDATE UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER", power)
		on("UNIT_NAME_UPDATE UNIT_LEVEL UNIT_PORTRAIT_UPDATE UNIT_FACTION UNIT_FLAGS UNIT_CONNECTION UNIT_CLASSIFICATION_CHANGED", all)
		local function whole() each(all) end
		app:RegisterEvent("PLAYER_TARGET_CHANGED", function() if frames[2] then frames[2].had = nil end whole() end)
		for e in ("COMBO_TARGET_CHANGED PLAYER_FOCUS_CHANGED PLAYER_LEVEL_UP PORTRAITS_UPDATED RAID_TARGET_UPDATE PLAYER_REGEN_DISABLED PLAYER_ALIVE PLAYER_UNGHOST PLAYER_DEAD PLAYER_UPDATE_RESTING PLAYER_FLAGS_CHANGED GROUP_ROSTER_UPDATE PARTY_LEADER_CHANGED PLAYER_ROLES_ASSIGNED UNIT_THREAT_SITUATION_UPDATE UNIT_THREAT_LIST_UPDATE"):gmatch("%S+") do app:RegisterEvent(e, whole) end
		-- a ready check: the answers stay for a moment after it, as the game does it
		for e in ("READY_CHECK READY_CHECK_CONFIRM"):gmatch("%S+") do app:RegisterEvent(e, function() for _, f in ipairs(frames) do f.ready = ask("GetReadyCheckStatus", f.unit) end whole() end) end
		app:RegisterEvent("READY_CHECK_FINISHED", function() app:After(6, function() for _, f in ipairs(frames) do f.ready = nil end whole() end) end)
		app:RegisterEvent("UNIT_COMBAT", function(u, ...) local h = frames[1].hits if u == "player" and h and H.running.units then pcall(CombatFeedback_OnCombatEvent, h, ...) fit(h.t) end end)
		whole()
	end,
	off = function()
		for _, f in ipairs(frames) do f:Hide() end
		for art, p in pairs(lowered) do pcall(art.SetPoint, art, unpack(p)) end
		lowered = {}
		H.Unblank("units")
	end,
	refresh = function() fade() each(all) end,
	peace = function() each(all) end,
})
H.frames = frames

---------------------------------------------------------------------------
-- Cast bars. The game's own runs on unseen, with its times, its place in Edit Mode and its fading; ours shows what it says
---------------------------------------------------------------------------
local CASTS = { "PlayerCastingBarFrame", "TargetFrameSpellBar", "FocusFrameSpellBar", "PetCastingBarFrame" }
local KIND = { channel = { .36, .86, .52 }, uninterruptable = { .62, .66, .7 }, interrupted = { 1, .4, .34 } } -- the others in the blue of the phone
local casts = {}
local function follow(o, dt)
	local g = o.game
	o.line:SetMinMaxValues(g:GetMinMaxValues())
	o.line:SetValue(g:GetValue())
	o.wait = (o.wait or 0) - dt
	if o.wait > 0 then return end
	o.wait = .08
	local c = KIND[H.Read(g.barType) or ""] or { .5, .88, 1 }
	o.line:SetStatusBarColor(c[1], c[2], c[3])
	if g.Text then pcall(o.t.SetText, o.t, g.Text:GetText()) end
	if g.Icon then pcall(o.icon.SetTexture, o.icon, g.Icon:GetTexture()) end
	local _, most = g:GetMinMaxValues()
	most = H.Read(most)
	local now = H.Read(g:GetValue())
	local left = type(most) == "number" and type(now) == "number" and (H.Read(g.channeling) and now or H.Read(g.casting) and most - now)
	o.left:SetText(left and ("%.1f"):format(math.max(0, left)) or "")
end
local function castbar(g)
	local w = math.max(156, (H.Try(g.GetWidth, g) or 150) + 8)
	local o = CreateFrame("Frame", nil, g)
	o.game = g
	o:SetSize(w, 30)
	o:SetPoint("TOP", g, "TOP", 0, 8)
	o:SetFrameLevel(g:GetFrameLevel() + 3)
	UI.Over(o, 11)
	o.icon = o:CreateTexture(nil, "ARTWORK")
	o.icon:SetSize(22, 22)
	o.icon:SetPoint("LEFT", o, "LEFT", 4, 0)
	o.icon:SetTexCoord(.07, .93, .07, .93)
	masked(o, o.icon, "Interface\\AddOns\\WoWMobile\\Media\\glass\\tile_mask"):SetAllPoints(o.icon)
	local edge = o:CreateTexture(nil, "OVERLAY")
	edge:SetTexture("Interface\\AddOns\\WoWMobile\\Media\\glass\\icon")
	edge:SetAllPoints(o.icon)
	o.left = UI.Text(o, "", { size = 10, weight = "medium", color = "white", justify = "RIGHT", width = 28 })
	o.left:SetPoint("RIGHT", o, "TOPRIGHT", -10, -11)
	o.t = UI.Text(o, "", { size = 12, weight = "medium", color = "white", width = w - 31 - 42 })
	o.t:SetPoint("LEFT", o, "TOPLEFT", 31, -11)
	o.bar, o.x = w - 41, 31
	o.line = bar(o, 20, 5, "bar_thin")
	o:SetScript("OnUpdate", follow)
	o:SetScript("OnShow", function() o.wait = 0 if H.running.casts then H.Bare("casts", g) end follow(o, 0) end)
	return o
end
local function castbars()
	local any = false
	for _, n in ipairs(CASTS) do
		local g = rawget(_G, n)
		if g and g.GetMinMaxValues and g.GetStatusBarTexture then
			any = true
			casts[g] = casts[g] or castbar(g)
			H.Bare("casts", g)
			for _, k in ipairs({ "Text", "CastTimeText", "CastTargetNameText" }) do H.Fade("casts", g[k]) end
			casts[g]:Show()
		end
	end
	return any
end
H.casts = casts
H.Part({
	id = "casts", name = "Cast bars", about = "Yours, your target's and your pet's", glyph = "timer",
	on = castbars,
	off = function() for _, o in pairs(casts) do o:Hide() end H.Unblank("casts") end,
	refresh = castbars,
})
