-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The minimap: a glass ring around it, and its bar with the place and the time on glass
local _, H = ...
if H.old then return end
local UI = WoWMobile.UI
local ring, pill
local fonts = {}

local function font(t) -- our letters, in the size it has. What they were is kept
	if not t or not t.GetFont then return end
	if not fonts[t] then fonts[t] = { t:GetFont() } end
	pill.sample = pill.sample or UI.Text(pill, "", { size = 12, weight = "medium" })
	t:SetFont((pill.sample:GetFont()), fonts[t][2] or 12, "")
end
local function draw()
	local cluster = rawget(_G, "MinimapCluster") or {}
	ring:SetSize(Minimap:GetWidth() * 1.07, Minimap:GetHeight() * 1.07)
	H.Fade("map", rawget(_G, "MinimapCompassTexture"))
	H.Fade("map", rawget(_G, "MinimapBorder"))
	if cluster.BorderTop then
		H.Fade("map", cluster.BorderTop)
		font(rawget(_G, "MinimapZoneText"))
		font(rawget(_G, "TimeManagerClockTicker"))
	end
end
H.Part({
	id = "map", name = "Minimap", about = "With a glass edge and bar", glyph = "circle",
	on = function()
		if not Minimap then return false end
		local cluster = rawget(_G, "MinimapCluster") or {}
		if not ring then
			ring = Minimap:CreateTexture(nil, "OVERLAY")
			ring:SetTexture("Interface\\AddOns\\WoWMobile_HUD\\ring")
			ring:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
			pill = CreateFrame("Frame", nil, cluster.BorderTop and MinimapCluster or Minimap)
			if cluster.BorderTop then
				pill:SetPoint("TOPLEFT", cluster.BorderTop, "TOPLEFT", -4, 3)
				pill:SetPoint("BOTTOMRIGHT", cluster.BorderTop, "BOTTOMRIGHT", 4, -3)
				pill:SetFrameLevel(MinimapCluster:GetFrameLevel()) -- under the words
				UI.Over(pill, 11, .6, "small")
			end
		end
		ring:Show() pill:Show()
		draw()
	end,
	off = function()
		if ring then ring:Hide() pill:Hide() end
		for t, f in pairs(fonts) do if f[1] then t:SetFont(f[1], f[2], f[3]) end end
		fonts = {}
	end,
	refresh = draw,
})
