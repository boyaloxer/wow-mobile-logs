-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Timeline: a fight from left to right. One row for each ability: a picture where it was pressed, a bar for as long as it lasted.
-- The boss's own casts are on top. Drag it, turn the wheel to go along, + and - to see more or less at once. Point at it to read it.
local _, L = ...
local UI = WoWMobile.UI
local WHITE = "Interface\\Buttons\\WHITE8X8"
local ROUND = "Interface\\AddOns\\WoWMobile\\Media\\circle"
local ZOOM = { 4, 7, 12, 20, 32, 50 } -- a second's width
local HEAD, ROW, PIC = 24, 28, 22
-- the main colour for what the player did, a quiet one for what came from others, red for what was against them
local BAR = { boss = { "down", .75 }, cast = { "accent", .95 }, own = { "good", .7 }, buff = { "text", .3 }, debuff = { "down", .5 } }
local TITLE = { boss = "Boss", cast = "Casts", own = "Buffs", buff = "Buffs from others", debuff = "Debuffs" }

-- a picture from the game, under glass (a phone before alpha27 has no such thing)
function L.Pic(parent, size)
	local UI = WoWMobile.UI
	if UI.Icon then return UI.Icon(parent, size) end
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetSize(size, size)
	return t
end
-- the ability's picture as the game has it: by its number first, else by the file's name
function L.Icon(t, a)
	local _, file = L.Ability(a)
	local get = C_Spell and C_Spell.GetSpellTexture or GetSpellTexture
	local ok, tex = false, nil
	if get and type(a) == "number" and a > 1 then ok, tex = pcall(get, a) end
	t:SetTexture(ok and tex or "Interface\\Icons\\" .. (type(file) == "string" and file:match("^[%w_%-]+$") or "INV_Misc_QuestionMark"))
	t:SetTexCoord(.07, .93, .07, .93)
end
function L.Tip(f, which) -- pointing at an ability shows the game's own tooltip
	f:HookScript("OnEnter", function(self)
		local a = which(self)
		if type(a) ~= "number" or a <= 1 or not GameTooltip.SetSpellByID then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if pcall(GameTooltip.SetSpellByID, GameTooltip, a) then GameTooltip:Show() else GameTooltip:Hide() end
		self.tip = true
	end)
	local function away(self) if self.tip then self.tip = nil GameTooltip:Hide() end end
	f:HookScript("OnLeave", away)
	f:HookScript("OnHide", away)
end

-- names: a wide one has room for them beside the pictures
function L.Timeline(parent, w, h, names)
	local T = CreateFrame("Frame", nil, parent)
	T:SetSize(w, h)
	local LEFT = names and 150 or 34
	local vw, vh = w - LEFT, h - HEAD - 24
	-- three windows on the same picture: the clock, the names, and the fight
	local function window(x, y, ww, hh)
		local f = CreateFrame("Frame", nil, T)
		f:SetPoint("TOPLEFT", T, "TOPLEFT", x, -y)
		f:SetSize(ww, hh)
		f:SetClipsChildren(true)
		local c = CreateFrame("Frame", nil, f)
		c:SetSize(1, 1)
		c:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
		return f, c
	end
	local clock, clockC = window(LEFT, 0, vw, HEAD)
	local side, sideC = window(0, HEAD, LEFT, vh)
	local view, viewC = window(LEFT, HEAD, vw, vh)
	local headC = CreateFrame("Frame", nil, view) -- the headings stay at the left
	headC:SetSize(1, 1)
	local read = UI.Text(T, "", { size = 12, width = w - 12 })
	read:SetPoint("BOTTOMLEFT", T, "BOTTOMLEFT", 6, 5)
	local function hint() UI.Paint(read, "SetTextColor", "sub") read:SetText(T.hint or "") end
	local x, y, sec, rows, total = 0, 0, ZOOM[3], {}, 1
	local level, zoom = 3, ZOOM
	local high = 0

	-- what is drawn is taken from these, and used again
	local function pool(make) local p = { n = 0 } function p:Get() self.n = self.n + 1 local o = self[self.n] if not o then o = make() self[self.n] = o end o:Show() return o end function p:Done() for i = self.n + 1, #self do self[i]:Hide() end end return p end
	local function tex(f, layer, sub) return function() local t = f:CreateTexture(nil, layer, nil, sub) t:SetTexture(WHITE) return t end end
	-- a bar with round ends: two half circles and what is between them
	local function band()
		local b, l, m, r = {}, viewC:CreateTexture(nil, "BACKGROUND", nil, 2), viewC:CreateTexture(nil, "BACKGROUND", nil, 2), viewC:CreateTexture(nil, "BACKGROUND", nil, 2)
		l:SetTexture(ROUND) l:SetTexCoord(0, .5, 0, 1)
		m:SetTexture(WHITE)
		r:SetTexture(ROUND) r:SetTexCoord(.5, 1, 0, 1)
		m:SetPoint("LEFT", l, "RIGHT", 0, 0)
		r:SetPoint("LEFT", m, "RIGHT", 0, 0)
		function b:Show() l:Show() m:Show() r:Show() end
		function b:Hide() l:Hide() m:Hide() r:Hide() end
		function b:Put(x, y, w, h, c)
			w = math.max(3, w)
			local e = math.min(h, w - 1) / 2
			l:SetSize(e, h) r:SetSize(e, h) m:SetSize(w - 2 * e, h)
			l:SetPoint("LEFT", viewC, "TOPLEFT", x, y)
			for _, t in ipairs({ l, m, r }) do UI.Paint(t, "SetVertexColor", c[1], c[2]) end
		end
		return b
	end
	local stripes, bands, pics, lines = pool(tex(viewC, "BACKGROUND", 0)), pool(band), pool(function() return L.Pic(viewC, PIC) end), pool(tex(viewC, "BACKGROUND", 1))
	local ticks = pool(function() return UI.Text(clockC, "", { size = 11, color = "sub", justify = "CENTER" }) end)
	local heads = pool(function() return UI.Text(headC, "", { size = 11, weight = "medium", color = "sub" }) end)
	local labels = pool(function()
		local f = CreateFrame("Frame", nil, sideC)
		f:SetSize(LEFT, ROW)
		f:EnableMouse(true)
		f.icon = L.Pic(f, 24)
		f.icon:SetPoint("LEFT", f, "LEFT", 4, 0)
		f.name = UI.Text(f, "", { size = 12, width = LEFT - 40 })
		f.name:SetPoint("LEFT", f, "LEFT", 34, 0)
		L.Tip(f, function(self) return self.a end)
		return f
	end)
	local hair = view:CreateTexture(nil, "OVERLAY")
	hair:SetTexture(WHITE)
	hair:SetSize(1, vh)
	UI.Paint(hair, "SetVertexColor", "text", .5)
	hair:Hide()

	local function place(nx, ny)
		x = math.max(0, math.min(math.max(0, total * sec + 16 - vw), nx or x))
		y = math.max(0, math.min(math.max(0, high - vh), ny or y))
		viewC:SetPoint("TOPLEFT", view, "TOPLEFT", -x, y)
		clockC:SetPoint("TOPLEFT", clock, "TOPLEFT", -x, 0)
		sideC:SetPoint("TOPLEFT", side, "TOPLEFT", 0, y)
		headC:SetPoint("TOPLEFT", view, "TOPLEFT", 0, y)
		T.x, T.y = x, y
	end
	local function draw()
		for _, p in ipairs({ stripes, bands, pics, lines, ticks, heads, labels }) do p.n = 0 end
		local wide = math.max(vw, total * sec + 16)
		high = 0
		local group
		for i, r in ipairs(rows) do
			if r.group ~= group then -- a small heading before each kind
				group = r.group
				local t = heads:Get()
				t:SetText(TITLE[group])
				t:SetPoint("TOPLEFT", headC, "TOPLEFT", 6, -(high + 5))
				high = high + 22
			end
			r.y = high
			if rows[i + 1] and rows[i + 1].group == r.group then -- a fine line under it
				local s = stripes:Get()
				s:SetWidth(wide)
				if UI.Hair then UI.Hair(s) else s:SetHeight(1) end
				s:SetPoint("TOPLEFT", viewC, "TOPLEFT", 0, -high - ROW)
				UI.Paint(s, "SetVertexColor", "line")
			end
			for _, b in ipairs(r.on) do
				bands:Get():Put(8 + b[1] * sec, -(high + ROW / 2), (b[2] - b[1]) * sec, r.group == "cast" and 6 or 10, BAR[r.group])
			end
			for _, c in ipairs(r.casts) do
				local t = pics:Get()
				t:SetSize(PIC, PIC)
				t:SetPoint("CENTER", viewC, "TOPLEFT", 8 + c[1] * sec, -(high + ROW / 2))
				L.Icon(t, c[2])
			end
			local l = labels:Get()
			l:SetPoint("TOPLEFT", sideC, "TOPLEFT", 0, -high)
			l.a = r.a
			L.Icon(l.icon, r.a)
			l.name:SetText(names and L.Ability(r.a) or "")
			high = high + ROW
		end
		local step = 5
		for _, s in ipairs({ 1, 2, 5, 10, 15, 30, 60 }) do step = s if s * sec >= 52 then break end end
		for t = 0, total, step do
			local m = ticks:Get()
			m:SetText(L.Clock(t))
			m:ClearAllPoints()
			m:SetPoint(t == 0 and "LEFT" or "CENTER", clockC, "TOPLEFT", t == 0 and 2 or 8 + t * sec, -HEAD / 2)
			local g = lines:Get()
			g:SetSize(1, math.max(vh, high))
			g:SetPoint("TOPLEFT", viewC, "TOPLEFT", 8 + t * sec, 0)
			UI.Paint(g, "SetVertexColor", "line")
		end
		for _, p in ipairs({ stripes, bands, pics, lines, ticks, heads, labels }) do p:Done() end
		place()
	end
	function T:High(to) -- another height
		vh = to - HEAD - 24
		self:SetHeight(to)
		side:SetHeight(vh) view:SetHeight(vh) hair:SetHeight(vh)
		draw()
	end
	function T:Set(log, seconds, what)
		rows, total = L.Rows(log, what), seconds
		self.rows = rows
		if names then -- the wide one begins with the whole fight in view
			local fit = (vw - 24) / math.max(1, total)
			zoom = { fit }
			for _, z in ipairs(ZOOM) do if z > fit * 1.3 then zoom[#zoom + 1] = z end end
			level, sec = 1, fit
			self.sec = sec
		end
		if not hair:IsShown() then hint() end
		draw()
		place(self.keep and x or 0, 0)
	end
	-- closer or further, around the middle of what is seen (or around the pointer)
	function T:Zoom(by, at)
		local to = math.max(1, math.min(#zoom, level + by))
		if to == level then return end
		at = at or vw / 2
		local t = (x + at - 8) / sec
		level, sec = to, zoom[to]
		x = t * sec + 8 - at
		draw()
		self.sec = sec
	end
	T.sec = sec
	function T:GoTo(t) place(8 + t * sec - vw / 2) end

	-- the pointer
	local function pointer()
		local cx, cy = GetCursorPosition()
		local s = view:GetEffectiveScale()
		return cx / s - view:GetLeft(), view:GetTop() - cy / s
	end
	local function look(px, py) -- what is under it
		local t = math.max(0, math.min(total, (x + px - 8) / sec))
		local r
		for _, e in ipairs(rows) do if py + y >= e.y and py + y < e.y + ROW then r = e end end
		local s = L.Clock(t, true)
		if r then
			local near
			for _, c in ipairs(r.casts) do local d = math.abs(c[1] - t) if d * sec <= PIC / 2 + 2 and (not near or d < math.abs(near[1] - t)) then near = c end end
			local on
			for _, b in ipairs(r.on) do if t >= b[1] and t <= b[2] then on = b end end
			if near then
				t = near[1]
				s = L.Clock(t, true) .. "   " .. L.Ability(near[2]) .. (near[3] and near[3] ~= "Environment" and "  >  " .. near[3] or "")
			elseif on then s = s .. "   " .. L.Ability(r.a) .. ("  (%s to %s)"):format(L.Clock(on[1]), L.Clock(on[2]))
			else s = s .. "   " .. L.Ability(r.a) end
		end
		UI.Paint(read, "SetTextColor", "text")
		read:SetText(s)
		hair:Show()
		hair:ClearAllPoints()
		hair:SetPoint("TOPLEFT", view, "TOPLEFT", math.max(0, math.min(vw - 1, 8 + t * sec - x)), 0)
		T.reading = s
	end
	view:EnableMouse(true)
	view:EnableMouseWheel(true)
	view:RegisterForDrag("LeftButton")
	local from
	view:SetScript("OnEnter", function(self) self.over = true end)
	local function rest(self) self.over = nil from = nil hair:Hide() hint() end
	view:SetScript("OnLeave", function(self) if not from then rest(self) end end)
	view:SetScript("OnHide", rest)
	view:SetScript("OnDragStart", function() local px, py = pointer() from = { px, py, x, y } end)
	view:SetScript("OnDragStop", function() from = nil end)
	view:SetScript("OnMouseWheel", function(_, d)
		if IsControlKeyDown and IsControlKeyDown() then T:Zoom(d > 0 and 1 or -1, (pointer())) elseif IsShiftKeyDown and IsShiftKeyDown() then place(nil, y - d * ROW) else place(x - d * 90) end
	end)
	side:EnableMouseWheel(true)
	side:SetScript("OnMouseWheel", function(_, d) place(nil, y - d * ROW) end)
	view:SetScript("OnUpdate", function(self)
		if from then local px, py = pointer() place(from[3] - (px - from[1]), from[4] + (py - from[2]) * -1) return look(px, py) end
		if self.over then look(pointer()) end
	end)
	T.view, T.Look, T.Place = view, look, place
	return T
end
