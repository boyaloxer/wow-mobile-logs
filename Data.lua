-- Data: your kills, from the file the Phone Charger writes (the addon WoWMobile_LogsData), and what follows from them.
-- The file: WoWMobile_LogsData = { v = 1, name = "First Last", at = time, metric = "dps" or "hps",
--   raids = { { id, name, bosses = { { id, name }, ... } }, ... },
--   kills = { { b = boss id, t = time, p = parse 0..100, v = damage or healing a second, s = seconds, r = report code, f = fight }, ... } }
local _, L = ...
local DAY = 86400

-- made up, to try the app
local function sample()
	local now = time()
	local D = { v = 1, name = "You", at = now - 1500, metric = "dps", sample = true, kills = {}, raids = {
		{ id = 1, name = "Barrow Deeps", bosses = { { 11, "Elder Tangleclaw" }, { 12, "Khalith the Dreadspinner" }, { 13, "Amethrax" }, { 14, "Well of Sorrow" }, { 15, "Del'lynar Songwood" } } },
		{ id = 2, name = "Hyjal Summit", bosses = { { 21, "The Wild King" }, { 22, "Time-Lost Battalion" } } },
		{ id = 3, name = "Onyxia", bosses = { { 31, "Onyxia" } } } } }
	local function night(ago, code, list)
		local t = now - ago * DAY
		for i, k in ipairs(list) do
			D.kills[#D.kills + 1] = { b = k[1], t = t + i * 780, p = k[2], v = k[3], s = k[4], r = code, f = i * 3 }
		end
	end
	night(17.1, "sampleA", { { 11, 41, 688, 214 }, { 12, 22, 601, 262 }, { 13, 48, 702, 231 } })
	night(12.0, "sampleB", { { 21, 63, 812, 305 }, { 31, 71, 903, 388 } })
	night(10.1, "sampleC", { { 11, 58, 761, 197 }, { 12, 31, 640, 251 }, { 13, 66, 798, 214 }, { 14, 52, 731, 240 } })
	night(5.0, "sampleD", { { 21, 77, 884, 281 }, { 31, 96, 1121, 342 } })
	night(3.1, "sampleE", { { 11, 84, 902, 181 }, { 12, 37, 668, 244 }, { 13, 79, 861, 203 }, { 14, 61, 779, 226 } })
	return D
end

local function good(D)
	if type(D) ~= "table" or D.v ~= 1 or type(D.raids) ~= "table" or type(D.kills) ~= "table" then return end
	for _, r in ipairs(D.raids) do
		if type(r) ~= "table" or type(r.name) ~= "string" or type(r.bosses) ~= "table" then return end
		for _, b in ipairs(r.bosses) do if type(b) ~= "table" or not b[1] or type(b[2]) ~= "string" then return end end
	end
	for _, k in ipairs(D.kills) do
		if type(k) ~= "table" or not k.b then return end
		for _, f in ipairs({ "t", "p", "v", "s" }) do if type(k[f]) ~= "number" then return end end
	end
	return true
end

local function mean(l) if #l == 0 then return end local n = 0 for _, v in ipairs(l) do n = n + v end return n / #l end
local function median(l) -- the middle one: what you usually do
	if #l == 0 then return end
	local s = {}
	for i, v in ipairs(l) do s[i] = v end
	table.sort(s)
	local m = (#s + 1) / 2
	return (s[math.floor(m)] + s[math.ceil(m)]) / 2
end

function L.Load()
	if L.raids then return end
	local load = C_AddOns and C_AddOns.LoadAddOn or LoadAddOn
	if load then pcall(load, "WoWMobile_LogsData") end
	local D = rawget(_G, "WoWMobile_LogsData")
	if not good(D) then D = sample() end
	L.SAMPLE, L.at, L.metric = D.sample, tonumber(D.at) or 0, D.metric == "hps" and "healing" or "damage"
	L.raids, L.bosses, L.nights = {}, {}, {}
	for i, r in ipairs(D.raids) do
		local raid = { name = r.name, bosses = {}, nights = {} }
		for j, b in ipairs(r.bosses) do
			local boss = { id = b[1], name = b[2], raid = raid, kills = {} }
			raid.bosses[j], L.bosses[b[1]] = boss, boss
		end
		L.raids[i] = raid
	end
	table.sort(D.kills, function(a, b) return a.t < b.t end)
	local by = {}
	for _, k in ipairs(D.kills) do
		local boss = L.bosses[k.b]
		if boss then
			k.p = math.min(100, math.max(0, k.p))
			k.boss = boss
			boss.kills[#boss.kills + 1] = k
			-- one evening in one raid: the same report, or within six hours
			local n = by[boss.raid]
			if not n or (n.code ~= k.r or not k.r) and k.t - n.last > 6 * 3600 then
				n = { raid = boss.raid, kills = {}, t = k.t, code = k.r }
				by[boss.raid], L.nights[#L.nights + 1], boss.raid.nights[#boss.raid.nights + 1] = n, n, n
			end
			n.last = k.t
			n.kills[#n.kills + 1] = k
		end
	end
	for _, b in pairs(L.bosses) do
		local p = {}
		for i, k in ipairs(b.kills) do
			p[i] = k.p
			if not b.top or k.p > b.top.p then b.top = k end
			b.fast = math.min(b.fast or k.s, k.s)
		end
		b.usual, b.last = median(p), b.kills[#b.kills]
	end
	for _, n in ipairs(L.nights) do
		local p = {}
		for i, k in ipairs(n.kills) do p[i] = k.p if not n.top or k.p > n.top.p then n.top = k end end
		n.avg = mean(p)
	end
	for _, r in ipairs(L.raids) do
		local best = {}
		r.done = 0
		for _, b in ipairs(r.bosses) do if b.top then best[#best + 1], r.done = b.top.p, r.done + 1 end end
		r.best = mean(best)
		r.night = r.nights[#r.nights]
	end
end

-- How much better the last evening was, on the bosses killed both then and the time before
function L.Trend(raid)
	local d = {}
	for _, k in ipairs(raid.night and raid.night.kills or {}) do
		for i, o in ipairs(k.boss.kills) do if o == k and i > 1 then d[#d + 1] = k.p - k.boss.kills[i - 1].p end end
	end
	return mean(d), #d
end
-- The boss with the most to gain: usually the furthest under the others
function L.WorkOn(raid)
	local low, all = nil, {}
	for _, b in ipairs(raid.bosses) do if b.usual then all[#all + 1] = b.usual if not low or b.usual < low.usual then low = b end end end
	if #all > 1 and low.usual < mean(all) - 5 then return low end
end
-- since the kill before: up, down or the same
function L.Step(boss)
	local n = #boss.kills
	if n > 1 then return boss.kills[n].p - boss.kills[n - 1].p end
end

function L.Clock(s) return ("%d:%02d"):format(s / 60, s % 60) end
function L.Day(t) return date("%a, %b ", t) .. tonumber(date("%d", t)) end
function L.Ago(t)
	local h = (time() - t) / 3600
	if h < 1 then return "less than an hour ago" elseif h < 2 then return "an hour ago" elseif h < 48 then return ("%d hours ago"):format(h) end
	return ("%d days ago"):format(h / 24)
end
function L.Note()
	if L.SAMPLE then return "These are sample raids, made up to try the app." end
	return "Data by Warcraft Logs, " .. L.Ago(L.at) .. ". A parse of 84 beats 84% of players of your spec on that boss."
end
