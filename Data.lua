-- Data: raids, players and fights, from the file the Phone Charger writes (the addon WoWMobile_LogsData).
-- WoWMobile_LogsData = { v = 2, at = time, me = player key,
--   raids = { { id, name, bosses = { { id, name }, ... } }, ... },
--   abilities = { [id] = { name, icon, cooldown in seconds or nil }, ... },
--   players = { [key] = { name, class = "ROGUE", spec, best = { [boss id] = { best parse, usual parse, kills } } }, ... },
--   fights = { { id, b = boss id, who = player key, t = time, s = seconds, p = parse, v = damage or healing a second, r = report code,
--     casts = "0.4:1752,1.6:5171,..." (seconds into the fight : ability), up = { [ability id] = percent of the fight }, vs = fight id }, ... } }
local _, L = ...
local DAY = 86400

---------------------------------------------------------------------------
-- Made up, to try the app: a rogue who raids well, one who could do better, and a friend
---------------------------------------------------------------------------
local SS, SND, EVI, SHANK, AR = 1, 2, 3, 4, 5
local function rogue(seed, length, o) -- plays the fight: energy, combo points, and how well someone minds them
	local function rnd() seed = (seed * 16807) % 2147483647 return seed / 2147483647 end
	local casts, energy, points, snd, up, shank, free, rush = {}, 100, 0, 0, 0, 0, .3, -99
	local n = 1
	for i = 0, length * 10 do
		local t = i / 10
		energy = math.min(100, energy + (t - rush < 15 and 2 or 1))
		if t < snd then up = up + .1 end
		local hold = false
		for _, p in ipairs(o.pauses) do if t >= p[1] and t < p[1] + p[2] then hold = true end end
		if t >= free and not hold then
			local use
			if o.rush[n] and t >= o.rush[n] then use, rush, n = AR, t, n + 1
			elseif points >= 2 and t > snd + o.late and energy >= 25 then use, energy, snd, points = SND, energy - 25, t + (6 + 3 * points) * 1.45, 0
			elseif points >= 5 and energy >= 35 then use, energy, points = EVI, energy - 35, 0
			elseif o.shank and t >= shank and energy >= 30 then use, energy, shank, points = SHANK, energy - 30, t + 12, math.min(5, points + 1)
			elseif energy >= 40 then use, energy, points = SS, energy - 40, math.min(5, points + (rnd() < .25 and 2 or 1)) end
			if use then
				casts[#casts + 1] = ("%.1f:%d"):format(t, use)
				free = t + 1 + rnd() * o.slow
			end
		end
	end
	return table.concat(casts, ","), { [SND] = math.floor(100 * up / length + .5) }
end

local function sample()
	local now = time()
	local D = { v = 2, at = now - 1500, me = "you", sample = true, fights = {},
		raids = { { 1, "Barrow Deeps", bosses = { { 11, "Elder Tangleclaw" }, { 12, "Khalith the Dreadspinner" }, { 13, "Amethrax" }, { 14, "Well of Sorrow" } } }, { 2, "Hyjal Summit", bosses = { { 21, "The Wild King" }, { 22, "Time-Lost Battalion" } } }, { 3, "Onyxia", bosses = { { 31, "Onyxia" } } } },
		abilities = { [SS] = { "Sinister Strike", "Spell_Shadow_RitualOfSacrifice" }, [SND] = { "Slice and Dice", "Ability_Rogue_SliceDice" }, [EVI] = { "Eviscerate", "Ability_Rogue_Eviscerate" }, [SHANK] = { "Shank", "INV_Weapon_ShortBlade_05" }, [AR] = { "Adrenaline Rush", "Spell_Shadow_ShadowWordDominate", 180 } },
		players = {
			you = { name = "You", class = "ROGUE", spec = "Combat", best = {} },
			vessa = { name = "Vessa Quickblade", class = "ROGUE", spec = "Combat", best = {} },
			torrin = { name = "Torrin Ashdown", class = "ROGUE", spec = "Combat", best = {} },
			ilyra = { name = "Ilyra Frostmantle", class = "MAGE", spec = "Frost", best = { [11] = { 91, 80, 3 }, [12] = { 88, 71, 3 }, [13] = { 72, 66, 3 } } },
			odrin = { name = "Odrin Lightward", class = "PALADIN", spec = "Holy", best = { [11] = { 64, 52, 3 }, [12] = { 70, 58, 2 }, [21] = { 49, 49, 1 } } } } }
	local GOOD = { late = -3.5, slow = .1, shank = true, pauses = {}, rush = { 2, 183 } }
	local id = 0
	local function fight(who, boss, ago, s, p, v, o, vs)
		id = id + 1
		local f = { id = id, b = boss, who = who, t = now - ago * DAY + boss * 700, s = s, p = p, v = v, r = "sample" .. ago, vs = vs }
		if o then f.casts, f.up = rogue(boss * 31 + id * 7, s, o) end
		D.fights[id] = f
		local b = D.players[who].best
		local e = b[boss] or { 0, p, 0 }
		b[boss] = { math.max(e[1], p), p, e[3] + 1 }
		return id
	end
	for _, k in ipairs({ { 11, 41, 688, 214 }, { 12, 22, 601, 262 }, { 13, 48, 702, 231 } }) do fight("you", k[1], 17, k[4], k[2], k[3]) end
	for _, k in ipairs({ { 11, 58, 761, 197 }, { 12, 31, 640, 251 }, { 13, 66, 798, 214 }, { 14, 52, 731, 240 } }) do fight("you", k[1], 10, k[4], k[2], k[3]) end
	local top = {}
	for _, k in ipairs({ { 11, 98, 1102, 176 }, { 12, 97, 1088, 211 }, { 13, 99, 1140, 190 }, { 14, 96, 1051, 209 }, { 21, 97, 1121, 248 }, { 31, 98, 1190, 301 } }) do top[k[1]] = fight("vessa", k[1], 4, k[4], k[2], k[3], GOOD) end
	fight("torrin", 12, 3, 244, 74, 861, { late = .5, slow = .4, shank = true, pauses = { { 96, 4 } }, rush = { 5, 190 } }, top[12])
	fight("torrin", 11, 3, 181, 69, 828, { late = .8, slow = .5, shank = true, pauses = {}, rush = { 4 } }, top[11])
	fight("you", 21, 5, 281, 77, 884, { late = 1, slow = .4, shank = true, pauses = { { 140, 5 } }, rush = { 6, 205 } }, top[21])
	fight("you", 31, 5, 342, 71, 903, { late = 2, slow = .5, shank = true, pauses = {}, rush = { 30 } }, top[31])
	fight("you", 11, 3, 181, 84, 902, { late = .3, slow = .3, shank = true, pauses = {}, rush = { 14 } }, top[11])
	fight("you", 12, 3, 244, 37, 668, { late = 7, slow = .8, pauses = { { 61, 5 }, { 133, 9 }, { 201, 6 } }, rush = { 41 } }, top[12])
	fight("you", 13, 3, 203, 79, 861, { late = 1.2, slow = .4, shank = true, pauses = { { 88, 6 } }, rush = { 3 } }, top[13])
	fight("you", 14, 3, 226, 61, 779, { late = 4, slow = .5, shank = true, pauses = { { 150, 7 } }, rush = { 9 } }, top[14])
	return D
end

---------------------------------------------------------------------------
local function good(D)
	if type(D) ~= "table" or D.v ~= 2 then return end
	for _, k in ipairs({ "raids", "abilities", "players", "fights" }) do if type(D[k]) ~= "table" then return end end
	for _, r in ipairs(D.raids) do
		if type(r) ~= "table" or type(r[2]) ~= "string" or type(r.bosses) ~= "table" then return end
		for _, b in ipairs(r.bosses) do if type(b) ~= "table" or not b[1] or type(b[2]) ~= "string" then return end end
	end
	for _, a in pairs(D.abilities) do if type(a) ~= "table" or type(a[1]) ~= "string" then return end end
	for _, p in pairs(D.players) do if type(p) ~= "table" or type(p.name) ~= "string" or type(p.best) ~= "table" then return end end
	for _, f in ipairs(D.fights) do
		if type(f) ~= "table" or not D.players[f.who] then return end
		for _, k in ipairs({ "t", "s", "p", "v" }) do if type(f[k]) ~= "number" then return end end
		if f.s <= 0 or f.casts and type(f.casts) ~= "string" then return end
	end
	return true
end

function L.Load()
	if L.raids then return end
	local load = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
	if load then pcall(load, "WoWMobile_LogsData") end
	local D = rawget(_G, "WoWMobile_LogsData")
	if not good(D) then D = sample() end
	L.SAMPLE, L.at, L.abilities = D.sample, tonumber(D.at) or 0, D.abilities
	L.raids, L.bosses, L.players, L.fights, L.nights = {}, {}, {}, {}, {}
	for i, r in ipairs(D.raids) do
		L.raids[i] = { name = r[2], bosses = {} }
		for j, b in ipairs(r.bosses) do
			local boss = { id = b[1], name = b[2], raid = L.raids[i], fights = {} }
			L.raids[i].bosses[j], L.bosses[b[1]] = boss, boss
		end
	end
	for key, p in pairs(D.players) do
		p.key, p.me, p.first = key, key == D.me, p.name:match("^%S+")
		local n, sum = 0, 0
		for id, b in pairs(p.best) do if L.bosses[id] then n, sum = n + 1, sum + b[1] end end
		p.count, p.avg = n, n > 0 and sum / n or nil
		if p.me then L.me = p else L.players[#L.players + 1] = p end
	end
	table.sort(L.players, function(a, b) return a.name < b.name end)
	local ids = {}
	for _, f in ipairs(D.fights) do
		f.boss, f.player = L.bosses[f.b], D.players[f.who]
		if f.boss then
			f.p = math.max(0, math.min(100, f.p))
			if f.casts then
				local list = {}
				for t, a in f.casts:gmatch("([%d.]+):(%d+)") do
					t, a = tonumber(t), tonumber(a)
					if t and D.abilities[a] then list[#list + 1] = { t = t, a = a } end
				end
				f.list = #list > 0 and list or nil
			end
			f.up = type(f.up) == "table" and f.up or {}
			if f.id then ids[f.id] = f end
			L.fights[#L.fights + 1] = f
		end
	end
	table.sort(L.fights, function(a, b) return a.t > b.t end)
	for _, f in ipairs(L.fights) do
		f.vs = f.vs and ids[f.vs]
		f.boss.fights[#f.boss.fights + 1] = f
		if f.player.me then -- one evening in one raid
			local n = L.nights[#L.nights]
			if not n or n.raid ~= f.boss.raid or n.t - f.t > 8 * 3600 then n = { raid = f.boss.raid, t = f.t, fights = {} } L.nights[#L.nights + 1] = n end
			table.insert(n.fights, 1, f)
			n.t = f.t
		end
	end
end

-- Who to put next to a fight: the one the charger chose, or else the best one that can be compared
function L.Others(f)
	local o = {}
	for _, g in ipairs(f.boss.fights) do if g ~= f and g.list and g.player.class == f.player.class then o[#o + 1] = g end end
	table.sort(o, function(a, b) return a.p > b.p end)
	return o
end
function L.Versus(f) if f.vs and f.vs.list and f.vs ~= f then return f.vs end return L.Others(f)[1] end
function L.Mine(boss, class) for _, f in ipairs(boss.fights) do if f.player.me and f.list and f.player.class == class then return f end end end

---------------------------------------------------------------------------
-- What to change: one fight held against a better one
---------------------------------------------------------------------------
local function count(f, a) local n, first, last, gap, from = 0, nil, nil, 0, 0 for _, c in ipairs(f.list) do if c.a == a then n = n + 1 first = first or c.t if last and c.t - last > gap then gap, from = c.t - last, last end last = c.t end end return n, first, gap, from end
local function pause(f, over) -- the longest time without pressing anything, and all of them over so long
	local long, at, all, prev = 0, 0, 0, 0
	for _, c in ipairs(f.list) do
		local g = c.t - prev
		if g > long then long, at = g, prev end
		if over and g > over then all = all + g - over end
		prev = c.t
	end
	return long, at, all
end
function L.Clock(s) s = math.floor(s + .5) return ("%d:%02d"):format(s / 60, s % 60) end
local function times(n) return n == 1 and "once" or n == 2 and "twice" or n .. " times" end
function L.Name(p) return p.me and "You" or p.first end

function L.Slow(g) return math.max(3, g and pause(g) or 5) + 1.5 end -- a pause longer than the better player ever made is worth a look

function L.Tips(f, g)
	if f.tips and f.tips.g == g then return f.tips end
	local tips = { g = g }
	f.tips = tips
	if not g or not f.list or not g.list then return tips end
	local I, they = L.Name(f.player), L.Name(g.player)
	local function add(w, a, at, title, text) tips[#tips + 1] = { w = w, a = a, at = at, title = title, text = text } end
	local seen = {}
	for a, up in pairs(g.up) do
		local mine = f.up[a] or 0
		if L.abilities[a] then
			seen[a] = true
			if up - mine >= 5 then
				local _, _, gap, from = count(f, a)
				local _, _, usual = count(g, a)
				add((up - mine) * 1.5, a, math.min(f.s, from + math.min(gap, usual)), "Keep " .. L.abilities[a][1] .. " up", ("%s had it %d%% of the fight. %s had it %d%%."):format(I, mine, they, up))
			end
		end
	end
	for a, e in pairs(L.abilities) do
		local n, first = count(f, a)
		local m, theirs = count(g, a)
		if e[3] and e[3] >= 45 then
			local room = math.floor(math.max(0, f.s - (theirs or 0)) / e[3]) + 1
			if m > 0 and n == 0 then add(45, a, theirs, "Use " .. e[1], ("%s never used it. %s used it %s."):format(I, they, times(m)))
			elseif m > 0 and n < room and n / f.s < m / g.s * .95 then add(32, a, math.min(f.s, first + e[3]), "Use " .. e[1] .. " more", ("%s used it %s. There was time for %d."):format(I, times(n), room))
			elseif m > 0 and first - theirs > 8 then add(18, a, theirs, "Use " .. e[1] .. " sooner", ("%s waited until %s. %s used it at %s."):format(I, L.Clock(first), they, L.Clock(theirs))) end
		elseif m >= 4 and not seen[a] then
			local x, y = n / f.s * 60, m / g.s * 60
			if n == 0 then add(30, a, theirs, "Use " .. e[1], ("%s never used it. %s used it %s."):format(I, they, times(m)))
			elseif y - x >= .8 and x < y * .8 then add((1 - x / y) * 50, a, nil, "Use " .. e[1] .. " more", ("%s: %.1f a minute. %s: %.1f."):format(I, x, they, y)) end
		end
	end
	local theirs = pause(g)
	local over = math.max(3, theirs)
	local long, at, all = pause(f, over)
	if long >= L.Slow(g) then add(all * 2.2, nil, at, "Don't stop pressing", ("%s did nothing for %d seconds at %s. %s never stopped for more than %d."):format(I, long, L.Clock(at), they, math.ceil(theirs))) end
	table.sort(tips, function(a, b) if a.w ~= b.w then return a.w > b.w end return a.title < b.title end)
	while #tips > 4 do table.remove(tips) end
	return tips
end
-- every ability either of them used, the most used first: { ability, a minute, a minute }
function L.Side(f, g)
	local l = {}
	for a in pairs(L.abilities) do
		local n, m = count(f, a), g and g.list and count(g, a) or 0
		if n + m > 0 then l[#l + 1] = { a = a, n = n / f.s * 60, m = g and m / g.s * 60, nn = n, mm = m } end
	end
	table.sort(l, function(x, y) return math.max(x.n, x.m or 0) > math.max(y.n, y.m or 0) end)
	return l
end

function L.Day(t) return date("%a, %b ", t) .. tonumber(date("%d", t)) end
function L.Ago(t)
	local h = (time() - t) / 3600
	if h < 1 then return "less than an hour ago" elseif h < 2 then return "an hour ago" elseif h < 48 then return ("%d hours ago"):format(h) end
	return ("%d days ago"):format(h / 24)
end
function L.Note() return L.SAMPLE and "These raids and players are made up, to try the app." or "Data by Warcraft Logs, " .. L.Ago(L.at) .. "." end
