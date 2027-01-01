-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Logs: Warcraft Logs on the phone. Rankings and search, then a guild or a player, their parses, a fight, one player in it, and the timeline.
local _, L = ...
local UI = WoWMobile.UI
local WHITE = "Interface\\Buttons\\WHITE8X8"
local W, X = 328, 16 -- how wide a page's things are: 328 on a phone, more on a tablet (each page sets it first)
local function room(body) W = body:GetWidth() - 2 * X end
-- the columns below are written for a phone; on a wider page the numbers move apart and the names get the room
local IN = 4 -- and everything a little further in, away from the card's edge
local function fit(c)
	local k = (W - 2 * IN) / 340
	local o = {}
	for i = 1, 7 do o[i] = c[i] end -- (not every column has them all)
	o[1] = c[1] + IN
	if c[3] == "RIGHT" and c[1] + c[2] >= 324 then o[1] = W - 14 - c[2] -- the last one ends where the lines do
	elseif c[3] == "RIGHT" and c[1] >= 100 then o[1] = (c[1] + c[2]) * k - c[2] + IN elseif c[3] == "LEFT" then o[2] = c[2] * k end
	return o
end
local app = WoWMobile:RegisterApp({ id = "logs", name = "Logs", icon = "Interface\\AddOns\\WoWMobile_Logs\\icon", mark = "Interface\\AddOns\\WoWMobile_Logs\\mark", marks = true, color = { .659, .251, .176 }, version = "0.22", author = "WoW Mobile", tablet = true, start = "main" })
app.logs = L
app:SetTabs({ { screen = "main", label = "Rankings", glyph = "signal" }, { screen = "me", label = "You", glyph = "person" }, { screen = "mine", label = "Your guild", glyph = "shield" } })

---------------------------------------------------------------------------
-- Colors and small pieces
---------------------------------------------------------------------------
local RANK = { { 100, { .9, .8, .5 }, { .6, .48, .1 } }, { 99, { .89, .41, .66 }, { .75, .2, .48 } }, { 95, { 1, .5, 0 }, { .8, .38, 0 } }, { 75, { .72, .36, 1 }, { .5, .15, .8 } }, { 50, { .2, .55, 1 }, { 0, .35, .8 } }, { 25, { .32, .9, .3 }, { .05, .52, .05 } }, { 0, { .62, .62, .62 }, { .42, .42, .42 } } }
local QUALITY = { artifact = 100, astounding = 99, legendary = 95, epic = 75, rare = 50, uncommon = 25, common = 0 }
local CLASS = { Warrior = { .78, .61, .43 }, Paladin = { .96, .55, .73 }, Hunter = { .67, .83, .45 }, Rogue = { 1, .96, .41 }, Priest = { 1, 1, 1 }, Shaman = { .15, .5, 1 }, Mage = { .25, .78, .92 }, Warlock = { .55, .55, .95 }, Druid = { 1, .49, .04 } }
local SPEC = { DruidBalance = "Spell_Nature_StarFall", DruidFeral = "Ability_Druid_CatForm", DruidGuardian = "Ability_Racial_BearForm", DruidRestoration = "Spell_Nature_HealingTouch", ["HunterBeast Mastery"] = "Ability_Hunter_BeastTaming", HunterMarksmanship = "Ability_Marksmanship", HunterSurvival = "Ability_Hunter_SwiftStrike",
	MageArcane = "Spell_Holy_MagicalSentry", MageFire = "Spell_Fire_FireBolt02", MageFrost = "Spell_Frost_FrostBolt02", PaladinHoly = "Spell_Holy_HolyBolt", PaladinProtection = "Spell_Holy_DevotionAura", PaladinRetribution = "Spell_Holy_AuraOfLight", PriestDiscipline = "Spell_Holy_WordFortitude", PriestHoly = "Spell_Holy_HolyBolt", PriestShadow = "Spell_Shadow_ShadowWordPain",
	RogueAssassination = "Ability_Rogue_Eviscerate", RogueCombat = "Ability_BackStab", RogueSubtlety = "Ability_Stealth", ShamanElemental = "Spell_Nature_Lightning", ShamanEnhancement = "Spell_Nature_LightningShield", ShamanRestoration = "Spell_Nature_MagicImmunity", WarlockAffliction = "Spell_Shadow_DeathCoil", WarlockDemonology = "Spell_Shadow_Metamorphosis", WarlockDestruction = "Spell_Shadow_RainOfFire",
	WarriorArms = "Ability_Warrior_SavageBlow", WarriorFury = "Ability_Warrior_InnerRage", WarriorProtection = "Ability_Warrior_DefensiveStance" }
local ANY = { Warrior = "Ability_Warrior_SavageBlow", Paladin = "Spell_Holy_DevotionAura", Hunter = "Ability_Marksmanship", Rogue = "Ability_BackStab", Priest = "Spell_Holy_WordFortitude", Shaman = "Spell_Nature_Lightning", Mage = "Spell_Holy_MagicalSentry", Warlock = "Spell_Shadow_DeathCoil", Druid = "Ability_Racial_BearForm" }
local function light() return (UI.Color("bg")) > .5 end
local function parse(t, p, text) -- a percentage in the color raiders know
	p = tonumber(p) -- ("-": not ranked yet)
	for _, r in ipairs(RANK) do if (p or 0) >= r[1] then UI.Paint(t, "SetTextColor", r[light() and 3 or 2]) break end end
	t:SetText(text or p and ("%d"):format(p) or "-")
	if not p then UI.Paint(t, "SetTextColor", "faint") end
end
local function class(t, c, text)
	local k = CLASS[c]
	UI.Paint(t, "SetTextColor", k and (light() and { k[1] * .42, k[2] * .42, k[3] * .42 } or k) or "text")
	if text then L.Say(t, text) end
end
local function specIcon(t, c, s)
	local f = c and (SPEC[c .. (s or "")] or ANY[c])
	t:SetShown(f and true or false)
	if f then t:SetTexture("Interface\\Icons\\" .. f) t:SetTexCoord(.07, .93, .07, .93) end
end
local function fill(f, color, alpha, layer) local t = f:CreateTexture(nil, layer or "BACKGROUND") t:SetTexture(WHITE) UI.Paint(t, "SetVertexColor", color, alpha) return t end

-- a line of a table. cols = { { x, width, justify, size, color, weight, y }, ... }
local function line(parent, h, cols, onClick)
	local r = CreateFrame("Button", nil, parent)
	r:SetSize(W, h)
	r.back = fill(r, "line", nil, "BORDER") -- between it and the one above
	if UI.Hair then UI.Hair(r.back) else r.back:SetHeight(1) end
	r.back:SetPoint("TOPLEFT", r, "TOPLEFT", 14, 0)
	r.back:SetPoint("TOPRIGHT", r, "TOPRIGHT", -14, 0)
	r.over = CreateFrame("Frame", nil, r) -- lights up under the pointer
	r.over:SetPoint("TOPLEFT", 6, -2)
	r.over:SetPoint("BOTTOMRIGHT", -6, 2)
	UI.Box(r.over, 12, "raised")
	r.over:Hide()
	r.icon = L.Pic(r, 24)
	r.icon:Hide()
	for i, c in ipairs(cols) do
		c = fit(c)
		local t = UI.Text(r, "", { size = c[4] or 13, justify = c[3], width = c[2], color = c[5] or "text", weight = c[6] })
		t:SetPoint(c[3] == "RIGHT" and "RIGHT" or "LEFT", r, c[3] == "RIGHT" and "LEFT" or "LEFT", c[3] == "RIGHT" and c[1] + c[2] or c[1], c[7] or 0)
		r[i] = t
	end
	r:RegisterForClicks("LeftButtonUp")
	r:SetScript("OnClick", function(self) if self.go then self.go(self) end end)
	r:SetScript("OnEnter", function(self) if self.go then self.over:Show() end end)
	r:SetScript("OnLeave", function(self) self.over:Hide() end)
	return r
end
local function head(s, cols) -- the names of the columns: the first line on the card of the list that comes next
	local r = CreateFrame("Frame", nil, s.body)
	s.heads = r
	r:SetSize(W, 22)
	r.t = {}
	for i, c in ipairs(cols) do
		c = fit(c)
		local t = UI.Text(r, c[4], { size = 11, color = "sub", justify = c[3], width = c[2] })
		t:SetPoint("LEFT", r, "LEFT", c[1], 0)
		r.t[i] = t
	end
	return s:Add(r, 14, X)
end
-- lines that are made as they are needed. make(parent), draw(line, entry, number). The page keeps what stands after them at the end.
local function list(s, make, draw, most)
	local l, top = { rows = {}, most = most or 50 }, s.heads
	s.heads = nil
	local card = CreateFrame("Frame", nil, s.body) -- they all lie on it
	card:SetFrameLevel(s.body:GetFrameLevel())
	UI.Box(card, 20, "surface")
	local tail = s:Add(CreateFrame("Frame", nil, s.body), 0) -- its lower edge
	tail:SetSize(W, 5)
	local more = UI.Button(s.body, { text = "Show more", style = "soft", width = W, onClick = function() l.most = l.most + 50 l:Set(l.data) end })
	s:Add(more, 10, X)
	function l:Set(data)
		self.data = data
		local n = math.min(#data, self.most)
		for i = 1, math.max(n, #self.rows) do
			local r = self.rows[i]
			if i <= n and not r then
				r = s:Add(make(s.body), i == 1 and (top and 1 or 14) or 0, X)
				r:SetFrameLevel(card:GetFrameLevel() + 3)
				local it = table.remove(s.items)
				if i == 1 then self.first = it end
				for at, e in ipairs(s.items) do if e.w == tail then table.insert(s.items, at, it) break end end
				self.rows[i] = r
			end
			r:SetShown(i <= n)
			if i <= n then r.back:SetShown(i > 1 or top ~= nil and top:IsShown()) r.go = nil draw(r, data[i], i) end
		end
		more:SetShown(#data > n)
		card:SetShown(n > 0)
		tail:SetShown(n > 0)
		if n > 0 then
			local names = top and top:IsShown()
			self.first.gap = names and 1 or 14
			card:SetPoint("TOPLEFT", names and top or self.rows[1], "TOPLEFT", 0, 5)
			card:SetPoint("BOTTOMRIGHT", self.rows[n], "BOTTOMRIGHT", 0, -5)
		end
		s:Layout()
	end
	return l
end
-- What the phone waits for, and the button that gets it. An addon can't go online: a /reload hands the list to the Charging Dock.
local function fresh() -- draws the page that is open again
	local n = app:CurrentScreen()
	local p = n and app.screens[n]
	if p and p.def.onShow then p.def.onShow(p.body) end
end
local function due() local s = 2 for _, e in ipairs(L.Waiting(app)) do s = s + (e.kind == "guild" and 12 or 3) end return s end -- how long the dock should need
local function ready() return GetTime() - L.start >= due() end
local function check()
	local l, unsent = L.Waiting(app), false
	for _, e in ipairs(l) do if L.unsent[e] then unsent = true end end
	if #l == 0 then return end
	if not unsent and not L.tried and not app.db.old then
		if not ready() then return end
		L.New(app)
		return fresh()
	end
	if InCombatLockdown() then return end
	local n = app:CurrentScreen()
	local p = n and app.screens[n]
	app.db.back = { n = n, arg = p and p.body.arg, q = n == "main" and p and p.body.box:GetText() or nil, at = time() }
	if C_UI and C_UI.Reload then C_UI.Reload() else ReloadUI() end
end
app.Check = check
-- "Update" at the top of a page. What the dock brought since the last /reload can be loaded as it is; for what is newer than that the
-- dock has to be asked, and only a /reload takes the question out of the game.
-- page() -> what the page shows: kind, key, label, who asks, and its shelf and key in the data
local FRESH = 600 -- not older than this is new enough
local function update(page)
	local kind, key, label, who, shelf, at = page()
	if not kind then return end
	local function new() local t = L.Time(shelf, at) return t and time() - t < FRESH end
	if not L.tried and not app.db.old and L.New(app) and new() then return fresh() end
	local function go()
		app.db.told = true
		L.Ask(app, kind, key, label, who)
		if InCombatLockdown() then fresh() else check() end -- (in a fight it waits on the list)
	end
	if app.db.told then return go() end
	app:Alert({ title = "Update this page?", text = "Your screen reloads for a moment, and you come back here with the newest logs. Keep the Charging Dock open.",
		buttons = { { "Not now" }, { "Update", go, primary = true } } })
end
local function updater(body, page)
	local b = UI.Button(body, { text = "Update", style = UI.IsGlass() and "soft" or "plain", width = 74, height = 30, size = 13, onClick = function() update(page) end })
	b:SetPoint("BOTTOMRIGHT", body, "TOPRIGHT", -X, 11)
	b:SetFrameLevel(body:GetFrameLevel() + 20)
	function b:Refresh()
		local kind, key = page()
		self:SetShown(L.real and kind ~= nil and not L.Asked(app, kind, key))
	end
	b:Hide()
	return b
end
local function waitbar(s, body) -- at the bottom, over the page: nothing jumps when it comes or goes
	local f = CreateFrame("Frame", nil, body)
	f:SetSize(W, 50)
	f:SetPoint("BOTTOM", body, "BOTTOM", 0, 8)
	f:SetFrameLevel(body:GetFrameLevel() + 14)
	f:EnableMouse(true)
	UI.Box(f, 20, "sheet")
	f.text = UI.Text(f, "", { size = 13, weight = "medium", width = W - 124, lines = 2 })
	f.text:SetPoint("LEFT", f, "LEFT", 16, 0)
	f.go = UI.Button(f, { text = "Check", width = 86, height = 34, onClick = check })
	f.go:SetPoint("RIGHT", f, "RIGHT", -8, 0)
	f.back = fill(f, "line", nil, "ARTWORK")
	f.back:SetSize(90, 4)
	f.back:SetPoint("RIGHT", f, "RIGHT", -16, 0)
	f.done = fill(f, "accent", nil, "OVERLAY")
	f.done:SetHeight(4)
	f.done:SetPoint("LEFT", f.back, "LEFT", 0, 0)
	f.room = CreateFrame("Frame", nil, s.body) -- the end of the page can still be read above it
	f.room:SetSize(W, 56)
	f.room:Hide()
	f:SetScript("OnUpdate", function(self)
		local up = app.root and app.root:GetFrameLevel() + 36 -- over the soft end of the page, whichever level that is on now
		if up and self:GetFrameLevel() ~= up then self:SetFrameLevel(up) end
		if self.wait then self.done:SetWidth(math.max(1, 90 * math.min(1, (GetTime() - L.start) / due()))) end
	end)
	function f:Refresh()
		local l, unsent = L.Waiting(app), false
		local dry = #l > 0
		for _, e in ipairs(l) do
			if L.unsent[e] then unsent = true end
			dry = dry and L.Dry(e.kind)
		end
		local n = #l == 1 and "1 thing" or #l .. " things"
		self.wait = not unsent and not dry and not L.tried and not app.db.old and not ready()
		f.text:SetText(unsent and n .. " to get. Check reloads the screen." or dry and ("No more scores this hour. Goes on at %s."):format(dry) or self.wait and "Getting " .. n .. "..." or InCombatLockdown() and "Check again after the fight." or L.tried and "Nothing yet. Is the Charging Dock open?" or n .. " on the way.")
		f.go:SetShown(not self.wait)
		f.back:SetShown(self.wait) f.done:SetShown(self.wait)
		f:SetShown(#l > 0)
		if self.onRoom then self.onRoom(#l > 0) end
		if f.room:IsShown() ~= (#l > 0) then f.room:SetShown(#l > 0) s:Layout() end
	end
	f:Hide()
	return f
end
app.onInit = function()
	if type(app.db.ask) ~= "table" then app.db.ask = {} end
	local back = app.db.back
	app.db.back = nil
	if type(back) == "table" and back.n and app.defs[back.n] and time() - (back.at or 0) < 120 then -- after Check: the page it was on
		C_Timer.After(.05, function() -- the logs first: reading them takes a moment, and then everything is there at once
			L.Load()
			-- the newest file had it when it was loaded, and still it wasn't there: this game reads such files only once
			if app.db.tried and not app.db.old then for _, e in ipairs(app.db.ask) do local d = L.D.done[e.kind .. ":" .. e.key] if d and d[1] >= e.at and d[1] + 3 < app.db.tried then app.db.old = true end end end
			app.db.tried = nil
			L.start = GetTime()
			local go = app.Resume or app.Open -- (a phone before alpha15)
			go(app, back.n, back.arg)
			local m = back.q and back.q ~= "" and app.screens.main
			if m then m.body.box:SetText(back.q) end
			local function look() -- the dock is quick: what it got shows by itself
				if #L.Waiting(app) == 0 or L.tried or app.db.old then return end
				if not ready() then return C_Timer.After(.5, look) end
				L.New(app)
				fresh()
			end
			look()
		end)
	end
end

-- a page that isn't here yet: the phone asks the dock for it
local function missing(s)
	local f = CreateFrame("Frame", nil, s.body)
	f:SetSize(W, 132)
	UI.Box(f, 20, "surface")
	local t = UI.Text(f, "", { size = 14, weight = "bold", width = W - 32, lines = 2 })
	t:SetPoint("TOPLEFT", f, "TOPLEFT", 16, -16)
	local d = UI.Text(f, "", { size = 12, color = "sub", width = W - 32, lines = 3 })
	d:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -6)
	local b = UI.Button(f, { text = "Get it", width = 110, onClick = function() L.Ask(app, f.kind, f.key, f.label, f.who) f:Set(f.kind, f.key, f.label, f.who) if s.bar then s.bar:Refresh() end end })
	b:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 14)
	function f:Set(kind, key, label, who)
		key = tostring(key)
		self.kind, self.key, self.label, self.who = kind, key, label, who
		local asked, none = L.Asked(app, kind, key), L.None(kind, key)
		t:SetText(label)
		local dry = L.Dry(kind)
		d:SetText(asked and (L.unsent[asked] and "On the list. Add more, or press Check." or dry and ("Warcraft Logs gives no more scores this hour. It comes by itself after %s."):format(dry) or "The Charging Dock is getting it.") or none and none .. "." or "Not on your phone yet.")
		b:SetText(none and "Try again" or "Get it")
		b:SetShown(not asked)
		f:SetHeight(asked and (dry and 92 or 74) or 132)
		self:Show()
		s:Layout()
	end
	function f:Say(label, why) -- it is here, and there is nothing in it
		self.kind = nil
		t:SetText(label)
		d:SetText(why)
		b:Hide()
		f:SetHeight(74)
		self:Show()
		s:Layout()
	end
	f:Hide()
	return s:Add(f, 14, X)
end
local function chooser(s, gap, onClick) -- a row that leads to another page
	local b = CreateFrame("Button", nil, s.body)
	b:SetSize(W, 48)
	UI.Box(b, 20, "surface")
	b.name = UI.Text(b, "", { size = 15, weight = "medium", width = W - 60 })
	b.name:SetPoint("LEFT", b, "LEFT", 16, 0)
	UI.Glyph(b, "chevron", 14, "faint"):SetPoint("RIGHT", b, "RIGHT", -14, 0)
	b.over = CreateFrame("Frame", nil, b)
	b.over:SetPoint("TOPLEFT", 4, -4)
	b.over:SetPoint("BOTTOMRIGHT", -4, 4)
	UI.Box(b.over, 16, "raised")
	b.over:Hide()
	b:RegisterForClicks("LeftButtonUp")
	b:SetScript("OnClick", function() app:PlaySound("tap") onClick() end)
	b:SetScript("OnEnter", function(self) self.over:Show() end)
	b:SetScript("OnLeave", function(self) self.over:Hide() end)
	return s:Add(b, gap, X), b.name
end
local function screen(name, title, build, draw, page) -- every page: a scroll, what is on it, and where the data is from
	app:AddScreen(name, { title = title, keep = function(arg) return arg end, restore = function(arg) return arg end, build = function(body)
		L.Load()
		room(body)
		local s = UI.Scroll(body)
		body.scroll = s
		s.bar = waitbar(s, body)
		build(body, s)
		if page then body.up = updater(body, function() return page(body) end) end
		body.note = s:Paragraph("")
		s:Add(s.bar.room, 0, X)
	end, onShow = function(body, arg)
		if arg ~= nil then body.arg = arg body.fresh = true end
		draw(body, body.arg, arg ~= nil)
		body.scroll.bar:Refresh()
		if body.up then body.up:Refresh() end
		local shelf, at
		if page then shelf, at = select(5, page(body)) end
		body.note:SetText(L.Note(shelf, at))
		body.scroll:Layout()
		if arg ~= nil then body.scroll:ScrollTo(0, true) end
	end })
end
local function go(where) app:Open(where[1], { where[2], where[3] }) end
local function openFight(code, f, name, who) app:Open("fight", { code = code, f = f, name = name, who = who }) end

---------------------------------------------------------------------------
-- Rankings, with the search on top
---------------------------------------------------------------------------
app:AddScreen("main", { title = "Logs", keep = function(_, body) return nil, body and body.box:GetText() or "" end, returned = function(body, q) if q ~= "" and body.box:GetText() ~= q then body.box:SetText(q) end end, build = function(body)
	L.Load()
	room(body)
	local text = ""
	local area = CreateFrame("Frame", nil, body)
	area:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -54)
	area:SetSize(body:GetWidth(), body:GetHeight() - 54)
	local s = UI.Scroll(area)
	body.scroll = s
	s.bar = waitbar(s, body)
	-- what the search finds
	local found = list(s, function(p)
		local r = line(p, 46, { { 10, 240, "LEFT", 14, nil, "medium", 8 }, { 10, 240, "LEFT", 12, "sub", nil, -10 }, { 256, 70, "RIGHT", 12, "sub" } })
		return r
	end, function(r, e)
		if e.kind == "player" then class(r[1], e.class, e.name) else UI.Paint(r[1], "SetTextColor", "text") L.Say(r[1], e.name) end
		L.Say(r[2], e.sub)
		r[3]:SetText(e.kind == "player" and "Player" or "Guild")
		r.go = function() go(e.go) end
	end, 30)
	local lost = missing(s)
	local lostG = missing(s)
	-- the rankings
	local z = {}
	for i, e in ipairs(L.zones) do z[i] = { e.id, e.name } end
	local function zone() for _, e in ipairs(L.zones) do if e.id == app.db.zone then return e end end return L.zones[2] or L.zones[1] end
	local function boss()
		local e = zone()
		if not e then return end
		for _, b in ipairs(e.bosses) do if b[1] == app.db.boss then return b end end
		for _, b in ipairs(e.bosses) do if L.D.rankings[b[1] .. ":dps"] then return b end end
		return e.bosses[1]
	end
	body.Boss, body.Zone = boss, zone
	body.up = updater(body, function()
		local b, key = boss(), nil
		if not b or strtrim(text) ~= "" then return end
		key = b[1] .. ":" .. (app.db.metric or "dps")
		if L.D.rankings[key] then return "rankings", key, "The rankings of " .. b[2], nil, "rankings", key end
	end)
	local seg = #z > 1 and s:Add(UI.Segment(s.body, { options = z, width = W, get = function() local e = zone() return e and e.id end, set = function(v) app.db.zone, app.db.boss = v, nil body.Draw(true) end }), 10, X)
	local pick, pname = chooser(s, 10, function() app:Open("bosses", zone()) end)
	local metric = s:Add(UI.Segment(s.body, { options = { { "dps", "Damage" }, { "hps", "Healing" }, { "speed", "Speed" } }, width = W, get = function() return app.db.metric or "dps" end, set = function(v) app.db.metric = v body.Draw(true) end }), 10, X)
	local cols = head(s, { { 4, 26, "RIGHT", "#" }, { 64, 150, "LEFT", "Name" }, { 214, 60, "RIGHT", "" }, { 276, 56, "RIGHT", "Time" } })
	local ranks = list(s, function(p)
		local r = line(p, 44, { { 2, 28, "RIGHT", 13, "sub" }, { 64, 160, "LEFT", 14, nil, "medium", 8 }, { 64, 160, "LEFT", 11, "sub", nil, -9 }, { 214, 60, "RIGHT", 14, nil, "bold" }, { 276, 56, "RIGHT", 12, "sub" } })
		r.icon:SetSize(24, 24)
		r.icon:SetPoint("LEFT", r, "LEFT", 39, 0)
		return r
	end, function(r, e, i)
		local speed = (app.db.metric or "dps") == "speed"
		r[1]:SetText(i)
		for n = 2, 3 do r[n]:SetPoint("LEFT", r, "LEFT", speed and 46 or 68, n == 2 and 8 or -9) end
		if speed then
			UI.Paint(r[2], "SetTextColor", "text")
			L.Say(r[2], e.g or "No guild")
			r[3]:SetText(L.Where(e) .. ", " .. L.Day(e.t))
			r[4]:SetText(L.Clock(e.s))
			r[5]:SetText(e.deaths or 0)
			r.go = function() if e.gid then app:Open("guild", { e.gid, e }) else openFight(e.code, e.f, boss()[2]) end end
		else
			class(r[2], e.class, e.name)
			L.Say(r[3], (e.g and e.g .. ", " or "") .. (e.region or ""))
			r[4]:SetText(L.Num(e.v))
			r[5]:SetText(L.Clock(e.s))
			r.go = function() app:Open("char", { L.Key(e.name, e.server, e.region), e }) end
		end
		specIcon(r.icon, not speed and e.class, e.spec)
	end)
	local none = missing(s)
	local note = s:Paragraph("")
	local empty = UI.Empty and s:Add(UI.Empty(s.body, W, { icon = app.icon, mark = app.mark, marks = true }), 16, X)
	if empty then empty:Say("Nothing here yet", "The Charging Dock on your computer brings the rankings from Warcraft Logs, with your own API key.") end
	s:Add(s.bar.room, 0, X)
	function body.Draw(fresh)
		local want = strtrim(text)
		local searching = want ~= ""
		local f = L.Find(want)
		if fresh then found.most, ranks.most = 30, 50 end
		found:Set(searching and f or {})
		lost:Hide() lostG:Hide() none:Hide()
		if searching and #f == 0 then lost:Set("player", want, "Player: " .. want) lostG:Set("guild", want, "Guild: " .. want) end
		local b = boss()
		if seg then seg:SetShown(not searching) seg:Refresh() end
		pick:SetShown(not searching and b ~= nil) metric:SetShown(not searching and b ~= nil)
		metric:Refresh()
		local m = app.db.metric or "dps"
		local rows = b and L.D.rankings[b[1] .. ":" .. m]
		if b then pname:SetText(b[2]) end
		cols:SetShown(not searching and rows ~= nil)
		cols.t[2]:SetText(m == "speed" and "Guild" or "Name")
		cols.t[2]:SetPoint("LEFT", cols, "LEFT", m == "speed" and 46 or 68, 0)
		cols.t[3]:SetText(m == "dps" and "DPS" or m == "hps" and "HPS" or "Time")
		cols.t[4]:SetText(m == "speed" and "Deaths" or "Time")
		ranks:Set(not searching and rows or {})
		if b and not rows and not searching then none:Set("rankings", b[1] .. ":" .. m, b[2] .. (m == "dps" and ", damage" or m == "hps" and ", healing" or ", speed")) end
		s.bar:Refresh()
		body.up:Refresh()
		note:SetText(L.real and L.Note("rankings", b and b[1] .. ":" .. m) or "Nothing from Warcraft Logs yet. The Charging Dock brings it, with your own API key.")
		if empty then empty:SetShown(not L.real) note:SetShown(L.real and true or false) end
		s:Layout()
		if fresh then s:ScrollTo(0, true) end
	end
	local box = UI.Input(body, { hint = "Search for a player or guild", search = true, max = 40, clear = true, width = W, onChange = function(t) text = t if body.Draw then body.Draw(true) end end })
	box:SetPoint("TOP", body, "TOP", 0, -4)
	body.box = box
end, onShow = function(body) body.Draw() end })

screen("bosses", "Choose a boss", function(body, s)
	body.list = list(s, function(p) return line(p, 46, { { 10, 280, "LEFT", 15, nil, "medium" } }) end, function(r, b)
		r[1]:SetText(b[2])
		r.go = function() if body.of then app.db.gboss = b[1] or nil else app.db.boss = b[1] end app:Back() end
	end)
end, function(body, z)
	if not z then return end
	body.of = z.of
	body:SetTitle(z.name)
	local l = {}
	if z.of then l[1] = { false, "All bosses" } end
	for _, b in ipairs(z.bosses) do l[#l + 1] = b end
	body.list:Set(l)
end)

---------------------------------------------------------------------------
-- A character: how they do on each boss
---------------------------------------------------------------------------
local function three(parent, labels) -- a row of numbers with small names under them
	local f = CreateFrame("Frame", nil, parent)
	f:SetSize(W, 64)
	UI.Box(f, 20, "surface")
	for i, l in ipairs(labels) do
		local w = W / #labels
		f[i] = UI.Text(f, "", { size = 20, weight = "bold", justify = "CENTER", width = w - 6 })
		f[i]:SetPoint("TOP", f, "TOPLEFT", (i - .5) * w, -11)
		local t = UI.Text(f, l, { size = 11, color = "sub", justify = "CENTER", width = w - 4 })
		t:SetPoint("TOP", f, "TOPLEFT", (i - .5) * w, -40)
	end
	return f
end
local function character(name, mine)
	screen(name, "", function(body, s)
		local top = CreateFrame("Frame", nil, s.body)
		top:SetSize(W, 48)
		body.icon = L.Pic(top, 40)
		body.icon:SetPoint("LEFT", top, "LEFT", 2, 0)
		body.name = UI.Text(top, "", { size = 18, weight = "bold", width = W - 60 })
		body.name:SetPoint("TOPLEFT", top, "TOPLEFT", 54, -4)
		body.sub = UI.Text(top, "", { size = 12, color = "sub", width = W - 60 })
		body.sub:SetPoint("TOPLEFT", top, "TOPLEFT", 54, -28)
		s:Add(top, 2, X)
		body.guild, body.gname = chooser(s, 10, function() if body.gid then app:Open("guild", { body.gid }) end end)
		local z = {}
		for i, e in ipairs(L.zones) do z[i] = { e.id, e.name } end
		body.zone = L.zones[2] and L.zones[2].id or L.zones[1] and L.zones[1].id
		if #z > 1 then body.seg = s:Add(UI.Segment(s.body, { options = z, width = W, get = function() return body.zone end, set = function(v) body.zone = v body.Zone() end }), 10, X) end
		body.avg = s:Add(three(s.body, { "Best avg.", "Median avg.", "All Stars" }), 10, X)
		body.pos = s:Add(three(s.body, { "World", "Region", "Server" }), 10, X)
		body.cols = head(s, { { 10, 150, "LEFT", "Boss" }, { 196, 40, "RIGHT", "Best" }, { 238, 42, "RIGHT", "Med." }, { 282, 50, "RIGHT", "DPS" } })
		body.list = list(s, function(p) return line(p, 46, { { 10, 186, "LEFT", 14, nil, "medium", 8 }, { 10, 186, "LEFT", 11, "sub", nil, -9 }, { 196, 40, "RIGHT", 16, nil, "bold" }, { 238, 42, "RIGHT", 13 }, { 282, 50, "RIGHT", 13, "sub" } }) end, function(r, b)
			local e = b.e
			r[1]:SetText(b.name)
			UI.Paint(r[1], "SetTextColor", e and "text" or "faint")
			r[2]:SetText(e and not e.kills and ("From %s's leaderboard"):format(body.part) or e and ("%d %s, fastest %s"):format(e.kills, e.kills == 1 and "kill" or "kills", L.Clock(e.fast)) or body.part and "Not known yet" or "No kill")
			parse(r[3], e and e.best) parse(r[4], e and e.med)
			r[5]:SetText(e and L.Num(e.v) or "")
			r.go = e and e.kills and function() app:Open("parses", { body.key, b.id, body.who }) end or e and e.code and function() openFight(e.code, e.f, b.name, body.who.name) end or nil
		end)
		body.miss = missing(s)
		function body.Zone()
			local c = L.D.characters[body.key]
			local e = c and c.zones and c.zones[body.zone]
			local unknown = not c or c.miss and c.miss[body.zone]
			local known, g = nil, nil
			if unknown then known, g = L.FromGuild(body.who) end
			local part = known and known[body.zone]
			body.part = part and (g.name or "the guild")
			if body.seg then body.seg:SetShown(c ~= nil or known ~= nil) body.seg:Refresh() end
			body.pos:SetShown(e ~= nil)
			for _, f in ipairs({ body.avg, body.cols }) do f:SetShown(e ~= nil or part ~= nil) end
			local rows = {}
			if e then
				parse(body.avg[1], e.best, ("%.1f"):format(e.best)) parse(body.avg[2], e.med, ("%.1f"):format(e.med))
				body.avg[3]:SetText(e.points and L.Num(e.points) or "-")
				body.pos[1]:SetText(e.rank and L.Num(e.rank) or "-") body.pos[2]:SetText(e.regionrank and L.Num(e.regionrank) or "-") body.pos[3]:SetText(e.serverrank and L.Num(e.serverrank) or "-")
				for _, z in ipairs(L.zones) do if z.id == body.zone then for _, b in ipairs(z.bosses) do rows[#rows + 1] = { id = b[1], name = b[2], e = e.bosses[b[1]] } end end end
			end
			if part then -- what the guild's leaderboard has of them
				parse(body.avg[1], part.best, ("%.1f"):format(part.best)) parse(body.avg[2], nil) body.avg[3]:SetText("-")
				for _, z in ipairs(L.zones) do if z.id == body.zone then for _, b in ipairs(z.bosses) do rows[#rows + 1] = { id = b[1], name = b[2], e = part.bosses[b[1]] } end end end
			end
			body.list:Set(rows)
			body.miss:Hide()
			if part then body.miss:Set("character", body.key, "Kills, medians and ranks")
			elseif c and not e and not unknown and not L.Asked(app, "character", body.key) and not L.None("character", body.key) then
				body.miss:Say(c.name or "", next(c.zones or {}) and "Warcraft Logs shows no ranked kills in this raid." or "Warcraft Logs shows no ranked kills yet.")
			elseif not e and body.who then body.miss:Set("character", body.key, body.who.name) end
			s:Layout()
		end
	end, function(body, arg)
		local me, self = nil, nil
		if mine then me, self = L.Me() end
		local key = arg and arg[1] or me
		body.key = key
		local c = key and L.D.characters[key]
		local who = c or arg and arg[2] or self
		body.who = who
		body:SetTitle(mine and "You" or "Character")
		body.icon:SetShown(who ~= nil)
		if who then
			class(body.name, who.class, who.name)
			specIcon(body.icon, who.class, who.spec)
			body.sub:SetText((who.spec and who.spec .. " " or "") .. (who.class or "") .. ", " .. L.Where(who))
		else
			UI.Paint(body.name, "SetTextColor", "text")
			body.name:SetText(mine and "Your character" or "")
			body.sub:SetText(mine and "The Charging Dock will know who you are." or "")
		end
		body.gid = who and who.gid
		body.guild:SetShown(who and who.g and body.gid and true or false)
		if who and who.g then L.Say(body.gname, who.g) end
		body.Zone()
	end, function(body)
		local c = body.key and L.D.characters[body.key]
		if c then return "character", body.key, c.name, nil, "characters", body.key end
	end)
end
character("char")
character("me", true)

-- every parse of one player on one boss
screen("parses", "", function(body, s)
	local top = s:Add(CreateFrame("Frame", nil, s.body), 4, X)
	top:SetSize(W, 34)
	body.icon = UI.Icon(top, 32)
	body.icon:SetPoint("LEFT", top, "LEFT", 2, 0)
	body.name = UI.Text(top, "", { size = 18, weight = "bold", width = W - 48 })
	body.name:SetPoint("LEFT", top, "LEFT", 44, 0)
	body.sum = s:Add(three(s.body, { "Best", "Median", "Kills", "Fastest" }), 12, X)
	-- the parses as points on a line, the oldest at the left
	local box = CreateFrame("Frame", nil, s.body)
	box:SetSize(W, 150)
	UI.Box(box, 20, "surface")
	local dots, joins, grid = {}, {}, {}
	for i, p in ipairs({ 100, 75, 50, 25 }) do
		local g = fill(box, "line", nil, "BORDER")
		g:SetWidth(W - 58)
		if UI.Hair then UI.Hair(g) else g:SetHeight(1) end
		g:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 42, 14 + p * 1.18)
		grid[i] = UI.Text(box, p, { size = 10, color = "sub", justify = "RIGHT", width = 22 })
		grid[i]:SetPoint("LEFT", box, "BOTTOMLEFT", 12, 14 + p * 1.18)
	end
	body.box = s:Add(box, 10, X)
	function body.Points(l)
		local n = #l
		for i = 1, math.max(n, #dots) do
			local d = dots[i]
			if i <= n and not d then
				d = box:CreateTexture(nil, "OVERLAY")
				d:SetTexture("Interface\\AddOns\\WoWMobile\\Media\\circle")
				d:SetSize(11, 11)
				dots[i] = d
				joins[i] = box:CreateLine(nil, "ARTWORK")
				joins[i]:SetTexture(WHITE)
				joins[i]:SetThickness(2)
				UI.Paint(joins[i], "SetVertexColor", "faint")
			end
			d:SetShown(i <= n)
			joins[i]:SetShown(i <= n and i > 1)
			if i <= n then
				local e = l[n + 1 - i] -- the newest comes first in the list
				local px, py = 56 + (n > 1 and (i - 1) / (n - 1) or .5) * (W - 88), 14 + e.p * 1.18
				d:ClearAllPoints()
				d:SetPoint("CENTER", box, "BOTTOMLEFT", px, py)
				for _, r in ipairs(RANK) do if e.p >= r[1] then UI.Paint(d, "SetVertexColor", r[light() and 3 or 2]) break end end
				if i > 1 then joins[i]:SetStartPoint("BOTTOMLEFT", box, dots.x, dots.y) joins[i]:SetEndPoint("BOTTOMLEFT", box, px, py) end
				dots.x, dots.y = px, py
			end
		end
	end
	body.cols = head(s, { { 10, 100, "LEFT", "Date" }, { 118, 44, "RIGHT", "Parse" }, { 166, 60, "RIGHT", "DPS" }, { 230, 50, "RIGHT", "Time" }, { 284, 46, "RIGHT", "Item lvl" } })
	body.list = list(s, function(p) return line(p, 42, { { 10, 110, "LEFT", 14, nil, "medium" }, { 118, 44, "RIGHT", 16, nil, "bold" }, { 166, 60, "RIGHT", 13 }, { 230, 50, "RIGHT", 13, "sub" }, { 284, 46, "RIGHT", 13, "sub" } }) end, function(r, e)
		r[1]:SetText(L.Day(e.t))
		parse(r[2], e.p)
		r[3]:SetText(L.Num(e.v)) r[4]:SetText(L.Clock(e.s)) r[5]:SetText(e.ilvl and ("%d"):format(e.ilvl) or "")
		r.go = function() openFight(e.code, e.f, body.boss, body.whose) end
	end)
	body.miss = missing(s)
end, function(body, arg)
	if not arg then return end
	local c, b = L.D.characters[arg[1]], L.bosses[arg[2]]
	local e = c and c.zones and b and c.zones[b.zone.id] and c.zones[b.zone.id].bosses[b.id]
	local src = c and c.bosses and c.bosses[arg[2]]
	local l = {}
	for i, x in ipairs(src or {}) do l[i] = x end
	table.sort(l, function(x, y) return x.t > y.t end)
	body.boss = b and b.name
	body:SetTitle(b and b.name or "")
	local who = c or arg[3] or {}
	body.whose = who.name
	class(body.name, who.class, who.name or "")
	specIcon(body.icon, who.class, who.spec)
	body.sum:SetShown(e ~= nil)
	if e then parse(body.sum[1], e.best) parse(body.sum[2], e.med) body.sum[3]:SetText(e.kills) body.sum[4]:SetText(L.Clock(e.fast)) end
	body.box:SetShown(#l > 1)
	if #l > 1 then body.Points(l) end
	body.cols:SetShown(#l > 0)
	body.list:Set(l)
	body.miss:Hide()
	if #l == 0 then body.miss:Set("parses", arg[1] .. ":" .. tostring(arg[2]), ("%s on %s"):format(who.name or "", body.boss or "")) end
end, function(body)
	local c = body.arg and L.D.characters[body.arg[1]]
	if c then return "character", body.arg[1], c.name, nil, "characters", body.arg[1] end
end)

---------------------------------------------------------------------------
-- A guild: where it stands, its bosses and its logs
---------------------------------------------------------------------------
local function standing(t, e) -- a rank in the color the site gives it
	local p = QUALITY[e and e[2]] or 0
	parse(t, p, e and e[1] and L.Num(e[1]) or "-")
end
local function guild(name, mine)
	screen(name, "", function(body, s)
		body.name = s:Add(UI.Text(s.body, "", { size = 20, weight = "bold", width = W }), 2, X + 4)
		body.sub = s:Add(UI.Text(s.body, "", { size = 12, color = "sub", width = W }), 5, X + 4)
		body.show, body.metric = "ranks", "dps"
		local z = {}
		for i, e in ipairs(L.zones) do z[i] = { e.id, e.name } end
		body.zone = L.zones[2] and L.zones[2].id or L.zones[1] and L.zones[1].id
		if #z > 1 then body.zones = s:Add(UI.Segment(s.body, { options = z, width = W, get = function() return body.zone end, set = function(v) body.zone, body.boss = v, nil body.Zone() end }), 10, X) end
		body.ranks = head(s, { { 10, 110, "LEFT", "" }, { 126, 64, "RIGHT", "World" }, { 194, 64, "RIGHT", "Region" }, { 262, 68, "RIGHT", "Server" } })
		body.rank = list(s, function(p) return line(p, 34, { { 10, 120, "LEFT", 14, nil, "medium" }, { 126, 64, "RIGHT", 14, nil, "bold" }, { 194, 64, "RIGHT", 14, nil, "bold" }, { 262, 68, "RIGHT", 14, nil, "bold" } }) end, function(r, e)
			r[1]:SetText(e[1])
			for i = 1, 3 do standing(r[i + 1], e[2] and e[2][i]) end
		end)
		body.seg = s:Add(UI.Segment(s.body, { options = { { "ranks", "Rankings" }, { "bosses", "Bosses" }, { "logs", "Logs" }, { "people", "Members" } }, width = W, get = function() return body.show end, set = function(v) body.show = v body.Part() end }), 14, X)
		-- the best parses of its members: on one boss, or on average over the raid
		body.pick, body.pickname = chooser(s, 10, function() for _, e in ipairs(L.zones) do if e.id == body.zone then app:Open("bosses", { name = e.name, bosses = e.bosses, of = name }) end end end)
		body.heal = s:Add(UI.Segment(s.body, { options = { { "dps", "Damage" }, { "hps", "Healing" } }, width = W, get = function() return body.metric end, set = function(v) body.metric = v body.Part() end }), 10, X)
		body.rcols = head(s, { { 2, 28, "RIGHT", "#" }, { 64, 130, "LEFT", "Name" }, { 200, 50, "RIGHT", "" }, { 256, 74, "RIGHT", "" } })
		body.best = list(s, function(p)
			local r = line(p, 38, { { 2, 28, "RIGHT", 13, "sub" }, { 64, 146, "LEFT", 14, nil, "medium" }, { 210, 40, "RIGHT", 16, nil, "bold" }, { 256, 74, "RIGHT", 13, "sub" } })
			r.icon:SetSize(24, 24)
			r.icon:SetPoint("LEFT", r, "LEFT", 39, 0)
			return r
		end, function(r, e, i)
			r[1]:SetText(i)
			class(r[2], e[2], e[1])
			specIcon(r.icon, e[2], e[3])
			parse(r[3], e[4], e.n and ("%.1f"):format(e[4]) or nil)
			r[4]:SetText(e.n and ("%d of %d"):format(e.n, e.of) or (e[5] or 0) > 0 and L.Num(e[5]) or "")
			local g = body.g
			local key, who, b = L.Key(e[1], g.server, g.region), { name = e[1], class = e[2], spec = e[3], server = g.server, region = g.region, g = g.name }, app.db.gboss
			r.go = e.n and function() app:Open("char", { key, who }) end
				or (e[6] or "") == "" and function() app:Open("parses", { key, b, who }) end -- their best was in a raid that isn't in the guild's logs
				or function() openFight(e[6], e[7], body.pickname:GetText(), e[1]) end
		end)
		body.norank = s:Add(UI.Text(s.body, "", { size = 13, color = "sub", width = W - 20, lines = 3 }), 14, X + 10)
		body.cols = head(s, { { 10, 170, "LEFT", "" }, { 186, 60, "RIGHT", "" }, { 250, 80, "RIGHT", "" } })
		body.list = list(s, function(p)
			local r = line(p, 44, { { 10, 200, "LEFT", 14, nil, "medium", 8 }, { 10, 200, "LEFT", 11, "sub", nil, -9 }, { 186, 60, "RIGHT", 13 }, { 250, 80, "RIGHT", 13, "sub" } })
			return r
		end, function(r, e)
			UI.Paint(r[1], "SetTextColor", "text")
			if body.show == "bosses" then
				r[1]:SetText(e.name)
				UI.Paint(r[1], "SetTextColor", e.kills > 0 and "text" or "faint")
				r[2]:SetText(e.kills > 0 and ("%d %s, last %s"):format(e.kills, e.kills == 1 and "kill" or "kills", L.Day(e.last)) or "No kill yet")
				r[3]:SetText(e.fast and L.Clock(e.fast) or "") r[4]:SetText(e.wipes > 0 and e.wipes .. (e.wipes == 1 and " wipe" or " wipes") or "")
				if e.kills + e.wipes > 0 then r.go = function() app:Open("guildboss", { body.gid, e.id }) end end
			elseif body.show == "logs" then
				L.Say(r[1], e.r.title)
				r[2]:SetText(L.Day(e.r.t) .. ", " .. (e.r.zname or "") .. (e.r.owner and ", by " .. e.r.owner or ""))
				r[3]:SetText("") r[4]:SetText(("%d %s"):format(e.kills, e.kills == 1 and "kill" or "kills"))
				r.go = function() app:Open("report", { e.code }) end
			else
				class(r[1], e[2], e[1])
				r[2]:SetText(e[2] or "") r[3]:SetText("") r[4]:SetText("")
				r.go = function() local g = body.g app:Open("char", { L.Key(e[1], g.server, g.region), { name = e[1], class = e[2], server = g.server, region = g.region, g = g.name } }) end
			end
		end)
		body.miss = missing(s)
		function body.Zone()
			local ranks, r = {}, body.g and body.g.ranks and body.g.ranks[body.zone]
			if r then for _, e in ipairs({ { "Progress", r.progress }, { "Kill speed", r.speed }, { "Full clear", r.raid } }) do if e[2] then ranks[#ranks + 1] = e end end end
			for _, z in ipairs(L.zones) do if z.id == body.zone then body.ranks.t[1]:SetText(z.name) end end
			if body.zones then body.zones:SetShown(body.g ~= nil) body.zones:Refresh() end
			body.ranks:SetShown(#ranks > 0)
			body.rank:Set(ranks)
			body.Part()
		end
		function body.Part()
			local g = body.g
			body.seg:Refresh()
			local rows = {}
			if g and body.show == "bosses" then
				for _, z in ipairs(L.zones) do
					for _, b in ipairs(z.id == body.zone and z.bosses or {}) do
						local e = { id = b[1], name = b[2], kills = 0, wipes = 0 }
						for _, k in ipairs(L.GuildKills(g, b[1])) do
							if k.fight.kill then e.kills, e.last, e.fast = e.kills + 1, e.last or k.fight.t, math.min(e.fast or k.fight.s, k.fight.s) else e.wipes = e.wipes + 1 end
						end
						rows[#rows + 1] = e
					end
				end
			elseif g and body.show == "logs" then
				for _, code in ipairs(g.reports) do
					local r = L.D.reports[code]
					if r then local n = 0 for _, f in ipairs(r.fights) do if f.kill then n = n + 1 end end rows[#rows + 1] = { code = code, r = r, kills = n } end
				end
			elseif g and body.show == "people" then rows = g.members or {} end
			local best, on = {}, g and body.show == "ranks" or false
			if on then
				local boss = app.db.gboss
				boss = boss and L.bosses[boss] and L.bosses[boss].zone.id == body.zone and L.bosses[boss] or nil
				best = L.GuildBest(g, body.zone, boss and boss.id, body.metric)
				body.pickname:SetText(boss and boss.name or "All bosses")
				body.rcols.t[3]:SetText(boss and "Parse" or "Average")
				body.rcols.t[4]:SetText(boss and (body.metric == "dps" and "DPS" or "HPS") or "Bosses")
				body.norank:SetText(g.rankings and next(g.rankings) and "No kill in this guild's newest logs." or "The Charging Dock reads these from the guild's logs. They come with your next /reload.")
				body.heal:Refresh()
			end
			body.pick:SetShown(on) body.heal:SetShown(on) body.rcols:SetShown(#best > 0) body.norank:SetShown(on and #best == 0)
			body.best:Set(best)
			body.cols:SetShown(g and body.show == "bosses" or false)
			body.cols.t[1]:SetText("Boss") body.cols.t[2]:SetText("Fastest")
			body.list:Set(rows)
		end
	end, function(body, arg)
		local gid = arg and arg[1]
		local named
		if mine then gid, named = L.MyGuild() end
		local g = gid and L.D.guilds[gid]
		body.g, body.gid = g, gid
		local who = g or arg and arg[2] or named and { g = named }
		body:SetTitle(mine and "Your guild" or "Guild")
		L.Say(body.name, who and (g and g.name or who.g) or "Your guild")
		body.sub:SetText(who and L.Where(who) .. (g and g.faction and ", " .. g.faction or "") .. (g and g.size and (", %d members"):format(g.size) or "") or "The Charging Dock will know your guild.")
		body.Zone()
		body.seg:SetShown(g ~= nil)
		body.miss:Hide()
		if not g and (gid or named) then body.miss:Set("guild", gid or named:lower(), who and (who.g or who.name) or "This guild") end
	end, function(body) if body.g then return "guild", tostring(body.gid), body.g.name, nil, "guilds", tostring(body.gid) end end)
end
guild("guild")
guild("mine", true)

-- every pull of one boss by a guild
local function pulls(name, title, columns, make)
	screen(name, "", function(body, s)
		body.top = s:Add(UI.Text(s.body, "", { size = 18, weight = "bold", width = W }), 4, X + 4)
		body.low = s:Add(UI.Text(s.body, "", { size = 12, color = "sub", width = W }), 5, X + 4)
		body.cols = head(s, columns)
		body.list = list(s, function(p) return line(p, 42, { { 10, 190, "LEFT", 14, nil, "medium" }, { 196, 60, "RIGHT", 13 }, { 258, 72, "RIGHT", 13, nil, "medium" } }) end, function(r, e)
			r[1]:SetText(e.label)
			r[2]:SetText(L.Clock(e.f.s))
			r[3]:SetText(e.f.kill and "Kill" or e.f.left and ("%d%% left"):format(math.ceil(e.f.left)) or "Wipe")
			UI.Paint(r[3], "SetTextColor", e.f.kill and "up" or "down")
			r.go = function() openFight(e.code, e.f.id, e.f.name) end
		end)
		body.miss = missing(s)
	end, make)
end
pulls("guildboss", "", { { 10, 150, "LEFT", "Date" }, { 196, 60, "RIGHT", "Time" }, { 258, 72, "RIGHT", "" } }, function(body, arg)
	if not arg then return end
	local g, b = L.D.guilds[arg[1]], L.bosses[arg[2]]
	body.miss:Hide()
	body:SetTitle(b and b.name or "")
	body.top:SetText(g and g.name or "")
	local rows, n = {}, 0
	for _, k in ipairs(g and L.GuildKills(g, arg[2]) or {}) do rows[#rows + 1] = { label = L.Day(k.fight.t), f = k.fight, code = k.code } if k.fight.kill then n = n + 1 end end
	body.low:SetText(("%d %s, %d %s"):format(n, n == 1 and "kill" or "kills", #rows - n, #rows - n == 1 and "wipe" or "wipes"))
	body.list:Set(rows)
end)
pulls("report", "", { { 10, 150, "LEFT", "Boss" }, { 196, 60, "RIGHT", "Time" }, { 258, 72, "RIGHT", "" } }, function(body, arg)
	if not arg then return end
	local r = L.D.reports[arg[1]]
	body.miss:Hide()
	body:SetTitle("Log")
	body.top:SetText(r and r.title or "") body.low:SetText(r and L.Day(r.t) .. (r.g and ", " .. r.g or "") or "")
	local rows = {}
	for _, f in ipairs(r and r.fights or {}) do rows[#rows + 1] = { label = f.name, f = f, code = arg[1] } end
	body.cols:SetShown(#rows > 0)
	body.list:Set(rows)
	if not r then body.miss:Set("report", arg[1], "This log") end
end)

---------------------------------------------------------------------------
-- One fight: everybody who was there
---------------------------------------------------------------------------
screen("fight", "", function(body, s)
	body.low = s:Add(UI.Text(s.body, "", { size = 13, color = "sub", width = W }), 2, X + 4)
	body.what = "dmg"
	body.seg = s:Add(UI.Segment(s.body, { options = { { "dmg", "Damage" }, { "heal", "Healing" }, { "taken", "Taken" } }, width = W, get = function() return body.what end, set = function(v) body.what = v body.Rows() end }), 10, X)
	body.cols = head(s, { { 10, 44, "LEFT", "Parse" }, { 74, 134, "LEFT", "Name" }, { 204, 62, "RIGHT", "Amount" }, { 270, 60, "RIGHT", "DPS" } })
	body.list = list(s, function(p)
		local r = line(p, 38, { { 2, 30, "RIGHT", 15, nil, "bold" }, { 74, 134, "LEFT", 14, nil, "medium" }, { 204, 62, "RIGHT", 13, "sub" }, { 270, 60, "RIGHT", 14, nil, "medium" } })
		r.icon:SetSize(24, 24)
		r.icon:SetPoint("LEFT", r, "LEFT", 42, 0)
		r.bar = CreateFrame("Frame", nil, r) -- under the words
		r.bar:SetFrameLevel(r:GetFrameLevel())
		r.bar:SetPoint("LEFT", r, "LEFT", 70, 0)
		r.bar:SetHeight(30)
		r.bar.box = UI.Box(r.bar, 8, "accent", .3)
		return r
	end, function(r, e)
		local v = e[body.what] or 0
		parse(r[1], body.what == "dmg" and e.p or nil, not (body.what == "dmg" and e.p) and "" or nil)
		class(r[2], e.class, e.name)
		r[3]:SetText(L.Short(v)) r[4]:SetText(L.Num(v / body.f.s))
		specIcon(r.icon, e.class, e.spec)
		r.bar:SetWidth(math.max(17, (W - 78) * v / math.max(1, body.most)))
		r.bar.box:SetColor(CLASS[e.class] or "accent", .26)
		r.go = function() app:Open("player", { body.key, e.id }) end
	end)
	body.miss = missing(s)
	function body.Rows()
		local rows = {}
		body.seg:Refresh()
		body.most = 0
		for _, p in ipairs(body.f and body.f.players or {}) do local v = p[body.what] or 0 if v > 0 then rows[#rows + 1] = p body.most = math.max(body.most, v) end end
		table.sort(rows, function(a, b) return a[body.what] > b[body.what] end)
		body.cols.t[1]:SetText(body.what == "dmg" and "Parse" or "")
		body.cols.t[4]:SetText(body.what == "dmg" and "DPS" or body.what == "heal" and "HPS" or "A second")
		body.list:Set(rows)
	end
end, function(body, arg)
	if not arg then return end
	local key = ("%s:%s"):format(arg.code or "?", arg.f or "?")
	local f = L.D.fights[key]
	body.key, body.f = key, f
	body:SetTitle(f and f.name or arg.name or "Fight")
	body.low:SetShown(f ~= nil) body.seg:SetShown(f ~= nil) body.cols:SetShown(f ~= nil)
	if f then body.low:SetText(("%s in %s, %s%s, %s"):format(f.kill and "Kill" or "Wipe", L.Clock(f.s), L.Day(f.t), f.g and ", " .. f.g or "", (f.deaths or 0) == 0 and "no deaths" or f.deaths .. (f.deaths == 1 and " death" or " deaths"))) end
	body.Rows()
	body.miss:Hide()
	if not f then body.miss:Set("fight", key, arg.name or "This fight", arg.who) end
end)

---------------------------------------------------------------------------
-- One player in it: what the damage was, and the buffs. The timeline is one click away.
---------------------------------------------------------------------------
local function about(body, f, p) -- who, on top of the page
	class(body.name, p.class, p.name)
	specIcon(body.icon, p.class, p.spec)
	parse(body.p, p.p)
	body.sub:SetText(("%s DPS, item level %s"):format(L.Num((p.dmg or 0) / f.s), p.ilvl and ("%d"):format(p.ilvl) or "?"))
end
local function whoTop(body, s)
	local top = CreateFrame("Frame", nil, s.body or s)
	top:SetSize(W, 46)
	body.icon = L.Pic(top, 38)
	body.icon:SetPoint("LEFT", top, "LEFT", 0, 0)
	body.name = UI.Text(top, "", { size = 17, weight = "bold", width = W - 110 })
	body.name:SetPoint("TOPLEFT", top, "TOPLEFT", 50, -4)
	body.sub = UI.Text(top, "", { size = 12, color = "sub", width = W - 100 })
	body.sub:SetPoint("TOPLEFT", top, "TOPLEFT", 50, -27)
	body.p = UI.Text(top, "", { size = 26, weight = "bold", justify = "RIGHT", width = 56 })
	body.p:SetPoint("RIGHT", top, "RIGHT", -4, 0)
	return top
end
screen("player", "", function(body, s)
	s:Add(whoTop(body, s), 2, X)
	body.line = s:Add(UI.Button(s.body, { text = "Timeline", width = W, onClick = function() app:Open("timeline", { body.key, body.pid }) end }), 12, X)
	body.what = "damage"
	body.seg = s:Add(UI.Segment(s.body, { options = { { "damage", "Damage" }, { "buffs", "Buffs" }, { "casts", "Casts" } }, width = W, get = function() return body.what end, set = function(v) body.what = v body.Rows() end }), 10, X)
	body.cols = head(s, { { 44, 150, "LEFT", "Ability" }, { 196, 70, "RIGHT", "" }, { 270, 60, "RIGHT", "" } })
	body.list = list(s, function(p)
		local r = line(p, 50, { { 44, 170, "LEFT", 14, nil, "medium", 12 }, { 44, 288, "LEFT", 11, "sub", nil, -4 }, { 196, 70, "RIGHT", 13, "sub", nil, 12 }, { 270, 60, "RIGHT", 14, nil, "medium", 12 } })
		r.icon:SetSize(28, 28)
		r.icon:SetPoint("LEFT", r, "LEFT", 13, 0)
		r.icon:Show()
		r.bar = CreateFrame("Frame", nil, r)
		r.bar:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 48, 6)
		r.bar:SetHeight(3)
		UI.Box(r.bar, 1.5, UI.IsGlass() and "print" or "accent")
		r.bits = {}
		L.Tip(r, function(self) return self.a end)
		return r
	end, function(r, e)
		r.a = e.a
		L.Icon(r.icon, e.a)
		r[1]:SetText((L.Ability(e.a)))
		r[2]:SetText(e.sub) r[3]:SetText(e.mid) r[4]:SetText(e.right)
		r.bar:SetShown((e.part or 0) > .005)
		if e.part then r.bar:SetWidth(math.max(3, (W - 64) * e.part)) end
		local n = e.on and #e.on or 0 -- a buff: when it was up, across the row
		for i = 1, math.max(n, #r.bits) do
			local b = r.bits[i]
			if i <= n and not b then b = CreateFrame("Frame", nil, r) UI.Box(b, 1.5, "good", .85) b:SetHeight(3) r.bits[i] = b end
			b:SetShown(i <= n)
			if i <= n then
				b:SetPoint("BOTTOMLEFT", r, "BOTTOMLEFT", 48 + (W - 64) * e.on[i][1] / body.f.s, 6)
				b:SetWidth(math.max(3, (W - 64) * (e.on[i][2] - e.on[i][1]) / body.f.s))
			end
		end
	end)
	body.miss = missing(s)
	function body.Rows()
		body.seg:Refresh()
		local rows, log, p = {}, body.log, body.who
		local c = body.cols.t
		if body.what == "damage" and p then
			c[2]:SetText("Amount") c[3]:SetText("Share")
			local l = log and log.damage
			if not l then l = {} for i, a in ipairs(p.ab or {}) do l[i] = { a = a[1], v = a[2] } end end -- the biggest are known for everybody
			local all, most = math.max(1, p.dmg or 1), 1
			for _, e in ipairs(l) do most = math.max(most, e.v) end
			for i, e in ipairs(l) do
				local bits = {}
				if e.uses then bits[#bits + 1] = e.uses .. (e.uses == 1 and " use" or " uses") end
				if e.n and e.n > 0 then bits[#bits + 1] = L.Num(e.v / e.n) .. " avg." end
				if (e.crit or 0) > 0 and (e.n or 0) > 0 then bits[#bits + 1] = ("%d%% crit"):format(100 * e.crit / e.n + .5) end
				if e.up then bits[#bits + 1] = e.up .. "% up" end
				rows[i] = { a = e.a, sub = table.concat(bits, ", "), mid = L.Short(e.v), right = ("%.1f%%"):format(100 * e.v / all), part = e.v / most }
			end
		elseif body.what == "buffs" and log then
			c[2]:SetText("") c[3]:SetText("Uptime")
			for _, e in ipairs(log.auras) do if e.kind == "buff" then rows[#rows + 1] = { a = e.a, sub = "", mid = e.n > 1 and e.n .. "x" or "", right = e.up .. "%", on = e.on } end end
		elseif log then
			c[2]:SetText("Casts") c[3]:SetText("A minute")
			local n, most = {}, 1
			for _, e in ipairs(log.casts) do n[e[2]] = (n[e[2]] or 0) + 1 most = math.max(most, n[e[2]]) end
			for a, k in pairs(n) do rows[#rows + 1] = { a = a, k = k, sub = "", mid = tostring(k), right = ("%.1f"):format(k / body.f.s * 60), part = k / most } end
			table.sort(rows, function(x, y) if x.k ~= y.k then return x.k > y.k end return x.a < y.a end)
		end
		body.cols:SetShown(#rows > 0)
		body.list:Set(rows)
		body.miss:Hide()
		if not log and body.what ~= "damage" and p then body.miss:Set("log", body.key .. ":" .. body.pid, p.name .. " in this fight") end
	end
end, function(body, arg)
	if not arg then return end
	local f = L.D.fights[arg[1]]
	body.key, body.pid, body.f, body.who = arg[1], arg[2], f, nil
	for _, p in ipairs(f and f.players or {}) do if p.id == arg[2] then body.who = p end end
	body.log = L.D.logs[arg[1] .. ":" .. tostring(arg[2])]
	body:SetTitle(f and f.name or "")
	if body.who then about(body, f, body.who) end
	body.Rows()
end)

---------------------------------------------------------------------------
-- The timeline, upright on the phone or lying down with much more room
---------------------------------------------------------------------------
local wide
local function lay(f, log, title, back) -- the phone on its side
	if wide and wide.glass ~= UI.IsGlass() then wide:Hide() wide = nil end -- made anew in the other style
	if not wide then
		wide = UI.Window("WoWMobileLogsWide", 864, 524) -- Escape closes it
		wide.glass = UI.IsGlass()
		local glass = wide.screen
		wide.title = UI.Text(glass, "", { size = 15, weight = "bold", width = 480 })
		wide.title:SetPoint("LEFT", glass, "TOPLEFT", 26, -31)
		local card = CreateFrame("Frame", nil, glass)
		card:SetPoint("TOPLEFT", glass, "TOPLEFT", 16, -56)
		card:SetSize(wide.wide - 32, wide.high - 72)
		UI.Box(card, 20, "surface")
		wide.t = L.Timeline(card, wide.wide - 52, wide.high - 84, true)
		wide.t:SetPoint("TOPLEFT", card, "TOPLEFT", 10, -4)
		wide.t.hint = "Drag to move. Wheel: along the fight, with Shift up and down, with Ctrl closer."
		for i, b in ipairs({ { "close", function() wide:Hide() if wide.back then wide.back() end end }, { "plus", function() wide.t:Zoom(1) end }, { "minus", function() wide.t:Zoom(-1) end } }) do
			local k = UI.IconButton(glass, { glyph = b[1], size = 34, color = "text", background = "raised", onClick = b[2] })
			k:SetPoint("TOPRIGHT", glass, "TOPRIGHT", -20 - (i - 1) * 42, -13)
			wide[b[1]] = k
		end
	end
	wide.back = back
	wide.title:SetText(title)
	wide:Show()
	wide.t:Set(log, f.s)
end
app.Wide = function() return wide end

app:AddScreen("timeline", { title = "Timeline", keep = function(arg) return arg end, restore = function(arg) return arg end, build = function(body)
	L.Load()
	room(body)
	local top = whoTop(body, body)
	top:SetPoint("TOPLEFT", body, "TOPLEFT", X, 0)
	local bar = CreateFrame("Frame", nil, body)
	bar:SetSize(W, 38)
	bar:SetPoint("TOPLEFT", body, "TOPLEFT", X, -56)
	body.seg = UI.Segment(bar, { options = { { false, "Casts" }, { "buffs", "Buffs" } }, width = 150, get = function() return body.what or false end, set = function(v) body.what = v body.t.keep = true body.t:Set(body.log, body.f.s, v or nil) body.t.keep = nil end })
	body.seg:SetPoint("LEFT", bar, "LEFT", 0, 0)
	local turn = UI.Button(bar, { text = "Wide", style = "soft", width = 84, height = 34, onClick = function()
		if WoWMobile.Hide then WoWMobile:Hide() end
		lay(body.f, body.log, body.who.name .. ", " .. body.f.name, function() if WoWMobile.Show then C_Timer.After(.05, function() WoWMobile:Show() end) end end)
	end })
	turn:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
	local plus = UI.IconButton(bar, { glyph = "plus", size = 34, color = "text", background = "raised", onClick = function() body.t:Zoom(1) end })
	plus:SetPoint("RIGHT", turn, "LEFT", -8, 0)
	local minus = UI.IconButton(bar, { glyph = "minus", size = 34, color = "text", background = "raised", onClick = function() body.t:Zoom(-1) end })
	minus:SetPoint("RIGHT", plus, "LEFT", -6, 0)
	body.card = CreateFrame("Frame", nil, body)
	body.card:SetPoint("TOPLEFT", body, "TOPLEFT", X, -106)
	UI.Box(body.card, 20, "surface")
	body.t = L.Timeline(body.card, W - 16, body:GetHeight() - 122)
	body.t:SetPoint("TOPLEFT", body.card, "TOPLEFT", 8, -4)
	local function high(waits) -- the notice at the bottom doesn't lie over it
		local h = body:GetHeight() - 114 - (waits and 58 or 0)
		body.card:SetSize(W, h)
		body.t:High(h - 8)
	end
	high(false)
	body.t.hint = "Drag to move, point at a cast to read it."
	body.bar = bar
	local area = CreateFrame("Frame", nil, body)
	area:SetPoint("TOPLEFT", body, "TOPLEFT", 0, -60)
	area:SetSize(body:GetWidth(), 200)
	local s = UI.Scroll(area)
	s.bar = waitbar(s, body)
	s.bar.onRoom = high
	body.area, body.bar2, body.miss = area, s.bar, missing(s)
end, onShow = function(body, arg)
	arg = arg or body.arg
	if not arg then return end
	body.arg = arg
	local f = L.D.fights[arg[1]]
	body.key, body.pid, body.f, body.who = arg[1], arg[2], f, nil
	for _, p in ipairs(f and f.players or {}) do if p.id == arg[2] then body.who = p end end
	body.log = L.D.logs[arg[1] .. ":" .. tostring(arg[2])]
	if body.who then about(body, f, body.who) end
	local on = body.log ~= nil
	body.bar:SetShown(on) body.card:SetShown(on) body.area:SetShown(not on)
	body.bar2:Refresh()
	if on then body.t:Set(body.log, f.s, body.what or nil) else body.miss:Set("log", arg[1] .. ":" .. tostring(arg[2]), "The timeline of " .. (body.who and body.who.name or "this player")) end
end })
