-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The minimap: a glass ring around it, the place and the time on a bar of glass, and its small buttons as drops with a symbol
local _, H = ...
if H.old then return end
local UI = WoWMobile.UI
local ring, pill, cycle
local function G(n) return rawget(_G, n) end

local function texts(f) -- the words a frame holds
	for _, r in ipairs(f and f.GetRegions and { f:GetRegions() } or {}) do if H.Try(r.GetObjectType, r) == "FontString" then H.Font("map", r, "") end end
end
local function draw()
	local c = G("MinimapCluster") or {}
	ring:SetSize(Minimap:GetWidth() * 1.07, Minimap:GetHeight() * 1.07)
	H.Fade("map", G("MinimapCompassTexture")) H.Fade("map", G("MinimapBorder"))
	local zone = c.ZoneTextButton or G("MinimapZoneTextButton")
	if zone and pill then
		H.Fade("map", zone.StateTexture) H.Fade("map", zone.AddTexture) H.Fade("map", c.BorderTop)
		H.Font("map", G("MinimapZoneText"), "")
		H.Font("map", G("TimeManagerClockTicker"), "")
	end
	local find = c.Tracking and c.Tracking.Button
	if find then H.Fade("map", c.Tracking.Background) H.Bare("map", find) H.Drop("map", find, "search", 19) end
	local day = G("GameTimeFrame")
	if day and day.StateTexture then H.Bare("map", day) H.Drop("map", day, "calendar", 19) end
	local addons = G("AddonCompartmentFrame")
	if addons and addons.StateTexture then
		H.Bare("map", addons)
		local d = H.Drop("map", addons, nil, 19)
		if d then d:SetFrameLevel(math.max(0, addons:GetFrameLevel() - 1)) end -- its number stays, over the drop
		texts(addons)
	end
	local box = c.MinimapContainer
	if box and box.GetChildren then
		texts(box.PlayerCoords)
		for _, f in ipairs({ box:GetChildren() }) do
			local at = type(f.Background) == "table" and f.Background.GetAtlas and H.Try(f.Background.GetAtlas, f.Background)
			if type(at) == "string" and at:lower():find("daycycle") then -- sun and moon keep their picture, in our ring
				for _, r in ipairs({ f:GetRegions() }) do
					local a = r.GetAtlas and H.Try(r.GetAtlas, r)
					if type(a) == "string" and a:lower():find("frame%-cycle") then H.Fade("map", r) end
				end
				if not cycle then
					cycle = CreateFrame("Frame", nil, f)
					cycle:SetAllPoints(f.Background)
					cycle:SetFrameLevel(f:GetFrameLevel() + 2)
					UI.GlassRing(cycle, 36):SetPoint("CENTER")
				end
				cycle:Show()
			end
		end
	end
end
H.Part({
	id = "map", name = "Minimap", about = "With its bar and buttons", glyph = "circle",
	on = function()
		if not Minimap then return false end
		local c = G("MinimapCluster") or {}
		if not ring then
			ring = Minimap:CreateTexture(nil, "OVERLAY")
			ring:SetTexture("Interface\\AddOns\\WoWMobile_HUD\\ring")
			ring:SetPoint("CENTER", Minimap, "CENTER", 0, 0)
			local zone = c.ZoneTextButton or G("MinimapZoneTextButton")
			if zone then
				pill = CreateFrame("Frame", nil, zone)
				pill:SetPoint("TOPLEFT", zone, "TOPLEFT", 3, -1)
				pill:SetPoint("BOTTOMRIGHT", zone, "BOTTOMRIGHT", -3, 1)
				pill:SetFrameLevel(math.max(0, zone:GetFrameLevel() - 1)) -- under the words
				UI.Over(pill, 11, .62, "small")
			end
		end
		ring:Show()
		if pill then pill:Show() end
		draw()
	end,
	off = function()
		if ring then ring:Hide() end
		if pill then pill:Hide() end
		if cycle then cycle:Hide() end
		H.NoDrops("map")
		H.Unglass("map")
	end,
	refresh = draw,
})
