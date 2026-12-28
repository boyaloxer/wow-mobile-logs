-- Logs: what you pressed in a fight, next to someone who did it better, and what to change. Anyone's raids, not only yours.
local _, L = ...
local UI = WoWMobile.UI
local W = 328
local app = WoWMobile:RegisterApp({ id = "logs", name = "Logs", icon = "Interface\\AddOns\\WoWMobile_Logs\\icon", color = { .3, .1, .2 }, version = "0.2", author = "WoW Mobile", start = "main",
	onInit = function(app)
		app:After(6, function() -- a new evening came in since the last time
			L.Load()
			local n = L.nights[1]
			if not n or L.SAMPLE then return end
			local newest = n.fights[#n.fights]
			if app.charDB.seen and newest.t > app.charDB.seen then
				local tip = newest.list and L.Tips(newest, L.Versus(newest))[1]
				app:Notify({ title = n.raid.name .. " is in", text = tip and newest.boss.name .. ": " .. tip.title .. "." or #n.fights .. " kills to look at.", screen = "fight", arg = { f = newest } })
			end
			app.charDB.seen = math.max(app.charDB.seen or 0, newest.t)
		end)
	end })
app.logs = L
app:SetTabs({ { screen = "main", label = "Your fights", glyph = "shield" }, { screen = "players", label = "Players", glyph = "list" } })

-- the colors raiders know: gold, pink, orange, purple, blue, green, grey
local RANK = { { 100, { .9, .8, .5 } }, { 99, { .93, .46, .71 } }, { 95, { 1, .52, .1 } }, { 75, { .62, .3, .95 }, true }, { 50, { .1, .44, .92 }, true }, { 25, { .2, .78, .25 } }, { 0, { .6, .6, .62 } } }
local function badge(parent, w, h, size)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, h)
	local bg = UI.Box(f, math.min(h / 2 - 1, 12), "raised")
	local t = UI.Text(f, "", { size = size, weight = "bold", justify = "CENTER", width = w })
	t:SetPoint("CENTER")
	function f:Set(p)
		for _, r in ipairs(RANK) do if p >= r[1] then bg:SetColor(r[2]) UI.Paint(t, "SetTextColor", r[3] and "white" or "black") break end end
		t:SetText(("%d"):format(p))
	end
	return f
end
local CLASS = { WARRIOR = { .78, .61, .43 }, PALADIN = { .96, .55, .73 }, HUNTER = { .67, .83, .45 }, ROGUE = { 1, .96, .41 }, PRIEST = { .95, .95, .95 }, SHAMAN = { 0, .44, .87 }, MAGE = { .25, .78, .92 }, WARLOCK = { .53, .53, .93 }, DRUID = { 1, .49, .04 } }
local function dot(parent) -- a player's class, as its color
	local t = parent:CreateTexture(nil, "ARTWORK")
	t:SetTexture("Interface\\AddOns\\WoWMobile\\Media\\circle")
	t:SetSize(9, 9)
	function t:Set(p) UI.Paint(self, "SetVertexColor", CLASS[p.class] or "sub") end
	return t
end
local function tips(f, which) -- pointing at an ability shows the game's own tooltip, when its number is a real one
	f:HookScript("OnEnter", function(self)
		local a = which()
		if L.SAMPLE or not a or not GameTooltip.SetSpellByID then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		if pcall(GameTooltip.SetSpellByID, GameTooltip, a) then GameTooltip:Show() else GameTooltip:Hide() end
	end)
	f:HookScript("OnLeave", function() GameTooltip:Hide() end)
end
local function setIcon(t, a)
	local e = L.abilities[a]
	t:SetTexture("Interface\\Icons\\" .. (e and type(e[2]) == "string" and e[2]:match("^[%w_%-]+$") or "INV_Misc_QuestionMark"))
	t:SetTexCoord(.08, .92, .08, .92)
end
local function number(v) return BreakUpLargeNumbers(math.floor(v + .5)) end
local function kills(n) return n == 1 and "1 kill" or n .. " kills" end
local function show(f, g) -- to the comparison. Another player's fight is held against your own, when you have one like it.
	local mine = not f.player.me and L.Mine(f.boss, f.player.class)
	if mine and f.list then app:Open("fight", { f = mine, g = f }) else app:Open("fight", { f = f, g = g }) end
end

-- a row with a parse at its end
local function row(parent, wide)
	local b = UI.Button(parent, { text = "", style = "plain", width = W, height = 58, onClick = function(self) if self.go then self.go() end end })
	b.dot = dot(b)
	b.dot:SetPoint("LEFT", b, "TOPLEFT", 4, -20)
	b.dot:Hide()
	b.name = UI.Text(b, "", { size = 15, weight = "medium", width = wide or 262 })
	b.name:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -10)
	b.sub = UI.Text(b, "", { size = 12, color = "sub", width = wide or 262 })
	b.sub:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -32)
	b.badge = badge(b, 44, 28, 15)
	b.badge:SetPoint("RIGHT", b, "RIGHT", -2, 0)
	function b:Who(p) -- a player's row: with the color of the class
		self.dot:Set(p) self.dot:Show()
		self.name:ClearAllPoints()
		self.name:SetPoint("TOPLEFT", self, "TOPLEFT", 20, -10)
		self.sub:ClearAllPoints()
		self.sub:SetPoint("TOPLEFT", self, "TOPLEFT", 20, -32)
	end
	return b
end

---------------------------------------------------------------------------
-- Your fights, each with the first thing to change
---------------------------------------------------------------------------
app:AddScreen("main", { title = "Your fights", build = function(body)
	L.Load()
	local s = UI.Scroll(body)
	if #L.nights == 0 then s:Paragraph("No ranked kills yet.") end
	local n = 0
	for i, night in ipairs(L.nights) do
		if n > 60 then break end
		local h = s:Heading(night.raid.name .. ", " .. L.Day(night.t))
		if i == 1 then s.items[#s.items].gap = 4 end
		for _, f in ipairs(night.fights) do
			n = n + 1
			local w = s:Add(row(s.body), 0)
			w.name:SetText(f.boss.name)
			w.badge:Set(f.p)
			local g = f.list and L.Versus(f)
			local tip = g and L.Tips(f, g)[1]
			w.sub:SetText(tip and tip.title or g and "Nothing big to change" or f.list and "Nobody to compare with yet" or "Only the score is known")
			if tip then UI.Paint(w.sub, "SetTextColor", "accent") end
			if f.list then w.go = function() show(f) end end
		end
	end
	s:Paragraph(L.Note())
end })

---------------------------------------------------------------------------
-- One fight: what to change, and both side by side
---------------------------------------------------------------------------
app:AddScreen("fight", { title = "", build = function(body)
	local s = UI.Scroll(body)
	body.scroll = s
	-- the two of them
	local two = CreateFrame("Frame", nil, s.body)
	two:SetSize(W, 92)
	local side = {}
	for i = 1, 2 do
		local c = CreateFrame("Button", nil, two)
		c:SetSize((W - 10) / 2, 92)
		c:SetPoint("TOPLEFT", two, "TOPLEFT", (i - 1) * ((W + 10) / 2), 0)
		UI.Box(c, 14, "surface")
		c.dot = dot(c)
		c.dot:SetPoint("LEFT", c, "TOPLEFT", 14, -22)
		c.name = UI.Text(c, "", { size = 14, weight = "bold", width = 118 })
		c.name:SetPoint("LEFT", c, "TOPLEFT", 30, -22)
		c.badge = badge(c, 46, 30, 16)
		c.badge:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 12, 14)
		c.v = UI.Text(c, "", { size = 13, weight = "medium", width = 86 })
		c.v:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 68, 32)
		c.s = UI.Text(c, "", { size = 12, color = "sub", width = 86 })
		c.s:SetPoint("BOTTOMLEFT", c, "BOTTOMLEFT", 68, 13)
		side[i] = c
	end
	side[2]:RegisterForClicks("LeftButtonUp")
	side[2]:SetScript("OnClick", function() if #L.Others(body.f) > 1 then app:Open("pick", body.f) end end)
	UI.Glyph(side[2], "chevron", 16, "faint"):SetPoint("RIGHT", side[2], "TOPRIGHT", -8, -22)
	s:Add(two, 4)
	local line = s:Add(UI.Button(s.body, { text = "Open the timeline", width = W, onClick = function() app:Open("timeline", { f = body.f, g = body.g }) end }), 12)
	local head = s:Heading("What to change")
	-- the advice: a click shows the moment
	local cards = {}
	for i = 1, 4 do
		local c = CreateFrame("Button", nil, s.body)
		c:SetSize(W, 80)
		UI.Box(c, 14, "surface")
		c.icon = c:CreateTexture(nil, "ARTWORK")
		c.icon:SetSize(36, 36)
		c.icon:SetPoint("TOPLEFT", c, "TOPLEFT", 14, -14)
		c.clock = UI.Glyph(c, "timer", 30, "accent")
		c.clock:SetPoint("CENTER", c.icon, "CENTER")
		c.title = UI.Text(c, "", { size = 14, weight = "bold", width = 236, lines = 2 })
		c.title:SetPoint("TOPLEFT", c, "TOPLEFT", 62, -13)
		c.text = UI.Text(c, "", { size = 12, color = "sub", width = 250, lines = 4 })
		c.text:SetPoint("TOPLEFT", c.title, "BOTTOMLEFT", 0, -4)
		c.see = UI.Text(c, "", { size = 12, weight = "medium", color = "accent", width = 250 })
		c.see:SetPoint("TOPLEFT", c.text, "BOTTOMLEFT", 0, -6)
		c:RegisterForClicks("LeftButtonUp")
		c:SetScript("OnClick", function(self) if self.tip.at then app:Open("timeline", { f = body.f, g = body.g, at = self.tip.at }) end end)
		tips(c, function() return c.tip and c.tip.a end)
		cards[i] = s:Add(c, i == 1 and 6 or 8)
	end
	local fine = s:Paragraph("")
	-- how often each ability was used
	s:Heading("Uses a minute")
	local tab = CreateFrame("Frame", nil, s.body)
	UI.Box(tab, 14, "surface")
	local who = {}
	for i = 1, 2 do
		who[i] = UI.Text(tab, "", { size = 11, color = "sub", justify = "RIGHT", width = 62 })
		who[i]:SetPoint("TOPRIGHT", tab, "TOPRIGHT", i == 1 and -78 or -14, -11)
	end
	local rows = {}
	s:Add(tab, 6)
	s:Paragraph(L.Note())

	function body.Draw()
		local f, g = body.f, body.g
		body:SetTitle(f.boss.name)
		for i, x in ipairs({ f, g or false }) do
			local c = side[i]
			c:SetShown(x and true or false)
			if x then
				c.dot:Set(x.player)
				c.name:SetText(x.player.me and "You" or x.player.first)
				c.badge:Set(x.p)
				c.v:SetText(number(x.v) .. "/s")
				c.s:SetText(L.Clock(x.s))
			end
		end
		local list = L.Tips(f, g)
		head:SetShown(#list > 0)
		for i, c in ipairs(cards) do
			local t = list[i]
			c.tip = t
			c:SetShown(t ~= nil)
			if t then
				c.icon:SetShown(t.a ~= nil) c.clock:SetShown(t.a == nil)
				if t.a then setIcon(c.icon, t.a) end
				c.title:SetText(t.title)
				c.text:SetText(t.text)
				c.see:SetText(t.at and "See it at " .. L.Clock(t.at) or "")
				c:SetHeight(math.max(64, c.title:GetStringHeight() + c.text:GetStringHeight() + (t.at and 46 or 28)))
			end
		end
		fine:SetShown(#list == 0)
		fine:SetText(not f.list and "Only the score of this fight is known." or g and "Nothing big to change. The timeline still shows every press." or "There is nobody to compare this fight with yet.")
		line:SetShown(f.list ~= nil)
		local all = f.list and L.Side(f, g) or {}
		who[1]:SetText(f.player.me and "You" or f.player.first) who[2]:SetText(g and L.Name(g.player) or "")
		for i = 1, math.max(#rows, #all) do
			local e, r = all[i], rows[i]
			if not r then
				r = CreateFrame("Frame", nil, tab)
				r:SetSize(W, 38)
				r:SetPoint("TOPLEFT", tab, "TOPLEFT", 0, -32 - (i - 1) * 38)
				r:EnableMouse(true)
				r.icon = r:CreateTexture(nil, "ARTWORK")
				r.icon:SetSize(26, 26)
				r.icon:SetPoint("LEFT", r, "LEFT", 14, 0)
				r.name = UI.Text(r, "", { size = 13, width = 128 })
				r.name:SetPoint("LEFT", r, "LEFT", 50, 0)
				for k = 1, 2 do
					r[k] = UI.Text(r, "", { size = 14, weight = "medium", justify = "RIGHT", width = 62 })
					r[k]:SetPoint("RIGHT", r, "RIGHT", k == 1 and -78 or -14, 0)
				end
				tips(r, function() return r.a end)
				rows[i] = r
			end
			r:SetShown(e ~= nil)
			if e then
				r.a = e.a
				setIcon(r.icon, e.a)
				r.name:SetText(L.abilities[e.a][1])
				local rare = L.abilities[e.a][3] and L.abilities[e.a][3] >= 45 -- a big one: how many times, not how often
				r[1]:SetText(rare and e.nn .. "x" or ("%.1f"):format(e.n))
				r[2]:SetText(e.m and (rare and e.mm .. "x" or ("%.1f"):format(e.m)) or "")
				UI.Paint(r[1], "SetTextColor", e.m and e.n < e.m * .8 and "warn" or "text")
			end
		end
		tab:SetSize(W, 38 + #all * 38)
		tab:SetShown(#all > 0)
		s:Layout()
	end
end, onShow = function(body, arg)
	if arg then body.f, body.g = arg.f, arg.g or L.Versus(arg.f) end
	if app.next then body.g, app.next = app.next, nil end -- picked on the page before
	body.Draw()
	if arg then body.scroll:ScrollTo(0, true) end
end })

-- somebody else to stand next to
app:AddScreen("pick", { title = "Compare with", build = function(body)
	local s = UI.Scroll(body)
	local rows = {}
	function body.Draw()
		local o = L.Others(body.f)
		for i = 1, math.max(#rows, #o) do
			local g = o[i]
			if not rows[i] then rows[i] = s:Add(row(s.body, 240), i == 1 and 4 or 0) end
			rows[i]:SetShown(g ~= nil)
			if g then
				rows[i]:Who(g.player)
				rows[i].name:SetText(g.player.name)
				rows[i].sub:SetText(("%s, %s a second, %s"):format(L.Clock(g.s), number(g.v), L.Day(g.t)))
				rows[i].badge:Set(g.p)
				rows[i].go = function() app.next = g app:Back() end
			end
		end
		s:Layout()
	end
end, onShow = function(body, f) body.f = f or body.f body.Draw() end })

---------------------------------------------------------------------------
-- The timeline: the fight runs down the page, one player on each side
---------------------------------------------------------------------------
local TOP, LX, RX = 14, 40, 190 -- the room above, and the two columns
app:AddScreen("timeline", { title = "Timeline", build = function(body)
	local bar = CreateFrame("Frame", nil, body)
	bar:SetPoint("TOPLEFT", body, "TOPLEFT", 0, 0)
	bar:SetSize(body:GetWidth(), 74)
	local pick = UI.Segment(bar, { options = { { false, "Everything" }, { true, "Cooldowns, buffs" } }, width = W, get = function() return app.db.big or false end, set = function(v) app.db.big = v body.Draw(true) end })
	pick:SetPoint("TOP", bar, "TOP", 0, -4)
	local names = {}
	for i = 1, 2 do
		names[i] = UI.Text(bar, "", { size = 13, weight = "bold", width = 138 })
		names[i]:SetPoint("TOPLEFT", bar, "TOPLEFT", 16 + (i == 1 and LX or RX), -49)
	end
	local area = CreateFrame("Frame", nil, body)
	area:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -74)
	area:SetSize(body:GetWidth(), body:GetHeight() - 74)
	local s = UI.Scroll(area)
	body.scroll = s
	local run = CreateFrame("Frame", nil, s.body)
	run:SetSize(W, 10)
	s:Add(run, 0)
	-- everything on it is drawn from these, and used again
	local marks, holes, clocks = {}, {}, {}
	local function mark(i)
		local m = marks[i]
		if not m then
			m = { run:CreateTexture(nil, "ARTWORK"), UI.Text(run, "", { size = 12, width = 104 }) }
			m[1]:SetSize(24, 24)
			m[2]:SetPoint("LEFT", m[1], "RIGHT", 7, 0)
			marks[i] = m
		end
		m[1]:Show() m[2]:Show()
		return m
	end
	local function hole(i)
		local h = holes[i]
		if not h then
			h = CreateFrame("Frame", nil, run)
			UI.Box(h, 8, "danger", .2)
			h.text = UI.Text(h, "", { size = 12, weight = "medium", color = "danger", justify = "CENTER", width = 126 })
			h.text:SetPoint("CENTER")
			holes[i] = h
		end
		h:Show()
		return h
	end
	local spine = run:CreateTexture(nil, "BACKGROUND")
	spine:SetTexture("Interface\\Buttons\\WHITE8X8")
	spine:SetWidth(1)
	spine:SetPoint("TOP", run, "TOPLEFT", RX - 13, 0)
	UI.Paint(spine, "SetVertexColor", "line")
	local here = CreateFrame("Frame", nil, s.body) -- the moment a piece of advice is about
	run:SetFrameLevel(here:GetFrameLevel() + 3)
	here:SetSize(W + 12, 34)
	UI.Box(here, 10, "accent", .28)

	function body.Draw(keep)
		local f, g = body.f, body.g
		local n, k, slow = 0, 0, L.Slow(g)
		local SEC, step = app.db.big and 9 or 30, app.db.big and 15 or 5 -- the height of a second, and the clock beside it
		local far = math.max(f.s, g and g.s or 0)
		for i, x in ipairs({ f, g or false }) do
			names[i]:SetText(x and L.Name(x.player) or "")
			if x then
				local left, floor, prev = i == 1 and LX or RX, -99, 0
				for _, c in ipairs(x.list) do
					local e = L.abilities[c.a]
					if not app.db.big and c.t - prev >= slow and i == 1 then -- nothing pressed
						k = k + 1
						local h = hole(k)
						local y0, y1 = math.max(floor + 28, TOP + prev * SEC + 27), TOP + c.t * SEC - 3
						h:SetSize(134, math.max(20, y1 - y0))
						h:ClearAllPoints()
						h:SetPoint("TOPLEFT", run, "TOPLEFT", left - 2, -y0)
						h.text:SetText(("%d s of nothing"):format(c.t - prev))
					end
					prev = c.t
					if not app.db.big or e[3] and e[3] >= 45 or x.up[c.a] or (g and g.up[c.a]) then
						n = n + 1
						local m = mark(n)
						local y = math.max(TOP + c.t * SEC, floor + 26)
						floor = y
						m[1]:ClearAllPoints()
						m[1]:SetPoint("TOPLEFT", run, "TOPLEFT", left, -y)
						setIcon(m[1], c.a)
						m[2]:SetText(e[1])
						UI.Paint(m[2], "SetTextColor", (e[3] and e[3] >= 45) and "accent" or "text")
					end
				end
			end
		end
		for i = n + 1, #marks do marks[i][1]:Hide() marks[i][2]:Hide() end
		for i = k + 1, #holes do holes[i]:Hide() end
		for i = 1, math.max(#clocks, math.floor(far / step) + 1) do
			local t = (i - 1) * step
			if not clocks[i] then
				clocks[i] = UI.Text(run, "", { size = 11, color = "sub", justify = "RIGHT", width = 30 })
			end
			clocks[i]:SetText(L.Clock(t))
			clocks[i]:SetPoint("TOPLEFT", run, "TOPLEFT", 0, -(TOP + t * SEC + 5))
			clocks[i]:SetShown(t <= far)
		end
		run:SetHeight(TOP * 2 + far * SEC + 30)
		spine:SetHeight(run:GetHeight())
		here:SetShown(body.at ~= nil)
		if body.at then here:SetPoint("TOPLEFT", run, "TOPLEFT", -6, -(TOP + body.at * SEC - 5)) end
		pick:Refresh()
		s:Layout()
		if not keep then s:ScrollTo(body.at and body.at * SEC - 150 or 0, true) end
	end
end, onShow = function(body, arg)
	if arg then body.f, body.g, body.at = arg.f, arg.g, arg.at end
	body.Draw(not arg)
end })

---------------------------------------------------------------------------
-- Anyone
---------------------------------------------------------------------------
app:AddScreen("players", { title = "Players", build = function(body)
	L.Load()
	local text = ""
	local area = CreateFrame("Frame", nil, body)
	area:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -52)
	area:SetSize(body:GetWidth(), body:GetHeight() - 52)
	local s = UI.Scroll(area)
	local rows = {}
	local none = s:Paragraph("")
	for i, p in ipairs(L.players) do
		local w = s:Add(row(s.body, 240), i == 1 and 4 or 0)
		w:Who(p)
		w.p = p
		w.name:SetText(p.name)
		w.sub:SetText((p.spec and p.spec .. " " or "") .. (p.class or ""):sub(1, 1) .. (p.class or ""):sub(2):lower() .. (", %d %s"):format(p.count, p.count == 1 and "boss" or "bosses"))
		w.badge:SetShown(p.avg ~= nil)
		if p.avg then w.badge:Set(p.avg) end
		w.go = function() app:Open("player", p) end
		rows[i] = w
	end
	s:Paragraph("The number is a player's best on each boss, averaged. " .. L.Note())
	function body.Draw()
		local want, n = strtrim(text):lower(), 0
		for _, w in ipairs(rows) do
			local on = w.p.name:lower():find(want, 1, true) ~= nil
			w:SetShown(on)
			if on then n = n + 1 end
		end
		none:SetShown(n == 0)
		none:SetText(want == "" and "No players yet." or "Nobody by that name here yet. Looking up new players comes with the Phone Charger.")
		s:Layout()
	end
	UI.Input(body, { hint = "First and last name", max = 40, onChange = function(t) text = t if body.Draw then body.Draw() end end }):SetPoint("TOP", body, "TOP", 0, -4)
end, onShow = function(body) body.Draw() end })

app:AddScreen("player", { title = "", build = function(body)
	local s = UI.Scroll(body)
	body.scroll = s
	local heads, rows = {}, {}
	for i, r in ipairs(L.raids) do
		heads[i], rows[i] = s:Heading(r.name), {}
		for j, b in ipairs(r.bosses) do
			local w = s:Add(row(s.body), 0)
			w.boss = b
			w.name:SetText(b.name)
			rows[i][j] = w
		end
	end
	local note = s:Paragraph("")
	function body.Draw()
		local p = body.p
		body:SetTitle(p.name)
		for i, list in ipairs(rows) do
			local any = false
			for _, w in ipairs(list) do
				local e = p.best[w.boss.id]
				w:SetShown(e ~= nil)
				if e then
					any = true
					w.badge:Set(e[1])
					local f
					for _, x in ipairs(w.boss.fights) do if x.player == p and x.list then f = x break end end
					local mine = f and L.Mine(w.boss, p.class)
					w.sub:SetText(mine and "Compare with yours" or f and "See the fight" or kills(e[3] or 1) .. ", usually " .. ("%d"):format(e[2] or e[1]))
					UI.Paint(w.sub, "SetTextColor", f and "accent" or "sub")
					w.go = f and function() show(f) end or nil
				end
			end
			heads[i]:SetShown(any)
		end
		note:SetText(L.Note())
		s:Layout()
	end
end, onShow = function(body, p)
	body.p = p or body.p
	body.Draw()
	if p then body.scroll:ScrollTo(0, true) end
end })
