-- Logs: how your raids went. What is getting better, and what to work on next.
local _, L = ...
local UI = WoWMobile.UI
local W = 328
local app = WoWMobile:RegisterApp({ id = "logs", name = "Logs", icon = "Interface\\AddOns\\WoWMobile_Logs\\icon", color = { .3, .1, .2 }, version = "0.1", author = "WoW Mobile", start = "main",
	onInit = function(app)
		app:After(6, function() -- a new evening came in since the last time
			L.Load()
			local n = L.nights[#L.nights]
			if not n or L.SAMPLE then return end
			if app.charDB.seen and n.t > app.charDB.seen then
				app:Notify({ title = n.raid.name .. " is in", text = ("%d %s, %d on average. Best: %s with %d."):format(#n.kills, #n.kills == 1 and "kill" or "kills", n.avg, n.top.boss.name, n.top.p), screen = "night", arg = n })
			end
			app.charDB.seen = math.max(app.charDB.seen or 0, n.t)
		end)
	end })
app.logs = L
app:SetTabs({ { screen = "main", label = "Bosses", glyph = "shield" }, { screen = "nights", label = "Raid nights", glyph = "moon" } })

-- the colors raiders know: grey, green, blue, purple, orange, pink, gold
local RANK = { { 100, { .9, .8, .5 } }, { 99, { .93, .46, .71 } }, { 95, { 1, .52, .1 } }, { 75, { .62, .3, .95 }, true }, { 50, { .1, .44, .92 }, true }, { 25, { .2, .78, .25 } }, { 0, { .6, .6, .62 } } }
local function rank(p) for _, r in ipairs(RANK) do if p >= r[1] then return r[2], r[3] and "white" or "black" end end return RANK[#RANK][2], "black" end
-- a parse on its color
local function badge(parent, w, h, size)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, h)
	local bg = UI.Box(f, math.min(h / 2 - 1, 12), "raised")
	local t = UI.Text(f, "", { size = size, weight = "bold", justify = "CENTER", width = w })
	t:SetPoint("CENTER")
	function f:Set(p)
		local c, ink = rank(p)
		bg:SetColor(c)
		UI.Paint(t, "SetTextColor", ink)
		t:SetText(("%d"):format(p))
	end
	return f
end
-- one bar for each kill or evening, the newest on the right. With labels: its number above, the day below.
local function bars(parent, w, h, most, wide, labels)
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(w, h)
	local foot, head = labels and 18 or 0, labels and 18 or 0
	local b = {}
	for i = 1, most do
		local t = f:CreateTexture(nil, "ARTWORK")
		t:SetTexture("Interface\\Buttons\\WHITE8X8")
		t:SetWidth(wide)
		b[i] = { t }
		if labels then
			b[i][2] = UI.Text(f, "", { size = 12, weight = "bold", justify = "CENTER" })
			b[i][2]:SetPoint("BOTTOM", t, "TOP", 0, 4)
			b[i][3] = UI.Text(f, "", { size = 10, color = "sub", justify = "CENTER" })
			b[i][3]:SetPoint("TOP", t, "BOTTOM", 0, -5)
		end
	end
	function f:Set(list) -- { { parse, day }, ... }
		local n = math.min(#list, most)
		local gap = labels and math.min(w / math.max(n, 1), 84) or wide + 3
		local left = labels and (w - n * gap) / 2 or 0
		for i, e in ipairs(b) do
			local v = i <= n and list[#list - n + i]
			for _, o in ipairs(e) do o:SetShown(v and true or false) end
			if v then
				e[1]:ClearAllPoints()
				if labels then e[1]:SetPoint("BOTTOM", f, "BOTTOMLEFT", left + (i - .5) * gap, foot) else e[1]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", (i - n) * gap, 0) end
				e[1]:SetHeight(math.max(2, (h - foot - head) * v[1] / 100))
				UI.Paint(e[1], "SetVertexColor", (rank(v[1])))
				if labels then e[2]:SetText(("%d"):format(v[1])) e[3]:SetText(v[2]) end
			end
		end
	end
	return f
end
local function card(s, h, onClick)
	local f = CreateFrame(onClick and "Button" or "Frame", nil, s.body)
	f:SetSize(W, h)
	UI.Box(f, 16, "surface")
	if onClick then f:RegisterForClicks("LeftButtonUp") f:SetScript("OnClick", onClick) end
	return f
end
local function kills(n) return n == 1 and "1 kill" or n .. " kills" end
-- "up 12", in its color. A few points are luck, not progress.
local function change(t, d, before)
	local same = math.abs(d) < 3
	t:SetText(same and "About the same as the " .. before or ("%s %d from the %s"):format(d > 0 and "Up" or "Down", math.abs(d) + .5, before))
	UI.Paint(t, "SetTextColor", same and "sub" or d > 0 and "good" or "warn")
end

-- a row with a parse at its end
local function row(parent)
	local b = UI.Button(parent, { text = "", style = "plain", width = W, height = 58, onClick = function(self) if self.go then self.go() end end })
	b.name = UI.Text(b, "", { size = 15, weight = "medium", width = 212 })
	b.name:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -10)
	b.sub = UI.Text(b, "", { size = 12, color = "sub", width = 212 })
	b.sub:SetPoint("TOPLEFT", b, "TOPLEFT", 4, -32)
	b.bars = bars(b, 50, 26, 6, 5)
	b.bars:SetPoint("RIGHT", b, "RIGHT", -58, 0)
	b.badge = badge(b, 44, 28, 15)
	b.badge:SetPoint("RIGHT", b, "RIGHT", -2, 0)
	return b
end

---------------------------------------------------------------------------
-- One raid: how it goes, what to work on, every boss
---------------------------------------------------------------------------
app:AddScreen("main", { title = "Your raids", build = function(body)
	L.Load()
	local s = UI.Scroll(body)
	if not L.raids[app.db.raid or 1] then app.db.raid = 1 end
	local seg = {}
	for i, r in ipairs(L.raids) do seg[i] = { i, r.name } end
	if #seg > 1 then s:Add(UI.Segment(s.body, { options = seg, width = W, get = function() return app.db.raid or 1 end, set = function(v) app.db.raid = v body.Draw() end }), 4) end

	local top = card(s, 128)
	local num = badge(top, 74, 54, 30)
	num:SetPoint("TOPLEFT", top, "TOPLEFT", 16, -16)
	local head = UI.Text(top, "Best average", { size = 15, weight = "bold" })
	head:SetPoint("TOPLEFT", top, "TOPLEFT", 104, -22)
	local done = UI.Text(top, "", { size = 12, color = "sub" })
	done:SetPoint("TOPLEFT", top, "TOPLEFT", 104, -45)
	local trend = UI.Text(top, "", { size = 13, weight = "medium", width = W - 32 })
	trend:SetPoint("TOPLEFT", top, "TOPLEFT", 16, -91)
	s:Add(top, 14)

	local work = card(s, 88, function(self) app:Open("boss", self.boss) end)
	UI.Text(work, "Work on this one next", { size = 12, weight = "medium", color = "accent" }):SetPoint("TOPLEFT", work, "TOPLEFT", 16, -14)
	local wname = UI.Text(work, "", { size = 15, weight = "bold", width = 268 })
	wname:SetPoint("TOPLEFT", work, "TOPLEFT", 16, -34)
	local wsub = UI.Text(work, "", { size = 12, color = "sub", width = 268 })
	wsub:SetPoint("TOPLEFT", work, "TOPLEFT", 16, -58)
	UI.Glyph(work, "chevron", 18, "faint"):SetPoint("RIGHT", work, "RIGHT", -12, 0)
	s:Add(work, 12)

	local none = s:Paragraph("No ranked kills here yet.")
	local title = s:Heading("Best parse on each boss")
	local rows, most = {}, 0
	for _, r in ipairs(L.raids) do most = math.max(most, #r.bosses) end
	for i = 1, most do rows[i] = s:Add(row(s.body), i == 1 and 4 or 0) end
	s:Paragraph(L.Note())

	function body.Draw()
		local r = L.raids[app.db.raid or 1]
		local any = r and r.done > 0
		top:SetShown(any) none:SetShown(not any) title:SetShown(r ~= nil)
		if any then
			num:Set(r.best)
			done:SetText(("%d of %d killed"):format(r.done, #r.bosses))
			local d, n = L.Trend(r)
			if d then change(trend, d, "raid before") else trend:SetText("Last raid: " .. L.Day(r.night.t)) UI.Paint(trend, "SetTextColor", "sub") end
		end
		local b = any and L.WorkOn(r)
		work:SetShown(b and true or false)
		if b then
			work.boss = b
			wname:SetText(b.name)
			wsub:SetText(("You usually get %d here, your best is %d."):format(b.usual, b.top.p))
		end
		for i, w in ipairs(rows) do
			local e = r and r.bosses[i]
			w:SetShown(e ~= nil)
			if e then
				w.go = e.top and function() app:Open("boss", e) end or nil
				w.name:SetText(e.name)
				UI.Paint(w.name, "SetTextColor", e.top and "text" or "faint")
				w.badge:SetShown(e.top ~= nil) w.bars:SetShown(#e.kills > 1)
				if e.top then
					w.sub:SetText(kills(#e.kills) .. (#e.kills > 1 and (", usually %d"):format(e.usual) or ""))
					w.badge:Set(e.top.p)
					local l = {}
					for j, k in ipairs(e.kills) do l[j] = { k.p } end
					w.bars:Set(l)
				else w.sub:SetText("No ranked kill yet") end
			end
		end
		s:Layout()
	end
end, onShow = function(body) body.Draw() end })

---------------------------------------------------------------------------
-- One boss: every kill
---------------------------------------------------------------------------
app:AddScreen("boss", { title = "", build = function(body)
	local s = UI.Scroll(body)
	body.scroll = s
	local head = CreateFrame("Frame", nil, s.body)
	head:SetSize(W, 62)
	local num = badge(head, 74, 54, 30)
	num:SetPoint("TOPLEFT")
	local what = UI.Text(head, "", { size = 15, weight = "bold", width = 236 })
	what:SetPoint("TOPLEFT", head, "TOPLEFT", 88, -7)
	local step = UI.Text(head, "", { size = 13, weight = "medium", width = 236 })
	step:SetPoint("TOPLEFT", head, "TOPLEFT", 88, -31)
	s:Add(head, 6)
	local box = card(s, 176)
	local chart = bars(box, W - 32, 144, 8, 26, true)
	chart:SetPoint("TOPLEFT", box, "TOPLEFT", 16, -16)
	s:Add(box, 10)
	local g = s:Add(UI.Group(s.body), 12)
	local r = {}
	for _, t in ipairs({ "Best", "Usually", "Fastest kill", "x" }) do r[#r + 1] = g:Row({ title = t, value = "", height = 46 }) end
	g:Layout()
	s:Heading("Every kill")
	local list = s:Add(UI.Group(s.body), 6)
	local rows = {}
	s:Paragraph(L.Note())
	function body.Draw()
		local b = body.boss
		body:SetTitle(b.name)
		num:Set(b.last.p)
		what:SetText("Last kill, " .. L.Day(b.last.t))
		local d = L.Step(b)
		if d then change(step, d, "one before") else step:SetText("Your first ranked kill") UI.Paint(step, "SetTextColor", "sub") end
		local l = {}
		for i, k in ipairs(b.kills) do l[i] = { k.p, date("%b ", k.t) .. tonumber(date("%d", k.t)) } end
		box:SetShown(#l > 1)
		if #l > 1 then chart:Set(l) end
		local high = 0
		for _, k in ipairs(b.kills) do high = math.max(high, k.v) end
		r[1]:Set({ value = ("%d"):format(b.top.p) }) r[2]:Set({ value = ("%d"):format(b.usual) }) r[3]:Set({ value = L.Clock(b.fast) })
		r[4]:Set({ title = "Best " .. L.metric .. " a second", value = BreakUpLargeNumbers(math.floor(high + .5)) })
		for i = 1, math.max(#rows, #b.kills) do
			local k = b.kills[#b.kills + 1 - i]
			if k and not rows[i] then rows[i] = list:Row({ title = "", sub = "", value = "", onClick = function(self) app:Open("night", self.night) end, chevron = true }) end
			rows[i]:SetShown(k ~= nil)
			if k then
				for _, n in ipairs(b.raid.nights) do for _, o in ipairs(n.kills) do if o == k then rows[i].night = n end end end
				rows[i]:Set({ title = L.Day(k.t), sub = ("%s, %s a second"):format(L.Clock(k.s), BreakUpLargeNumbers(math.floor(k.v + .5))), value = ("%d"):format(k.p) })
			end
		end
		list:Layout()
		s:Layout()
	end
end, onShow = function(body, boss)
	local new = boss and boss ~= body.boss
	body.boss = boss or body.boss
	body.Draw()
	if new then body.scroll:ScrollTo(0, true) end
end })

---------------------------------------------------------------------------
-- Evening by evening
---------------------------------------------------------------------------
app:AddScreen("nights", { title = "Raid nights", build = function(body)
	L.Load()
	local s = UI.Scroll(body)
	if #L.nights == 0 then s:Paragraph("No ranked kills yet.") end
	for i = #L.nights, math.max(1, #L.nights - 29), -1 do
		local n = L.nights[i]
		local w = s:Add(row(s.body), i == #L.nights and 4 or 0)
		w.go = function() app:Open("night", n) end
		w.name:SetText(n.raid.name)
		w.sub:SetText(L.Day(n.t) .. ", " .. kills(#n.kills))
		w.badge:Set(n.avg)
		local l = {}
		for j, k in ipairs(n.kills) do l[j] = { k.p } end
		if #l > 1 then w.bars:Set(l) else w.bars:Hide() end
	end
	s:Paragraph("The number is your average that night. " .. L.Note())
end })

app:AddScreen("night", { title = "", build = function(body)
	local s = UI.Scroll(body)
	body.scroll = s
	local head = CreateFrame("Frame", nil, s.body)
	head:SetSize(W, 62)
	local num = badge(head, 74, 54, 30)
	num:SetPoint("TOPLEFT")
	local day = UI.Text(head, "", { size = 15, weight = "bold", width = 236 })
	day:SetPoint("TOPLEFT", head, "TOPLEFT", 88, -7)
	local best = UI.Text(head, "", { size = 12, color = "sub", width = 236, lines = 2 })
	best:SetPoint("TOPLEFT", head, "TOPLEFT", 88, -30)
	s:Add(head, 6)
	local rows = {}
	local under = CreateFrame("Frame", nil, s.body)
	under:SetSize(W, 78)
	UI.Text(under, "Full report: click, then Ctrl+C", { size = 12, color = "sub" }):SetPoint("TOPLEFT", under, "TOPLEFT", 4, 0)
	local link = UI.Input(under, { hint = "", width = W })
	link:SetPoint("TOPLEFT", under, "TOPLEFT", 0, -22)
	link:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
	local note = s:Paragraph(L.Note())
	function body.Draw()
		local n = body.night
		body:SetTitle(n.raid.name)
		num:Set(n.avg)
		day:SetText(L.Day(n.t))
		best:SetText(#n.kills > 1 and ("Best: %s, %d"):format(n.top.boss.name, n.top.p) or "One kill")
		for i = 1, math.max(#rows, #n.kills) do
			local k = n.kills[i]
			if not rows[i] then rows[i] = row(s.body) end
			local w = rows[i]
			w:SetShown(k ~= nil)
			w.bars:Hide()
			if k then
				w.go = function() app:Open("boss", k.boss) end
				w.name:SetText(k.boss.name)
				local before
				for j, o in ipairs(k.boss.kills) do if o == k then before = k.boss.kills[j - 1] end end
				local d = before and k.p - before.p
				w.sub:SetText(L.Clock(k.s) .. (d and (math.abs(d) < 3 and ", about the same" or (d > 0 and ", up %d" or ", down %d"):format(math.abs(d) + .5)) or ", first kill"))
				w.badge:Set(k.p)
			end
		end
		s.items = { s.items[1] } -- in this order: the evening, its kills, the link, the note
		for i, w in ipairs(rows) do s:Add(w, i == 1 and 8 or 0) end
		local real = not L.SAMPLE and type(n.code) == "string" and n.code:match("^%w+$")
		under:SetShown(real and true or false)
		link:SetText(real and "https://forever.warcraftlogs.com/reports/" .. n.code or "")
		s:Add(under, 14)
		s:Add(note, 8, 20)
	end
end, onShow = function(body, night)
	local new = night and night ~= body.night
	body.night = night or body.night
	body.Draw()
	if new then body.scroll:ScrollTo(0, true) end
end })
