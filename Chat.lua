-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- The chat on glass: behind the lines, under the word you type. The letters stay the ones you chose for your chat.
local _, H = ...
if H.old then return end
local UI = WoWMobile.UI
local BACK = { "Background", "TopLeftTexture", "TopRightTexture", "BottomLeftTexture", "BottomRightTexture", "LeftTexture", "RightTexture", "TopTexture", "BottomTexture" }
local TAB = { "Left", "Middle", "Right", "ActiveLeft", "ActiveMiddle", "ActiveRight" }
local away, moved, panes = CreateFrame("Frame"), {}, {}
away:Hide()
local function G(n) return rawget(_G, n) end

local function draw()
	for i = 1, G("NUM_CHAT_WINDOWS") or 10 do
		local n = "ChatFrame" .. i
		local f = G(n)
		if f and f.GetObjectType then
			if not panes[f] then
				local p = CreateFrame("Frame", nil, f)
				p:SetPoint("TOPLEFT", f, "TOPLEFT", -10, 10)
				p:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 14, -10)
				p:SetFrameLevel(math.max(0, f:GetFrameLevel() - 1))
				UI.Over(p, 18, .46)
				panes[f] = p
			end
			panes[f]:Show()
			-- the game fades its own background in and out as the mouse comes and goes, so it is moved away instead of made invisible
			for _, k in ipairs(BACK) do
				local t = G(n .. k)
				if t and t.SetParent and not moved[t] then moved[t] = f t:SetParent(away) end
			end
			local e = G(n .. "EditBox")
			if e then
				if not panes[e] then
					local p = CreateFrame("Frame", nil, e)
					p:SetPoint("TOPLEFT", e, "TOPLEFT", 2, -3)
					p:SetPoint("BOTTOMRIGHT", e, "BOTTOMRIGHT", -2, 3)
					p:SetFrameLevel(math.max(0, e:GetFrameLevel() - 1))
					UI.Over(p, 12, .66, "small")
					panes[e] = p
				end
				panes[e]:Show()
				for _, k in ipairs({ "Left", "Mid", "Right", "FocusLeft", "FocusMid", "FocusRight" }) do H.Fade("chat", G(n .. "EditBox" .. k)) end
			end
			local tab = G(n .. "Tab")
			if tab then
				for _, k in ipairs(TAB) do H.Fade("chat", tab[k] or G(n .. "Tab" .. k)) end
				H.Font("chat", tab.Text or G(n .. "TabText"), "")
			end
		end
	end
end
H.Part({
	id = "chat", name = "Chat", about = "On glass, in your own letters", glyph = "chat",
	on = function() if not G("ChatFrame1") then return false end draw() end,
	off = function()
		for t, f in pairs(moved) do t:SetParent(f) end
		moved = {}
		for _, p in pairs(panes) do p:Hide() end
		H.Unglass("chat")
	end,
	refresh = draw,
})
