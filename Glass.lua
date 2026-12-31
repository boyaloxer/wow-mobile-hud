-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- What the bars, the buffs and the bags share: a game icon under glass, and glass behind a group of them. The buttons stay the game's own, with
-- their keys, macros and clicks. Nothing is ever written into them: what we made for each is kept in a table here.
local _, H = ...
if H.old then return end
local UI = WoWMobile.UI
local GLASS = "Interface\\AddOns\\WoWMobile\\Media\\glass\\"
local skins, fonts = {}, {}

function H.Letters()
	H.sample = H.sample or UI.Text(CreateFrame("Frame"), "", { size = 12, weight = "medium" })
	return (H.sample:GetFont())
end
-- our letters in the size it had
function H.Font(part, t, flags, size)
	if not t or not t.GetFont or not t.SetFont then return end
	fonts[part] = fonts[part] or {}
	if not fonts[part][t] then
		local file, was, how = t:GetFont()
		if not file then return end
		fonts[part][t] = { file, was, how }
	end
	t:SetFont(H.Letters(), size or fonts[part][t][2] or 12, flags or "OUTLINE")
end

local ART = { "NormalTexture", "FloatingBG", "SlotBackground", "SlotArt", "IconBorder" }
-- what the game lays over a button, in the shape of its own frame: the same in ours. { its key, or how to ask for it, our picture, color, alpha }
local GLOW, FULL = "Interface\\AddOns\\WoWMobile_HUD\\glow", GLASS .. "tile_mask"
local OVER = {
	{ "CheckedTexture", "GetCheckedTexture", GLOW, { 1, .84, .38 } }, { "PushedTexture", "GetPushedTexture", FULL, { 1, 1, 1 }, .28 }, { "HighlightTexture", "GetHighlightTexture", FULL, { 1, 1, 1 }, .16 },
	{ "Flash", nil, GLOW, { 1, .25, .2 } }, { "Border", nil, GLOW }, { "NewActionTexture", nil, GLOW, { 1, .84, .38 } }, { "SpellHighlightTexture", nil, GLOW, { 1, .84, .38 } },
	{ "QuickKeybindHighlightTexture", nil, GLOW, { .5, .88, 1 } }, { "SlotHighlightTexture", nil, GLOW, { 1, .84, .38 } },
}
-- short films over a button, square ones: its cooldown ending, a cast, an interrupt
local FILMS = { "CooldownFlash", "SpellCastAnimFrame", "InterruptDisplay" }
local SWEEP = { "cooldown", "Cooldown", "chargeCooldown", "lossOfControlCooldown" }
local function places(r) local o = {} for i = 1, r.GetNumPoints and r:GetNumPoints() or 0 do o[i] = { r:GetPoint(i) } end return o end
local function putBack(r, o) if #o > 0 then r:ClearAllPoints() for _, p in ipairs(o) do r:SetPoint(unpack(p)) end end end
-- in the shape of the icon: s.over keeps what each was
local function shape(b, s)
	s.over = s.over or {}
	for _, o in ipairs(OVER) do
		local t = b[o[1]]
		if type(t) ~= "table" and o[2] and b[o[2]] then t = b[o[2]](b) end
		if type(t) == "table" and t.SetTexture then
			local was = s.over[t]
			if not was then
				was = { atlas = H.Try(t.GetAtlas, t), file = H.Try(t.GetTexture, t), points = places(t), coords = { t:GetTexCoord() }, color = t.GetVertexColor and { t:GetVertexColor() } or { 1, 1, 1, 1 } }
				s.over[t] = was
			end
			t:SetTexture(o[3])
			t:SetTexCoord(0, 1, 0, 1)
			t:ClearAllPoints()
			t:SetAllPoints(s.icon)
			if o[4] then t:SetVertexColor(o[4][1], o[4][2], o[4][3], o[5] or 1) end
		end
	end
	for _, k in ipairs(SWEEP) do
		local c = b[k]
		if type(c) == "table" and c.SetSwipeTexture then
			if not s.over[c] then s.over[c] = { sweep = true, points = places(c) } end
			c:SetSwipeTexture(FULL)
			if c.SetSwipeColor then c:SetSwipeColor(0, 0, 0, .7) end
			c:ClearAllPoints()
			c:SetAllPoints(s.icon)
		end
	end
	for _, k in ipairs(FILMS) do if type(b[k]) == "table" then H.Fade(s.part, b[k]) end end
end
local function unshape(s)
	for t, was in pairs(s.over or {}) do
		if was.sweep then t:SetSwipeTexture("Interface\\Buttons\\WHITE8X8") if t.SetSwipeColor then t:SetSwipeColor(0, 0, 0, .8) end
		else
			if was.atlas and t.SetAtlas then t:SetAtlas(was.atlas) else t:SetTexture(was.file) t:SetTexCoord(unpack(was.coords)) end
			t:SetVertexColor(unpack(was.color))
		end
		putBack(t, was.points)
	end
	s.over = nil
end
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
	shape(b, s)
	-- the keys keep the game's letters: it shows a dot there that ours haven't got
	H.Font(part, b.Count or b.count) H.Font(part, b.Duration or b.duration)
	return s
end
function H.Unglass(part)
	for _, s in pairs(skins) do
		if s.part == part and s.on then
			s.on = nil
			unshape(s)
			s.icon:RemoveMaskTexture(s.mask)
			for _, m in ipairs(s.masks) do s.icon:AddMaskTexture(m) end
			s.icon:SetTexCoord(unpack(s.coords))
			s.edge:Hide() s.under:Hide()
		end
	end
	for t, f in pairs(fonts[part] or {}) do t:SetFont(f[1], f[2], f[3] or "") end
	fonts[part] = nil
end

-- a round drop of glass with a symbol on it, in the place of a small button's picture. The button itself stays.
local drops = {}
function H.Drop(part, b, glyph, size, x, y)
	if not b or not b.CreateTexture then return end
	local d = drops[b]
	if not d then
		d = CreateFrame("Frame", nil, b)
		d:SetPoint("CENTER", b, "CENTER", x or 0, y or 0)
		d:SetSize(size, size)
		d:SetFrameLevel(b:GetFrameLevel() + 1)
		UI.Over(d, size / 2, .62, "small")
		if glyph then
			d.glyph = UI.Glyph(d, glyph, math.floor(size * .6), "white")
			d.glyph:SetPoint("CENTER")
			if b.HookScript then
				b:HookScript("OnEnter", function() if d:IsShown() then UI.Paint(d.glyph, "SetVertexColor", { .5, .88, 1 }) end end)
				b:HookScript("OnLeave", function() UI.Paint(d.glyph, "SetVertexColor", "white") end)
			end
		end
		d.part, drops[b] = part, d
	end
	d:Show()
	return d
end
function H.NoDrops(part) for _, d in pairs(drops) do if d.part == part then d:Hide() end end end
-- the pictures of a button that are its own, not ours
function H.Bare(part, b)
	for _, k in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetHighlightTexture", "GetDisabledTexture" }) do if b[k] then H.Fade(part, b[k](b)) end end
	for _, k in ipairs({ "Background", "PushedBackground", "Shadow", "PushedShadow", "Portrait", "PortraitMask", "StateTexture", "AddTexture", "Icon", "FriendsButton" }) do
		local t = b[k]
		if type(t) == "table" and t.SetAlpha and not (t.IsObjectType and t:IsObjectType("Button")) then H.Fade(part, t) end
	end
end
H.drops = drops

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
