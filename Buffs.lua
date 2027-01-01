-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Buffs and debuffs on you, under glass
local _, H = ...
if H.old then return end
local app = H.app
-- The game puts a colored box around a debuff and around a weapon's enchant. Here the glass itself has that color: red, or that of what it takes to
-- get rid of it. The game picks its box anew whenever something changes, so we look then.
local GLOW, RED, VIOLET = "Interface\\AddOns\\WoWMobile_HUD\\glow", { 1, .2, .16 }, { .72, .42, 1 }
local KIND = { magic = { .3, .62, 1 }, curse = VIOLET, disease = { .85, .55, .2 }, poison = { .3, .88, .36 } }
local lit, heard = {}, {} -- button -> its light; boxes we listen to
local function color(b)
	if b.TempEnchantBorder and H.Try(b.TempEnchantBorder.IsShown, b.TempEnchantBorder) then return VIOLET end
	if not (b.DebuffBorder and H.Try(b.DebuffBorder.IsShown, b.DebuffBorder)) then return nil end
	local atlas = H.Try(b.DebuffBorder.GetAtlas, b.DebuffBorder)
	return type(atlas) == "string" and KIND[atlas:lower():match("border%-(%a+)") or ""] or RED
end
local function light(b)
	local s, t = H.skins[b], lit[b]
	if not s or not t then return end
	local c = s.on and color(b)
	t:SetShown(c and true or false)
	if c then
		t:SetVertexColor(c[1], c[2], c[3], .9)
		s.edge:SetVertexColor(.45 + c[1] * .55, .45 + c[2] * .55, .45 + c[3] * .55) -- its shine keeps some white
	else s.edge:SetVertexColor(1, 1, 1) end
end
local function tint(b)
	local s = H.Glass("buffs", b)
	if not s then return end
	if not lit[b] then
		lit[b] = b:CreateTexture(nil, "OVERLAY", nil, 0)
		lit[b]:SetTexture(GLOW)
		lit[b]:SetAllPoints(s.icon)
	end
	for _, k in ipairs({ "DebuffBorder", "TempEnchantBorder" }) do
		local t = b[k]
		if type(t) == "table" then
			H.Blank("buffs", b, t)
			if not heard[t] then heard[t] = true for _, f in ipairs({ "Show", "Hide", "SetShown", "SetAtlas" }) do if type(t[f]) == "function" then hooksecurefunc(t, f, function() light(b) end) end end end
		end
	end
	light(b)
end
local function draw()
	for _, n in ipairs({ "BuffFrame", "DebuffFrame" }) do
		local f = rawget(_G, n)
		for _, b in ipairs(f and type(f.auraFrames) == "table" and f.auraFrames or {}) do tint(b) end
	end
end
H.Part({
	id = "buffs", name = "Buffs", about = "The ones on you", glyph = "star",
	on = function()
		local f = rawget(_G, "BuffFrame")
		if not f or type(f.auraFrames) ~= "table" then return false end
		draw()
		app:RegisterEvent("WEAPON_ENCHANT_CHANGED", function() if H.running.buffs then draw() end end)
	end,
	off = function() H.Unglass("buffs") for b in pairs(lit) do light(b) end end,
	refresh = draw,
})
