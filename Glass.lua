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
	for _, k in ipairs(ART) do H.Blank(part, b, b[k]) end
	H.Blank(part, b, b.GetNormalTexture and b:GetNormalTexture())
	shape(b, s)
	-- the keys keep the game's letters: it shows a dot there that ours haven't got
	H.Font(part, b.Count or b.count) H.Font(part, b.Duration or b.duration, "")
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
	H.Unblank(part)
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
			d.glyph = UI.Glyph(d, glyph, math.floor(size * .64 + .5), "white")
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
-- Takes pictures of a button away for good. The game shows some of them again by itself, when the mouse comes for one, so making them invisible isn't
-- enough: they get a mask that lets nothing through, whatever is done to them. But a mask is a file, and until the game has read it, it hides nothing.
-- So they are made invisible as well: that works at once.
local blanks = {}
function H.Blank(part, b, t)
	if type(t) ~= "table" or not t.AddMaskTexture then return end
	local m = blanks[t]
	if m and m.on then t:SetAlpha(0) return end
	if not m then
		m = { mask = b:CreateMaskTexture() }
		m.mask:SetTexture(GLASS .. "tile_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
		m.mask:SetSize(1, 1)
		m.mask:SetPoint("BOTTOMRIGHT", b, "TOPLEFT", -20, 20) -- beside it, and around itself a mask is black
		blanks[t] = m
	end
	m.part, m.on, m.alpha = part, true, H.Read(t:GetAlpha()) or 1
	t:SetAlpha(0)
	t:AddMaskTexture(m.mask)
end
function H.Unblank(part) for t, m in pairs(blanks) do if m.part == part and m.on then m.on = nil t:SetAlpha(m.alpha) t:RemoveMaskTexture(m.mask) end end end
-- all the pictures a button itself has. keep: a word in the names of those that stay
function H.Bare(part, b, keep)
	for _, r in ipairs(b.GetRegions and { b:GetRegions() } or {}) do
		if H.Try(r.GetObjectType, r) == "Texture" and not (keep and (H.Try(r.GetName, r) or ""):find(keep)) then H.Blank(part, b, r) end
	end
end
H.blanks = blanks
H.drops = drops

-- Glass behind groups of the game's frames. Groups that lie close to each other share one pane: panes edge to edge run over each other. And one that
-- comes near the edge of the screen goes on beyond it, like a dock.
--   list: { { frames... }, ... }; pad: how far the glass goes around them
local panes = {}
local NEAR, RIM = 13, 9
local function rect(list)
	local base = UIParent:GetEffectiveScale()
	local l, b, r, t
	for _, f in ipairs(list) do
		local x = f.IsVisible and f:IsVisible() and H.Read(f:GetLeft())
		if x then
			local k = f:GetEffectiveScale() / base
			local x2, y, y2 = f:GetRight() * k, f:GetBottom() * k, f:GetTop() * k
			x = x * k
			l, r, b, t = math.min(l or x, x), math.max(r or x2, x2), math.min(b or y, y), math.max(t or y2, y2)
		end
	end
	return l and { l, b, r, t }
end
function H.Panes(part, list, pad)
	local all = {}
	for _, group in ipairs(list) do all[#all + 1] = rect(group) end
	local again = true
	while again do -- as long as two are close
		again = false
		for i = 1, #all do
			for k = #all, i + 1, -1 do
				local a, c = all[i], all[k]
				-- (a column beside a row stays by itself: one pane for both would cover what lies between them)
				if (a[4] - a[2] > a[3] - a[1]) == (c[4] - c[2] > c[3] - c[1]) and a[1] - NEAR < c[3] and c[1] - NEAR < a[3] and a[2] - NEAR < c[4] and c[2] - NEAR < a[4] then
					all[i] = { math.min(a[1], c[1]), math.min(a[2], c[2]), math.max(a[3], c[3]), math.max(a[4], c[4]) }
					table.remove(all, k)
					again = true
				end
			end
		end
	end
	panes[part] = panes[part] or {}
	local w = UIParent:GetWidth()
	for i = 1, math.max(#all, #panes[part]) do
		local q, p = all[i], panes[part][i]
		if q and not p then
			p = CreateFrame("Frame", nil, UIParent)
			p:SetFrameStrata("BACKGROUND")
			p:SetFrameLevel(1)
			UI.Over(p, 16, .5)
			panes[part][i] = p
		end
		if p then p:SetShown(q ~= nil) end
		if q then
			local l, b, r, t = q[1] - pad, q[2] - pad, q[3] + pad, q[4] + pad
			if q[2] < RIM then b = -30 end
			if w - q[3] < RIM then r = w + 30 end
			if q[1] < RIM then l = -30 end
			p:ClearAllPoints()
			p:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l, b)
			p:SetSize(r - l, t - b)
		end
	end
end
function H.NoPanes(part) for _, p in ipairs(panes[part] or {}) do p:Hide() end end
H.skins, H.panes = skins, panes
