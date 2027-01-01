-- Copyright (C) 2026 boyaloxer
-- SPDX-License-Identifier: GPL-2.0-only
-- Data: what Warcraft Logs says, from the file the Charging Dock writes (the addon WoWMobile_LogsData).
-- WoWMobile_LogsData = { v = 3, at = time, me = character key, done = { ["kind:key"] = { time, why there is nothing or false } },
--   abilities = { [spell id] = { name, icon } }, zones = { { id, name, bosses = { { id, name }, ... } }, ... },
--   rankings = { ["boss id:dps"|"hps"|"speed"] = { { name, class, spec, v, s = seconds, t, ilvl, g, gid, server, region, code, f, deaths }, ... } },
--   characters = { ["name@server-region"] = { name, class, spec, server, region, g, gid,
--     zones = { [zone id] = { best, med, points, most, rank, regionrank, serverrank, bosses = { [boss id] = { best, med, kills, v, fast, points, rank } } } },
--     bosses = { [boss id] = { { p, t, v, s, ilvl, spec, code, f, g }, ... } } } },
--   guilds = { [id] = { name, server, region, faction, size, ranks = { [zone id] = { progress, speed, raid = { world, region, server = { number, color } } } },
--     rankings = { [boss id] = { dps = { { name, class, spec, parse, amount, code, fight }, ... }, hps = the same } }, -- the best of each member
--     members = { { name, class, rank }, ... }, reports = { code, ... } } },
--   reports = { [code] = { title, t, zone, zname, owner, g, gid, fights = { { id, b, name, kill, t, s, left, size }, ... } } },
--   fights = { ["code:fight"] = { b, name, code, f, kill, t, s, size, g, gid, deaths, players = { { id, name, class, spec, ilvl, p, dmg, heal, taken,
--     active = { dmg, heal, taken }, ab = { { spell, total }, ... } }, ... } } },
--   times = { ["shelf:key"] = when it was read, for rankings, characters, guilds and reports },
--   logs = { ["code:fight:player"] = { casts = { { second, spell, target }, ... }, boss = { the same }, damage = { { a, v, uses, n, crit, miss, ticks, up }, ... },
--     auras = { { a, kind = "buff"|"debuff", own, up, n, on = { { from, to }, ... } }, ... }, dots = { [spell] = { { from, to }, ... } } } } }
local _, L = ...

function L.Load()
	if L.D then return L.D end
	local load = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
	if load then pcall(load, "WoWMobile_LogsData") end
	local D = rawget(_G, "WoWMobile_LogsData")
	L.real = type(D) == "table" and D.v == 3
	D = L.real and D or { zones = {} }
	for _, k in ipairs({ "abilities", "zones", "rankings", "characters", "guilds", "reports", "fights", "logs", "done", "times" }) do if type(D[k]) ~= "table" then D[k] = {} end end
	L.D, L.at = D, tonumber(D.at) or 0
	L.Index()
	return D
end
function L.Index()
	local D = L.D
	L.zones, L.bosses, L.names = D.zones, {}, {}
	for _, z in ipairs(D.zones) do for i, b in ipairs(z.bosses or {}) do L.bosses[b[1]] = { id = b[1], name = b[2], zone = z, at = i } end end
	-- everybody whose name is known, for the search
	local seen = {}
	local function add(kind, key, name, class, sub, go)
		if not name or not key or seen[kind .. key] then return end
		seen[kind .. key] = true
		L.names[#L.names + 1] = { kind = kind, name = name, low = name:lower(), class = class, sub = sub, go = go }
	end
	for id, g in pairs(D.guilds) do add("guild", tostring(id), g.name, nil, L.Where(g), { "guild", id }) end
	for k, c in pairs(D.characters) do add("player", k, c.name, c.class, c.g, { "char", k }) end
	for _, g in pairs(D.guilds) do for _, m in ipairs(g.members or {}) do add("player", L.Key(m[1], g.server, g.region), m[1], m[2], g.name, { "char", L.Key(m[1], g.server, g.region), { name = m[1], class = m[2], server = g.server, region = g.region, g = g.name } }) end end
	for _, f in pairs(D.fights) do for _, p in ipairs(f.players or {}) do local s, r = L.Home(f) add("player", L.Key(p.name, s, r), p.name, p.class, f.g, { "char", L.Key(p.name, s, r), { name = p.name, class = p.class, spec = p.spec, server = s, region = r, g = f.g } }) end end
	for key, rows in pairs(D.rankings) do
		for _, r in ipairs(rows) do
			if r.name then add("player", L.Key(r.name, r.server, r.region), r.name, r.class, r.g, { "char", L.Key(r.name, r.server, r.region), r }) end
			if r.gid then add("guild", tostring(r.gid), r.g, nil, L.Where(r), { "guild", r.gid, r }) end
		end
	end
	table.sort(L.names, function(a, b) return a.low < b.low end)
end
function L.Key(name, server, region) return ("%s@%s-%s"):format(name or "?", server or "?", region or "?"):lower() end
-- Who is playing: the game knows. (What the dock wrote down as "me" is who played when it last looked, and that may be another character.)
-- -> the key, and what is known of them without Warcraft Logs
local RULES = { pvp = "PvP", normal = "Normal", rp = "Roleplay", rppvp = "Roleplay PvP" }
function L.Me()
	local name = WoWMobile.GetPlayer and WoWMobile:GetPlayer()
	local s = WoWMobile.GetServer and WoWMobile:GetServer() or {}
	local old = L.D.me and L.D.characters[L.D.me]
	if not name then return L.D.me end
	local region, server = s.region or old and old.region, RULES[s.ruleset] or old and old.server
	if not region or not server then return L.D.me end
	local class = select(2, UnitClass("player"))
	class = type(class) == "string" and class:sub(1, 1):upper() .. class:sub(2):lower() or nil
	local key = L.Key(name, server, region)
	if not L.D.characters[key] then -- the same one, if Warcraft Logs calls the server something else
		for k, c in pairs(L.D.characters) do if (c.name or ""):lower() == name:lower() and (c.region or ""):lower() == region:lower() then key = k end end
	end
	return key, { name = name, class = class, server = server, region = region }
end
-- The player's guild -> its id, or only its name if the dock doesn't have it. The game knows it; else it's the one Warcraft Logs has the player in
function L.MyGuild()
	local me, self = L.Me()
	local c = me and L.D.characters[me]
	local name = GetGuildInfo and GetGuildInfo("player")
	local hidden = rawget(_G, "issecretvalue")
	if hidden and hidden(name) or type(name) ~= "string" or name == "" then name = nil end
	local region = (self and self.region or c and c.region or ""):lower()
	for id, g in pairs(name and L.D.guilds or {}) do
		if type(g.name) == "string" and g.name:lower() == name:lower() and (region == "" or (g.region or ""):lower() == region) then return id, name end
	end
	if c and c.gid and (not name or (c.g or ""):lower() == name:lower()) then return c.gid, c.g end
	return nil, name
end
function L.Where(x) return x.server and ("%s %s"):format((x.region or ""):upper(), x.server) or "" end
function L.Home(f) local g = f.gid and L.D.guilds[f.gid] return g and g.server, g and g.region end

function L.Find(text)
	local want, first, rest = strtrim(text):lower(), {}, {}
	if want == "" then return first end
	for _, n in ipairs(L.names) do
		local at = n.low:find(want, 1, true)
		if at then table.insert(at == 1 and first or rest, n) end
	end
	for _, n in ipairs(rest) do first[#first + 1] = n end
	return first
end

-- What the phone would like to have. It goes to the dock with the saved settings, so with a /reload. The dock writes the answers
-- into WoWMobile_LogsData, and what is new also into WoWMobile_LogsNew: that one isn't loaded yet, so it can be without another /reload.
L.start, L.unsent = GetTime(), {} -- (what was asked since the last /reload)
local function open(e) local d = L.D and L.D.done[e.kind .. ":" .. e.key] return not d or (tonumber(d[1]) or 0) < e.at end
function L.Waiting(app)
	local l = {}
	for _, e in ipairs(app.db.ask or {}) do if type(e) == "table" and e.kind and e.key and e.at and open(e) then l[#l + 1] = e end end
	return l
end
function L.Ask(app, kind, key, label, who)
	local q = L.Waiting(app)
	app.db.ask = q
	for _, e in ipairs(q) do if e.kind == kind and e.key == key then return end end
	local e = { kind = kind, key = key, label = label, who = who, at = time() }
	q[#q + 1], L.unsent[e] = e, true
	while #q > 30 do table.remove(q, 1) end
end
function L.Asked(app, kind, key) for _, e in ipairs(L.Waiting(app)) do if e.kind == kind and e.key == key then return e end end end
-- Warcraft Logs gives each key only so many scores an hour. Until when there are none, if something on the list waits for that
local COSTLY = { character = true, parses = true, player = true, guild = true, rankings = true }
function L.Dry(kind) local t = COSTLY[kind] and L.D and tonumber(L.D.dry) return t and t > time() and date("%H:%M", t) or nil end
function L.None(kind, key) local d = L.D.done[kind .. ":" .. key] return d and d[2] or nil end -- why there is nothing
function L.New(app) -- loads what came in since. True when it was something.
	L.tried = true
	local load = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
	if load then pcall(load, "WoWMobile_LogsNew") end
	local N = rawget(_G, "WoWMobile_LogsNew")
	app.db.tried = time()
	if type(N) ~= "table" or N.v ~= 3 or (tonumber(N.at) or 0) <= L.at then return false end
	for _, k in ipairs({ "abilities", "rankings", "characters", "guilds", "reports", "fights", "logs", "done", "times" }) do for id, v in pairs(type(N[k]) == "table" and N[k] or {}) do L.D[k][id] = v end end
	if type(N.zones) == "table" and #N.zones > 0 then L.D.zones = N.zones end
	L.D.dry = N.dry
	L.D.me, L.at, L.real = N.me or L.D.me, tonumber(N.at), true
	L.Index()
	return true
end

-- A guild's kills of one boss, the newest first
function L.GuildKills(g, boss)
	local l = {}
	for _, code in ipairs(g.reports or {}) do
		local r = L.D.reports[code]
		for _, f in ipairs(r and r.fights or {}) do if f.b == boss then l[#l + 1] = { r = r, code = code, fight = f } end end
	end
	table.sort(l, function(a, b) return a.fight.t > b.fight.t end)
	return l
end

-- The best parses of a guild's members: on one boss, or their average over a raid. Who was at less than half of its bosses comes after the others.
function L.GuildBest(g, zone, boss, metric)
	local R, out, by, most = g.rankings or {}, {}, {}, 0
	if boss then return R[boss] and R[boss][metric] or out end
	for id, r in pairs(R) do
		if L.bosses[id] and L.bosses[id].zone.id == zone then
			if r[metric] and #r[metric] > 0 then most = most + 1 end
			for _, p in ipairs(r[metric] or {}) do
				local e = by[p[1]]
				if not e then e = { p[1], p[2], p[3], 0, n = 0 } by[p[1]] = e out[#out + 1] = e end
				e[4], e.n = e[4] + p[4], e.n + 1
			end
		end
	end
	for _, e in ipairs(out) do e[4], e.of, e.few = e[4] / e.n, most, e.n * 2 < most end
	table.sort(out, function(a, b) if a.few ~= b.few then return b.few end if a[4] ~= b[4] then return a[4] > b[4] end return a[1] < b[1] end)
	return out
end

-- What a guild's leaderboard knows of somebody: their best on each boss. For who isn't on the phone themselves.
-- -> { [zone] = { best, bosses = { [id] = { best, v, code, f } } } }, the guild
function L.FromGuild(who)
	if not (who and who.name) then return end
	local name = who.name:lower()
	for _, g in pairs(L.D.guilds) do
		if (g.server or ""):lower() == (who.server or ""):lower() and (g.region or ""):lower() == (who.region or ""):lower() then
			local all, any = { dps = {}, hps = {} }, false
			for boss, by in pairs(g.rankings or {}) do
				local b = L.bosses[boss]
				for metric, zones in pairs(all) do
					for _, p in ipairs(b and by[metric] or {}) do
						if p[1]:lower() == name then
							local z = zones[b.zone.id] or { sum = 0, n = 0, bosses = {}, metric = metric }
							zones[b.zone.id], any = z, true
							z.sum, z.n = z.sum + p[4], z.n + 1
							z.bosses[boss] = { best = p[4], v = p[5], code = p[6] ~= "" and p[6] or nil, f = p[7] }
						end
					end
				end
			end
			if any then
				local out = {}
				for _, zones in pairs(all) do for id, z in pairs(zones) do
					z.best = z.sum / z.n
					if not out[id] or z.n > out[id].n or z.n == out[id].n and z.best > out[id].best then out[id] = z end
				end end
				return out, g
			end
		end
	end
end

function L.Clock(s, tenths) if tenths then return ("%d:%04.1f"):format(s / 60, s % 60) end s = math.floor(s + .5) return ("%d:%02d"):format(s / 60, s % 60) end
function L.Num(v) return BreakUpLargeNumbers(math.floor(v + .5)) end
function L.Short(v) if v >= 1e6 then return ("%.2fm"):format(v / 1e6) elseif v >= 1e4 then return ("%.1fk"):format(v / 1e3) end return L.Num(v) end
function L.Day(t) return date("%b ", t) .. tonumber(date("%d", t)) end
function L.Ago(t)
	local h = (time() - t) / 3600
	if h < 1 then local m = math.max(1, math.floor(h * 60)) return m == 1 and "a minute ago" or m .. " minutes ago" elseif h < 2 then return "an hour ago" elseif h < 48 then return ("%d hours ago"):format(h) end
	return ("%d days ago"):format(h / 24)
end
-- how old what a page shows is: rankings, characters, guilds, reports (the Charging Dock 0.21 or newer says it)
function L.Time(shelf, key) return shelf and key and tonumber(L.D.times[shelf .. ":" .. key]) or nil end
function L.Note(shelf, key) return L.real and "Data by Warcraft Logs, " .. L.Ago(L.Time(shelf, key) or L.at) .. "." or "" end
function L.Ability(a) local e = L.D.abilities[a] return e and e[1] or a == "all" and "Boss" or "Spell " .. a, e and e[2] or a == "all" and "INV_Misc_Bone_HumanSkull_01" or nil end
-- Inter, the phone's font, has no Korean or Chinese letters. The game has fonts that do.
function L.Say(t, text)
	text = text or ""
	local far = text:match("[\227-\237]")
	if far or t.near then
		local font, size = t:GetFont()
		t.near = t.near or font
		t:SetFont(not far and t.near or far:byte() >= 234 and "Fonts\\2002.TTF" or "Fonts\\ARKai_T.ttf", size, "")
	end
	t:SetText(text)
end

-- The rows of a timeline: what the boss cast, what the player pressed with what it left running, and the other auras
function L.Rows(log, what)
	local out, by = {}, {}
	local function row(group, a) local k = group .. (L.Ability(a)) if not by[k] then by[k] = { group = group, a = a, casts = {}, on = {} } out[#out + 1] = by[k] end return by[k] end
	if what ~= "buffs" then
		for _, c in ipairs(log.boss or {}) do table.insert(row("boss", "all").casts, c) end
		for _, c in ipairs(log.casts or {}) do table.insert(row("cast", c[2]).casts, c) end
		for a, on in pairs(log.dots or {}) do local r = by["cast" .. (L.Ability(a))] if r then r.on = on end end
	end
	local name = {} -- a cast and the buff of the same name share a row
	for _, r in ipairs(out) do if r.group == "cast" then name[L.Ability(r.a)] = r end end
	for _, u in ipairs(log.auras or {}) do
		local r = u.kind == "buff" and name[L.Ability(u.a)]
		if r and #r.on == 0 then r.on = u.on
		elseif not r and (what == "buffs" or u.up < 97) then local n = row(u.kind == "debuff" and "debuff" or u.own and "own" or "buff", u.a) for _, b in ipairs(u.on) do n.on[#n.on + 1] = b end end
	end
	local order = { boss = 1, cast = 2, own = 3, buff = 4, debuff = 5 }
	for i, r in ipairs(out) do r.i = i end
	table.sort(out, function(x, y)
		if x.group ~= y.group then return order[x.group] < order[y.group] end
		if (x.group == "cast" or x.group == "boss") and #x.casts ~= #y.casts then return #x.casts > #y.casts end
		return x.i < y.i
	end)
	return out
end
