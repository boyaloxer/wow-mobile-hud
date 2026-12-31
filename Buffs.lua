-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Buffs and debuffs on you, under glass
local _, H = ...
if H.old then return end
local app = H.app
local function draw()
	for _, n in ipairs({ "BuffFrame", "DebuffFrame" }) do
		local f = rawget(_G, n)
		for _, b in ipairs(f and type(f.auraFrames) == "table" and f.auraFrames or {}) do H.Glass("buffs", b) end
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
	off = function() H.Unglass("buffs") end,
	refresh = draw,
})
