// The Logs sampler: a developer's tool. It asks Warcraft Logs' API, with your own key, for one of everything the Logs app shows, and
// writes the answers beside itself (logs-sample). The key is only kept in memory while it runs: it is in none of the files.
package main

import (
	"bytes"
	"crypto/rand"
	_ "embed"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"net/url"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"
)

//go:embed page.html
var page string

var site = "https://forever.warcraftlogs.com"

const agent = "WoWMobileLogsSampler/0.1 (github.com/boyaloxer/wow-mobile-logs)"

type api struct {
	token, id, secret, dir string
	say                    func(string)
	http                   *http.Client
}

// nothing that is written or shown may hold the key
func (a *api) clean(s string) string {
	for _, k := range []string{a.secret, a.token, a.id} {
		if k != "" {
			s = strings.ReplaceAll(s, k, "[key]")
		}
	}
	return s
}

func short(b []byte) string {
	s := strings.Join(strings.Fields(string(b)), " ")
	if len(s) > 240 {
		s = s[:240]
	}
	return s
}

func (a *api) login() error {
	q, _ := http.NewRequest("POST", site+"/oauth/token", strings.NewReader(url.Values{"grant_type": {"client_credentials"}}.Encode()))
	q.SetBasicAuth(a.id, a.secret)
	q.Header.Set("Content-Type", "application/x-www-form-urlencoded")
	q.Header.Set("User-Agent", agent)
	res, err := a.http.Do(q)
	if err != nil {
		return errors.New("Warcraft Logs can't be reached: " + a.clean(err.Error()))
	}
	defer res.Body.Close()
	b, _ := io.ReadAll(io.LimitReader(res.Body, 1<<20))
	var t struct {
		Token string `json:"access_token"`
	}
	if json.Unmarshal(b, &t) != nil || t.Token == "" {
		return fmt.Errorf("Warcraft Logs didn't take the key (%d): %s", res.StatusCode, a.clean(short(b)))
	}
	a.token = t.Token
	return nil
}

// asks one thing and writes the answer down, also when it is an error: that is worth knowing too
func (a *api) ask(name, query string, vars map[string]any) (map[string]any, error) {
	body, _ := json.Marshal(map[string]any{"query": query, "variables": vars})
	q, _ := http.NewRequest("POST", site+"/api/v2/client", bytes.NewReader(body))
	q.Header.Set("Authorization", "Bearer "+a.token)
	q.Header.Set("Content-Type", "application/json")
	q.Header.Set("User-Agent", agent)
	res, err := a.http.Do(q)
	if err != nil {
		return nil, errors.New(a.clean(err.Error()))
	}
	defer res.Body.Close()
	b, err := io.ReadAll(io.LimitReader(res.Body, 64<<20))
	if err != nil {
		return nil, errors.New(a.clean(err.Error()))
	}
	if err := os.WriteFile(filepath.Join(a.dir, name+".json"), []byte(a.clean(string(b))), 0o644); err != nil {
		return nil, err
	}
	var out struct {
		Data   map[string]any `json:"data"`
		Errors []struct {
			Message string `json:"message"`
		} `json:"errors"`
	}
	if json.Unmarshal(b, &out) != nil {
		return nil, fmt.Errorf("%d: %s", res.StatusCode, a.clean(short(b)))
	}
	if res.StatusCode == 401 || res.StatusCode == 429 {
		return nil, &stop{fmt.Sprintf("%d: %s", res.StatusCode, a.clean(short(b)))}
	}
	if len(out.Errors) > 0 {
		return out.Data, errors.New(a.clean(out.Errors[0].Message))
	}
	return out.Data, nil
}

type stop struct{ why string } // no use in asking on

func (s *stop) Error() string { return s.why }

func dig(v any, path ...string) any {
	for _, p := range path {
		m, ok := v.(map[string]any)
		if !ok {
			return nil
		}
		v = m[p]
	}
	return v
}

func (a *api) run() error {
	if err := a.login(); err != nil {
		return err
	}
	a.say("The key works.")
	bad := 0
	var last error
	get := func(name, query string, vars map[string]any) map[string]any {
		var s *stop
		if errors.As(last, &s) {
			return nil
		}
		d, err := a.ask(name, query, vars)
		if err != nil {
			last = err
			bad++
			a.say(name + ": " + err.Error())
		} else {
			a.say(name)
		}
		time.Sleep(250 * time.Millisecond)
		return d
	}
	const report, fight, source = "WbwZ24gCpFcJKnDM", 11, 14
	kind := `name kind ofType { name kind ofType { name kind ofType { name kind } } }`
	get("schema", `{ __schema { queryType { name } types { name kind description enumValues { name description } inputFields { name type { `+kind+` } } fields { name description args { name description defaultValue type { `+kind+` } } type { `+kind+` } } } } }`, nil)
	w := get("world", `{ worldData { zones { id name frozen expansion { id name } brackets { type min max bucket } difficulties { id name sizes } partitions { id name compactName default } encounters { id name } } } rateLimitData { limitPerHour pointsSpentThisHour pointsResetIn } }`, nil)
	// the home page: every boss of the raid, and its guilds
	if zones, ok := dig(w, "worldData", "zones").([]any); ok {
		for _, z := range zones {
			if id, _ := dig(z, "id").(float64); id != 3002 {
				continue
			}
			list, _ := dig(z, "encounters").([]any)
			for _, e := range list {
				id, _ := dig(e, "id").(float64)
				get(fmt.Sprintf("rankings-%d", int(id)), `query($e: Int) { worldData { encounter(id: $e) { id name characterRankings(metric: dps, page: 1) } } }`, map[string]any{"e": int(id)})
			}
		}
	}
	get("rankings-hps", `{ worldData { encounter(id: 3345) { id name characterRankings(metric: hps, page: 1) } } }`, nil)
	get("rankings-class", `{ worldData { encounter(id: 3345) { id name characterRankings(metric: dps, className: "Rogue", page: 1) } } }`, nil)
	get("rankings-speed", `{ worldData { encounter(id: 3345) { id name fightRankings(metric: speed, page: 1) } } }`, nil)
	get("classes", `{ gameData { classes { id name slug specs { id name slug } } } }`, nil)
	// a character
	who := `character(name: "Black Forces", serverSlug: "pvp", serverRegion: "us")`
	get("character", `{ characterData { `+who+` { id canonicalID name classID level hidden server { name slug region { name slug } } guilds { id name } recentReports(limit: 10) { data { code title startTime endTime zone { id name } guild { id name } } } } } }`, nil)
	for _, z := range []int{3001, 3002, 3003, 3004, 3005, 3006} {
		get(fmt.Sprintf("character-zone-%d", z), `query($z: Int) { characterData { `+who+` { name zoneRankings(zoneID: $z) } } }`, map[string]any{"z": z})
	}
	get("character-zone-default", `{ characterData { `+who+` { name zoneRankings } } }`, nil)
	get("character-boss", `{ characterData { `+who+` { name encounterRankings(encounterID: 3345) } } }`, nil)
	// a guild
	get("guild", `{ guildData { guild(id: 835164) { id name description faction { name } server { name slug region { slug } } members(limit: 40, page: 1) { total data { id name classID guildRank } } } } }`, nil)
	rank := `worldRank { number percentile color } regionRank { number percentile color } serverRank { number percentile color }`
	get("guild-zone", `{ guildData { guild(id: 835164) { name zoneRanking(zoneId: 3002) { progress { `+rank+` } speed { `+rank+` } completeRaidSpeed { `+rank+` } } } } }`, nil)
	get("guild-reports", `{ reportData { reports(guildID: 835164, limit: 15) { data { code title startTime endTime zone { id name } owner { name } fights(killType: Encounters) { id encounterID name kill startTime endTime fightPercentage size difficulty } } } } }`, nil)
	// a fight: who was there, and all of one player
	r := func(what string) string {
		return fmt.Sprintf(`query($c: String, $f: [Int], $s: Int) { reportData { report(code: $c) { %s } } }`, what)
	}
	v := map[string]any{"c": report, "f": []int{fight}, "s": source}
	get("report", `query($c: String) { reportData { report(code: $c) { code title startTime endTime zone { id name } guild { id name } owner { name } fights { id encounterID name kill startTime endTime size difficulty bossPercentage fightPercentage lastPhase friendlyPlayers enemyNPCs { id gameID } phaseTransitions { id startTime } } masterData(translate: true) { gameVersion lang actors { id gameID name type subType icon petOwner server } abilities { gameID name icon type } } } } }`, map[string]any{"c": report})
	one := map[string]any{"c": report, "f": []int{fight}}
	r1 := func(what string) string {
		return `query($c: String, $f: [Int]) { reportData { report(code: $c) { ` + what + ` } } }`
	}
	get("fight-rankings", r1(`rankings(fightIDs: $f)`), one)
	get("fight-details", r1(`playerDetails(fightIDs: $f, includeCombatantInfo: true)`), one)
	for _, t := range []string{"DamageDone", "Healing", "DamageTaken", "Deaths", "Casts", "Interrupts", "Dispels", "Summary"} {
		get("fight-"+strings.ToLower(t), r1(`table(dataType: `+t+`, fightIDs: $f)`), one)
	}
	get("fight-graph", r1(`graph(dataType: DamageDone, fightIDs: $f)`), one)
	for _, t := range []string{"DamageDone", "DamageTaken", "Healing", "Casts", "Buffs", "Debuffs", "Resources", "Summary"} {
		get("player-"+strings.ToLower(t), r(`table(dataType: `+t+`, fightIDs: $f, sourceID: $s)`), v)
	}
	get("player-graph", r(`graph(dataType: DamageDone, fightIDs: $f, sourceID: $s)`), v)
	for _, t := range []string{"Casts", "Buffs", "Debuffs", "DamageDone", "DamageTaken", "Resources"} {
		get("events-"+strings.ToLower(t), r(`events(dataType: `+t+`, fightIDs: $f, sourceID: $s, limit: 10000) { data nextPageTimestamp }`), v)
	}
	get("events-buffs-on", r(`events(dataType: Buffs, fightIDs: $f, targetID: $s, limit: 10000) { data nextPageTimestamp }`), v)
	get("events-boss", r1(`events(dataType: Casts, fightIDs: $f, hostilityType: Enemies, limit: 10000) { data nextPageTimestamp }`), one)
	get("limits", `{ rateLimitData { limitPerHour pointsSpentThisHour pointsResetIn } }`, nil)
	var s *stop
	if errors.As(last, &s) {
		return errors.New("Warcraft Logs stopped answering. " + s.why)
	}
	if bad > 0 {
		a.say(fmt.Sprintf("%d questions had no answer. That is written down too.", bad))
	}
	return nil
}

type app struct {
	sync.Mutex
	lines         []string
	busy, done    bool
	failed        string
	key, dir, add string
}

func (p *app) handler() http.Handler {
	m := http.NewServeMux()
	m.HandleFunc("GET /{$}", func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Security-Policy", "default-src 'self' 'unsafe-inline'; frame-ancestors 'none'; form-action 'none'")
		w.Header().Set("Cache-Control", "no-store")
		io.WriteString(w, strings.ReplaceAll(page, "{{KEY}}", p.key))
	})
	m.HandleFunc("GET /state", func(w http.ResponseWriter, r *http.Request) {
		p.Lock()
		defer p.Unlock()
		json.NewEncoder(w).Encode(map[string]any{"lines": p.lines, "busy": p.busy, "done": p.done, "failed": p.failed})
	})
	m.HandleFunc("POST /go", func(w http.ResponseWriter, r *http.Request) {
		var in struct{ ID, Secret string }
		if json.NewDecoder(io.LimitReader(r.Body, 4096)).Decode(&in) != nil || strings.TrimSpace(in.ID) == "" || strings.TrimSpace(in.Secret) == "" {
			http.Error(w, "Both fields are needed", 400)
			return
		}
		p.Lock()
		defer p.Unlock()
		if p.busy {
			return
		}
		p.busy, p.done, p.failed, p.lines = true, false, "", nil
		go func() {
			a := &api{id: strings.TrimSpace(in.ID), secret: strings.TrimSpace(in.Secret), dir: p.dir, http: &http.Client{Timeout: 90 * time.Second}}
			a.say = func(s string) { p.Lock(); p.lines = append(p.lines, s); p.Unlock() }
			err := os.MkdirAll(a.dir, 0o755)
			if err == nil {
				err = a.run()
			}
			p.Lock()
			p.busy, p.done = false, err == nil
			if err != nil {
				p.failed = err.Error()
			}
			os.WriteFile(filepath.Join(a.dir, "log.txt"), []byte(strings.Join(p.lines, "\n")+"\n"+p.failed+"\n"), 0o644)
			p.Unlock()
		}()
	})
	m.HandleFunc("POST /quit", func(w http.ResponseWriter, r *http.Request) {
		go func() { time.Sleep(200 * time.Millisecond); os.Exit(0) }()
	})
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) { // only this computer's own page
		if r.Host != p.add || r.Method == "POST" && r.Header.Get("X-Key") != p.key {
			http.Error(w, "no", 403)
			return
		}
		m.ServeHTTP(w, r)
	})
}

func main() {
	l, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		log.Fatal(err)
	}
	k := make([]byte, 16)
	rand.Read(k)
	exe, err := os.Executable()
	if err != nil {
		log.Fatal(err)
	}
	p := &app{key: hex.EncodeToString(k), dir: filepath.Join(filepath.Dir(exe), "logs-sample"), add: l.Addr().String()}
	openBrowser("http://" + p.add)
	log.Fatal(http.Serve(l, p.handler()))
}
