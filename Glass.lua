-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- What the bars, the buffs and the bags share: a game icon under glass, and glass behind a group of them. The buttons stay the game's own, with
-- their keys, macros and clicks. Nothing is ever written into them: what we made for each is kept in a table here.
local _, H = ...
if H.old then return end
local UI = WoWMobile.UI
local GLASS = "Interface\\AddOns\\WoWMobile\\Media\\glass\\"
local skins, fonts = {}, {}

-- our letters in the size it had
function H.Font(part, t, flags, size)
	if not t or not t.GetFont or not t.SetFont then return end
	fonts[part] = fonts[part] or {}
	if not fonts[part][t] then
		local file, was, how = t:GetFont()
		if not file then return end
		fonts[part][t] = { file, was, how }
	end
	H.letters = H.letters or UI.Text(CreateFrame("Frame"), "", { size = 12, weight = "medium" })
	t:SetFont((H.letters:GetFont()), size or fonts[part][t][2] or 12, flags or "OUTLINE")
end

local ART = { "NormalTexture", "FloatingBG", "SlotBackground", "SlotArt", "Border", "IconBorder" }
-- b: the button; empty: also show where one without a picture is
function H.Glass(part, b, empty)
	local icon = b and (b.icon or b.Icon)
	if type(icon) ~= "table" or not icon.SetTexCoord or b.IsForbidden and b:IsForbidden() then return end
	local s = skins[b]
	if not s then
		s = { icon = icon, part = part }
		skins[b] = s
		s.mask = b:CreateMaskTexture()
		s.mask:SetTexture(GLASS .. "tile_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		s.mask:SetAllPoints(icon)
		s.under = b:CreateTexture(nil, "BACKGROUND", nil, -6)
		s.under:SetTexture(GLASS .. "tile_mask")
		s.under:SetVertexColor(1, 1, 1, .08)
		s.under:SetAllPoints(icon)
		s.edge = b:CreateTexture(nil, "OVERLAY", nil, 1)
		s.edge:SetTexture(GLASS .. "icon")
		s.edge:SetAllPoints(icon)
	end
	if not s.on then
		s.on, s.coords, s.masks = true, { icon:GetTexCoord() }, {}
		for _, k in ipairs({ "IconMask", "SquareMask" }) do
			if b[k] and icon.RemoveMaskTexture then icon:RemoveMaskTexture(b[k]) s.masks[#s.masks + 1] = b[k] end
		end
		icon:AddMaskTexture(s.mask)
		icon:SetTexCoord(.07, .93, .07, .93)
	end
	s.edge:Show()
	s.under:SetShown(empty and true or false)
	for _, k in ipairs(ART) do if b[k] then H.Fade(part, b[k]) end end
	H.Fade(part, b.GetNormalTexture and b:GetNormalTexture())
	-- the keys keep the game's letters: it shows a dot there that ours haven't got
	H.Font(part, b.Count or b.count) H.Font(part, b.Duration or b.duration)
	return s
end
function H.Unglass(part)
	for _, s in pairs(skins) do
		if s.part == part and s.on then
			s.on = nil
			s.icon:RemoveMaskTexture(s.mask)
			for _, m in ipairs(s.masks) do s.icon:AddMaskTexture(m) end
			s.icon:SetTexCoord(unpack(s.coords))
			s.edge:Hide() s.under:Hide()
		end
	end
	for t, f in pairs(fonts[part] or {}) do t:SetFont(f[1], f[2], f[3] or "") end
	fonts[part] = nil
end

-- one pane of glass behind all of a bar's buttons that show, wherever Edit Mode has put them
local panes = {}
function H.Pane(part, key, host, list)
	local p = panes[key]
	local l, b, r, t
	for _, f in ipairs(list) do
		if f:IsVisible() and f:GetLeft() then
			local k = f:GetEffectiveScale() / host:GetEffectiveScale()
			l, r = math.min(l or 1e9, f:GetLeft() * k), math.max(r or -1e9, f:GetRight() * k)
			b, t = math.min(b or 1e9, f:GetBottom() * k), math.max(t or -1e9, f:GetTop() * k)
		end
	end
	if not l or not host:GetLeft() then if p then p:Hide() end return end
	if not p then
		p = CreateFrame("Frame", nil, host)
		p:SetFrameLevel(math.max(0, host:GetFrameLevel() - 1))
		UI.Over(p, 14, .5)
		p.part, panes[key] = part, p
	end
	p:ClearAllPoints()
	p:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", l - host:GetLeft() - 6, b - host:GetBottom() - 6)
	p:SetSize(r - l + 12, t - b + 12)
	p:Show()
end
function H.NoPanes(part) for _, p in pairs(panes) do if p.part == part then p:Hide() end end end
H.skins, H.panes = skins, panes
