"""Turns the sampler's answers (logs-sample) into the file the Logs app loads. python3 tools/convert.py <logs-sample> <addon folder to make>
The Charging Dock will write the same file. Data.lua says what is in it."""
import json, os, re, sys, time
SRC, OUT = sys.argv[1], sys.argv[2]
def J(n):
    p = os.path.join(SRC, n + ".json")
    return (json.load(open(p, encoding="utf8")).get("data") or {}) if os.path.exists(p) else {}
def dig(v, *path):
    for p in path:
        if not isinstance(v, dict): return None
        v = v.get(p)
    return v
def lua(v):
    if v is None: return "nil"
    if v is True: return "true"
    if v is False: return "false"
    if isinstance(v, float): return repr(round(v, 2)).rstrip("0").rstrip(".") if v == v else "0"
    if isinstance(v, int): return str(v)
    if isinstance(v, str): return '"' + re.sub(r'[\x00-\x1f\\"]', lambda m: "\\%03d" % ord(m[0]), v) + '"'
    if isinstance(v, (list, tuple)): return "{" + ",".join(lua(x) for x in v) + "}"
    return "{" + ",".join((k if isinstance(k, str) and re.fullmatch(r"[a-z]\w*", k) and k not in ("end", "and", "or", "not", "in", "do", "if", "for") else f"[{lua(k)}]") + "=" + lua(x) for k, x in v.items() if x is not None) + "}"
sec = lambda ms: round((ms or 0) / 1000, 1)
icon = lambda s: re.sub(r"\.jpg$", "", s or "") or None
plain = lambda s: re.sub(r" \(Rank \d+\)$", "", s or "")
when = lambda ms: int((ms or 0) // 1000)
D = {"v": 3, "at": int(time.time()), "abilities": {}, "zones": [], "rankings": {}, "characters": {}, "guilds": {}, "reports": {}, "fights": {}, "logs": {}}
def ability(i, name, ic): D["abilities"].setdefault(i, [plain(name), icon(ic)])

for z in dig(J("world"), "worldData", "zones") or []:
    D["zones"].append({"id": z["id"], "name": z["name"], "bosses": [[e["id"], e["name"]] for e in z["encounters"]]})
boss_zone = {b[0]: z["id"] for z in D["zones"] for b in z["bosses"]}

def ranks(metric, x):
    e = dig(x, "worldData", "encounter")
    r = dig(e, "characterRankings" if metric != "speed" else "fightRankings")
    if not r or not r.get("rankings"): return
    rows = []
    for k in r["rankings"][:100]:
        rep, g, s = k.get("report") or {}, k.get("guild") or {}, k.get("server") or {}
        row = {"server": s.get("name"), "region": s.get("region"), "code": rep.get("code"), "f": rep.get("fightID"), "t": when(k.get("startTime")), "s": sec(k["duration"]), "g": g.get("name"), "gid": g.get("id")}
        if metric == "speed": row.update(deaths=k.get("deaths"))
        else: row.update(name=k["name"], class_=k["class"], spec=k["spec"], v=k["amount"], ilvl=k.get("bracketData"))
        row["class"] = row.pop("class_", None); rows.append(row)
    D["rankings"][f"{e['id']}:{metric}"] = rows
for f in sorted(os.listdir(SRC)):
    if re.fullmatch(r"rankings-\d+\.json", f): ranks("dps", J(f[:-5]))
ranks("hps", J("rankings-hps")); ranks("speed", J("rankings-speed"))

SPECS = {c["id"]: c["name"] for c in dig(J("classes"), "gameData", "classes") or []}
def key(name, server, region): return f"{name}@{server}-{region}".lower()
c = dig(J("character"), "characterData", "character")
if c:
    region = c["server"]["region"]["slug"]; k = key(c["name"], c["server"]["name"], region)
    ch = {"name": c["name"], "class": SPECS.get(c["classID"]), "server": c["server"]["name"], "region": region, "level": c.get("level"), "zones": {}, "bosses": {}, "reports": []}
    if c.get("guilds"): ch["g"], ch["gid"] = c["guilds"][0]["name"], c["guilds"][0]["id"]
    for z in D["zones"]:
        r = dig(J(f"character-zone-{z['id']}"), "characterData", "character", "zoneRankings")
        if not r or not r.get("rankings"): continue
        a = (r.get("allStars") or [{}])[0]; rows = {}
        for e in r["rankings"]:
            if not e.get("totalKills"): continue
            s = e.get("allStars") or {}
            rows[e["encounter"]["id"]] = {"best": e["rankPercent"], "med": e["medianPercent"], "kills": e["totalKills"], "v": e["bestAmount"], "fast": sec(e["fastestKill"]), "points": s.get("points"), "rank": s.get("rank"), "spec": e.get("spec")}
        ch["zones"][z["id"]] = {"best": r["bestPerformanceAverage"], "med": r["medianPerformanceAverage"], "metric": r["metric"], "points": a.get("points"), "most": a.get("possiblePoints"), "rank": a.get("rank"), "regionrank": a.get("regionRank"), "serverrank": a.get("serverRank"), "bosses": rows}
        ch["spec"] = ch.get("spec") or a.get("spec")
    b = dig(J("character-boss"), "characterData", "character", "encounterRankings")
    if b and b.get("ranks"):
        ch["bosses"][3345] = [{"p": x["rankPercent"], "today": x.get("todayPercent"), "t": when(x["startTime"]), "v": x["amount"], "s": sec(x["duration"]), "ilvl": x.get("bracketData"), "spec": x["spec"], "code": x["report"]["code"], "f": x["report"]["fightID"], "g": (x.get("guild") or {}).get("name")} for x in b["ranks"]]
    D["characters"][k], D["me"] = ch, k

g = dig(J("guild"), "guildData", "guild")
if g:
    r = dig(J("guild-zone"), "guildData", "guild", "zoneRanking") or {}
    three = lambda x: x and [[(x.get(w) or {}).get("number"), (x.get(w) or {}).get("color")] for w in ("worldRank", "regionRank", "serverRank")]
    G = {"name": g["name"], "server": g["server"]["name"], "region": g["server"]["region"]["slug"], "faction": dig(g, "faction", "name"), "size": dig(g, "members", "total"),
         "ranks": {3002: {"progress": three(r.get("progress")), "speed": three(r.get("speed")), "raid": three(r.get("completeRaidSpeed"))}},
         "members": [[m["name"], SPECS.get(m["classID"]), m.get("guildRank")] for m in g["members"]["data"]], "reports": []}
    for x in dig(J("guild-reports"), "reportData", "reports", "data") or []:
        G["reports"].append(x["code"])
        D["reports"][x["code"]] = {"title": x["title"], "t": when(x["startTime"]), "zone": dig(x, "zone", "id"), "zname": dig(x, "zone", "name"), "owner": dig(x, "owner", "name"), "gid": g["id"], "g": g["name"],
            "fights": [{"id": f["id"], "b": f["encounterID"], "name": f["name"], "kill": bool(f["kill"]), "t": when(x["startTime"] + f["startTime"]), "s": sec(f["endTime"] - f["startTime"]), "left": f.get("fightPercentage"), "size": f.get("size")} for f in x["fights"] if f["encounterID"]]}
    D["guilds"][g["id"]] = G

R = dig(J("report"), "reportData", "report"); FIGHT, WHO = 11, 14
R_ = lambda n: dig(J(n), "reportData", "report") or {}
if R:
    F = next(f for f in R["fights"] if f["id"] == FIGHT); t0, t1 = F["startTime"], F["endTime"]
    for a in R["masterData"]["abilities"]: ability(a["gameID"], a["name"], a["icon"])
    rk = (dig(R_("fight-rankings"), "rankings", "data") or [{}])[0]; parse = {}
    for role in (rk.get("roles") or {}).values():
        for p in role["characters"]: parse[p["name"]] = (p.get("rankPercent"), p.get("spec"))
    P = {}
    for field, table in (("dmg", "damagedone"), ("heal", "healing"), ("taken", "damagetaken")):
        for e in dig(R_("fight-" + table), "table", "data", "entries") or []:
            p = P.setdefault(e["id"], {"id": e["id"], "name": e["name"], "class": e["type"], "ilvl": e.get("itemLevel")})
            sp = (e.get("icon") or "").split("-"); p["spec"] = p.get("spec") or (sp[1] if len(sp) > 1 else None) or (parse.get(e["name"]) or (0, None))[1]
            p[field] = e["total"]; p.setdefault("active", {})[field] = sec(e.get("activeTime"))
            if field == "dmg":
                p["ab"] = [[a["guid"], a["total"]] for a in e.get("abilities") or []]
                for a in e.get("abilities") or []: ability(a["guid"], a["name"], a["icon"])
    for p in P.values(): p["p"] = (parse.get(p["name"]) or (None,))[0]
    P = {k: p for k, p in P.items() if p["class"] in SPECS.values()}
    fk = f"{R['code']}:{FIGHT}"
    D["fights"][fk] = {"b": F["encounterID"], "name": F["name"], "code": R["code"], "f": FIGHT, "kill": bool(F["kill"]), "t": when(R["startTime"] + t0), "s": sec(t1 - t0), "size": F["size"], "g": dig(R, "guild", "name"), "gid": dig(R, "guild", "id"), "deaths": rk.get("deaths"), "speed": dig(rk, "speed", "rankPercent"), "players": list(P.values())}
    # one player: what they did, when
    rel = lambda t: round((t - t0) / 1000, 1)
    ev = lambda n: dig(R_("events-" + n), "events", "data") or []
    names = {a["id"]: a["name"] for a in R["masterData"]["actors"]}
    L = {"casts": [[rel(e["timestamp"]), e["abilityGameID"], names.get(e.get("targetID"))] for e in ev("casts") if e["type"] == "cast"],
         "boss": [[rel(e["timestamp"]), e["abilityGameID"], names.get(e.get("targetID"))] for e in ev("boss") if e["type"] == "cast"], "damage": [], "auras": [], "dots": {}}
    for e in sorted(dig(R_("player-damagedone"), "table", "data", "entries") or [], key=lambda e: -e["total"]):
        ability(e["guid"], e["name"], e["abilityIcon"]); n = e["hitCount"] + e["tickCount"]
        L["damage"].append({"a": e["guid"], "v": e["total"], "uses": e.get("uses"), "n": n, "crit": e["critHitCount"] + e["critTickCount"], "miss": e["missCount"] + e["tickMissCount"], "ticks": e["tickCount"] > e["hitCount"], "up": e.get("uptime") and round(100 * e["uptime"] / (t1 - t0))})
    own = {e["abilityGameID"] for e in ev("buffs") if e.get("targetID") == WHO}
    for kind, n in (("buff", "player-buffs"), ("debuff", "player-debuffs")):
        for a in dig(R_(n), "table", "data", "auras") or []:
            ability(a["guid"], a["name"], a["abilityIcon"])
            L["auras"].append({"a": a["guid"], "kind": kind, "own": a["guid"] in own and kind == "buff" or None, "up": round(100 * a["totalUptime"] / (t1 - t0)), "n": a["totalUses"], "on": [[max(0, rel(b["startTime"])), min(sec(t1 - t0), rel(b["endTime"]))] for b in a["bands"]]})
    L["auras"].sort(key=lambda a: (not a["own"], -a["up"]))
    tick = {} # damage over time: from the cast to its last tick
    for e in ev("damagedone"):
        if e.get("tick"): tick.setdefault(e["abilityGameID"], []).append(rel(e["timestamp"]))
    cast = {}
    for t, a, _ in L["casts"]: cast.setdefault(a, []).append(t)
    for a, ts in tick.items():
        marks = sorted([(t, 0) for t in cast.get(a, [])] + [(t, 1) for t in ts]); on = []; step = 3.6 if a in cast else 4
        if a in cast and len(ts) <= len(cast[a]) + 1: # one hit at the end
            on = [[c, next((t for t in ts if t >= c), c)] for c in cast[a]]
        else:
            for t, _ in marks:
                if on and t - on[-1][1] <= step: on[-1][1] = t
                else: on.append([t, t])
        L["dots"][a] = [b for b in on if b[1] > b[0]]
    D["logs"][f"{fk}:{WHO}"] = L
used = {a for l in D["logs"].values() for x in (l["casts"], l["boss"]) for _, a, _ in x} | {x["a"] for l in D["logs"].values() for k in ("damage", "auras") for x in l[k]} | {a for f in D["fights"].values() for p in f["players"] for a, _ in p.get("ab", [])}
D["abilities"] = {k: v for k, v in D["abilities"].items() if k in used}
os.makedirs(OUT, exist_ok=True); name = os.path.basename(os.path.abspath(OUT))
open(f"{OUT}/{name}.toc", "w").write(f"## Interface: 16001\n## Title: WoW Mobile: Logs data\n## Notes: Data by Warcraft Logs (warcraftlogs.com), for the Logs app.\n## LoadOnDemand: 1\n\nData.lua\n")
open(f"{OUT}/Data.lua", "w", encoding="utf8").write("-- Data by Warcraft Logs, https://forever.warcraftlogs.com\nWoWMobile_LogsData = " + lua(D) + "\n")
print(os.path.getsize(f"{OUT}/Data.lua") // 1024, "KB;", {k: len(v) for k, v in D.items() if hasattr(v, "__len__")})
