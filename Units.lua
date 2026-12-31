-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Your frame and your target's. Ours is a child of the game's frame, so it comes and goes with it, and a click goes through to the real one.
local _, H = ...
if H.old then return end
local app, UI = H.app, WoWMobile.UI
-- the size of the box Edit Mode draws around either frame: the glass fills it, so what lines up there lines up here
local W, HIGH, BAR, X = 195, 69, 116, 66
local AT = "Interface\\AddOns\\WoWMobile_HUD\\"
local GREEN, GRAY = { .24, .78, .42 }, { .55, .55, .55 }
local REACTION = { { .9, .26, .22 }, { .9, .26, .22 }, { .95, .5, .2 }, { .96, .8, .25 } } -- hated to neutral; friends are green
local POWER = { MANA = { .27, .55, .98 }, RAGE = { .9, .26, .22 }, ENERGY = { .98, .8, .22 }, FOCUS = { .95, .55, .28 } }
local frames = {}

local function masked(f, t, file)
	local m = f:CreateMaskTexture()
	m:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
	t:AddMaskTexture(m)
	return m
end
local function bar(f, y, high, file)
	local b = CreateFrame("StatusBar", nil, f)
	b:SetSize(BAR, high)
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
local function build(unit, host, art, flip)
	local f = CreateFrame("Frame", nil, host)
	f:SetSize(W, HIGH)
	local box = host.Selection -- (the game's artwork lies differently in the two)
	if type(box) == "table" and (H.Try(box.GetWidth, box) or 0) > 100 then f:SetPoint("CENTER", box, "CENTER", 0, 0)
	else f:SetPoint("TOP", art or host, "TOP", 0, art and 0 or -18) end
	f:SetFrameLevel(host:GetFrameLevel() + 4)
	f.flip = flip
	f.unit, f.x = unit, flip and W - X - BAR or X
	UI.Over(f, 22)
	local px = flip and W - 34.5 or 34.5
	f.face = f:CreateTexture(nil, "ARTWORK")
	f.face:SetSize(51, 51)
	f.face:SetPoint("CENTER", f, "TOPLEFT", px, -HIGH / 2)
	masked(f, f.face, "Interface\\AddOns\\WoWMobile\\Media\\circle"):SetAllPoints(f.face)
	f.ring = UI.GlassRing(f, 55)
	f.ring:SetPoint("CENTER", f.face, "CENTER", 0, 0)
	f.mark = f:CreateTexture(nil, "OVERLAY", nil, 6) -- skull, cross...
	f.mark:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
	f.mark:SetSize(20, 20)
	f.mark:SetPoint("CENTER", f.face, "TOP", 0, 0)
	f.badge = CreateFrame("Frame", nil, f)
	f.badge:SetSize(24, 15)
	f.badge:SetPoint("CENTER", f.face, "BOTTOM", flip and 17 or -17, 5)
	f.badge:SetFrameLevel(f:GetFrameLevel() + 6)
	UI.Box(f.badge, 7, { .03, .05, .06 }, .92)
	f.badge.t = UI.Text(f.badge, "", { size = 10, weight = "bold", color = "white", justify = "CENTER" })
	f.badge.t:SetPoint("CENTER")
	f.title = UI.Text(f, "", { size = 13, weight = "bold", color = "white", width = BAR })
	f.title:SetPoint("LEFT", f, "TOPLEFT", f.x, -19)
	f.health, f.power = bar(f, 30, 14, "bar"), bar(f, 49, 8, "bar_thin")
	local over = CreateFrame("Frame", nil, f) -- the number lies on the bar
	over:SetAllPoints(f.health)
	over:SetFrameLevel(f.health:GetFrameLevel() + 3)
	f.value = UI.Text(over, "", { size = 10, weight = "bold", color = "white", justify = "RIGHT", width = 60 })
	f.value:SetFont((f.value:GetFont()), 10, "OUTLINE") -- readable on a white bar too
	f.value:SetPoint("RIGHT", over, "RIGHT", -6, 0)
	return f
end

local function health(f)
	local u = f.unit
	local now, most = UnitHealth(u), UnitHealthMax(u)
	f.health:SetMinMaxValues(0, most)
	f.health:SetValue(now)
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
	local n, kind = H.Try(UnitLevel, u), H.Try(UnitClassification, u)
	f.badge.t:SetText(n and (n < 1 and "??" or n .. ((kind == "elite" or kind == "rareelite") and "+" or "")) or "")
	f.badge:SetWidth(math.max(22, f.badge.t:GetStringWidth() + 10))
	f.badge:SetShown(n ~= nil and n ~= 0)
	pcall(SetPortraitTexture, f.face, u)
	if f.flip then f.face:SetTexCoord(1, 0, 0, 1) end -- the two look at each other
	local c = colour(u)
	f.health:SetStatusBarColor(c[1], c[2], c[3])
	local mark = H.Try(GetRaidTargetIndex, u)
	f.mark:SetShown(mark ~= nil)
	if mark and SetRaidTargetIconTexture then SetRaidTargetIconTexture(f.mark, mark) end
	if H.Try(UnitAffectingCombat, u) then f.ring:SetVertexColor(1, .42, .34) else f.ring:SetVertexColor(1, 1, 1) end
	health(f) power(f)
end

local function each(fn, u) for _, f in ipairs(frames) do if f:IsShown() and (u == nil or f.unit == u) then fn(f) end end end
local function fade()
	local p, t = PlayerFrame, TargetFrame
	H.Fade("units", p.PlayerFrameContainer) H.Fade("units", p.PlayerFrameContent)
	H.Fade("units", t.TargetFrameContainer) H.Fade("units", t.TargetFrameContent)
end
H.Part({
	id = "units", name = "You and your target", about = "Both frames in glass", glyph = "person",
	on = function()
		local p, t = rawget(_G, "PlayerFrame"), rawget(_G, "TargetFrame")
		if not (p and p.PlayerFrameContainer and p.PlayerFrameContent and t and t.TargetFrameContainer and t.TargetFrameContent) then return false end
		if not frames[1] then
			frames[1] = build("player", p, p.PlayerFrameContainer.FrameTexture)
			frames[2] = build("target", t, t.TargetFrameContainer.FrameTexture, true)
		end
		for _, f in ipairs(frames) do f:Show() end
		fade()
		local function on(events, fn) for e in events:gmatch("%S+") do app:RegisterEvent(e, function(u) each(fn, u) end) end end
		on("UNIT_HEALTH UNIT_MAXHEALTH", health)
		on("UNIT_POWER_UPDATE UNIT_POWER_FREQUENT UNIT_MAXPOWER UNIT_DISPLAYPOWER", power)
		on("UNIT_NAME_UPDATE UNIT_LEVEL UNIT_PORTRAIT_UPDATE UNIT_FACTION UNIT_FLAGS UNIT_CONNECTION", all)
		local function whole() each(all) end
		for e in ("PLAYER_TARGET_CHANGED PLAYER_LEVEL_UP PORTRAITS_UPDATED RAID_TARGET_UPDATE PLAYER_REGEN_DISABLED PLAYER_ALIVE PLAYER_UNGHOST PLAYER_DEAD"):gmatch("%S+") do app:RegisterEvent(e, whole) end
		whole()
	end,
	off = function() for _, f in ipairs(frames) do f:Hide() end end,
	refresh = function() fade() each(all) end,
	peace = function() each(all) end,
})
H.frames = frames
