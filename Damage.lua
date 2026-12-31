-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The windows of the addon Details, on glass: its bars with round ends, in our letters. Only how it looks here is changed, never its settings.
local _, H = ...
if H.old then return end
local app, UI = H.app, WoWMobile.UI
local panes, rows, hooked = {}, {}, false
local BAR = "Interface\\AddOns\\WoWMobile_HUD\\row"
local function each(fn)
	for i = 1, 10 do
		local f = rawget(_G, "DetailsBaseFrame" .. i)
		if f and f.instance and f:IsShown() then fn(f, f.instance, i) end
	end
end
local function clear(i) -- its dark background
	if not H.running.damage and not H.starting then return end
	for _, f in ipairs({ i.baseframe or false, i.bgdisplay or false, i.baseframe and i.baseframe.titleBar or false }) do if f and f.SetBackdropColor then f:SetBackdropColor(0, 0, 0, 0) end end
end
local function words(b)
	for _, k in ipairs({ "lineText1", "lineText2", "lineText3", "lineText4" }) do if type(b[k]) == "table" then H.Font("damage", b[k], "") end end
end
local function draw()
	each(function(f, i, n)
		if not panes[f] then
			local p = CreateFrame("Frame", nil, f)
			local top = f.titleBar or f
			p:SetPoint("TOPLEFT", top, "TOPLEFT", -4, 0)
			p:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
			UI.Over(p, 16, .54)
			panes[f] = p
		end
		panes[f]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 4, (H.Read(f:GetBottom()) or 99) < 9 and -30 or -4) -- (at the edge of the screen it goes on beyond it)
		panes[f]:Show()
		clear(i)
		local top = f.cabecalho or {} -- the dark strip of its title, whatever its skin
		for _, t in ipairs({ top.top_bg or false, top.ball or false, top.ball_r or false, top.emenda or false, f.titleBar and f.titleBar.texture or false }) do H.Blank("damage", f, t) end
		for k = 1, 40 do
			local b = rawget(_G, "DetailsBarra_" .. n .. "_" .. k)
			if not b then break end
			words(b)
			if not rows[b] and b.CreateMaskTexture and type(b.textura) == "table" and b.statusbar then
				local m = b.statusbar:CreateMaskTexture()
				m:SetTexture(BAR, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
				m:SetAllPoints(b.statusbar)
				rows[b] = { mask = m }
			end
			if rows[b] and not rows[b].on then b.textura:AddMaskTexture(rows[b].mask) rows[b].on = true end
		end
	end)
end
H.Part({
	id = "damage", name = "Damage", about = "The windows of Details", glyph = "signal",
	on = function()
		local D = rawget(_G, "Details")
		if type(D) ~= "table" or not rawget(_G, "DetailsBaseFrame1") then return false end
		H.starting = true
		draw()
		H.starting = nil
		if not hooked and hooksecurefunc then
			hooked = true
			for _, k in ipairs({ "SetBackgroundAlpha", "SetBackgroundColor" }) do if type(D[k]) == "function" then hooksecurefunc(D, k, function(i) if type(i) == "table" and H.running.damage then clear(i) end end) end end
			for _, k in ipairs({ "InstanceRefreshRows", "ChangeSkin" }) do if type(D[k]) == "function" then hooksecurefunc(D, k, function() if H.running.damage then app:After(.1, function() if H.running.damage then draw() end end) end end) end end
		end
	end,
	off = function()
		for _, p in pairs(panes) do p:Hide() end
		for b, r in pairs(rows) do if r.on then b.textura:RemoveMaskTexture(r.mask) r.on = nil end end
		each(function(_, i) if type(i.SetBackgroundAlpha) == "function" then pcall(i.SetBackgroundAlpha, i) end end)
		H.Unglass("damage")
	end,
	refresh = draw,
})
