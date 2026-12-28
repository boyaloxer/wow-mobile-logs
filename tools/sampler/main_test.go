package main

import (
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func fake(t *testing.T, refuse bool) (*httptest.Server, *int) {
	n := 0
	return httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/oauth/token" {
			if i, s, _ := r.BasicAuth(); i != "my-id" || s != "my-secret" {
				w.WriteHeader(401)
				io.WriteString(w, `{"error":"invalid_client","seen":"`+s+`"}`)
				return
			}
			io.WriteString(w, `{"access_token":"my-token"}`)
			return
		}
		n++
		if r.Header.Get("Authorization") != "Bearer my-token" || r.URL.Path != "/api/v2/client" {
			t.Error("not signed in", r.URL.Path)
		}
		if refuse {
			w.WriteHeader(401)
			io.WriteString(w, `{"error":"must be opted into the new API rate limits my-token"}`)
			return
		}
		b, _ := io.ReadAll(r.Body)
		if strings.Count(string(b), "{") != strings.Count(string(b), "}") {
			t.Error("unbalanced", string(b))
		}
		if strings.Contains(string(b), "zones { id") {
			io.WriteString(w, `{"data":{"worldData":{"zones":[{"id":3002,"encounters":[{"id":1},{"id":2}]},{"id":5,"encounters":[{"id":9}]}]},"echo":"my-secret my-id"}}`)
			return
		}
		io.WriteString(w, `{"data":{}}`)
	})), &n
}

func try(t *testing.T, secret string, refuse bool) (error, []string, string, int) {
	s, n := fake(t, refuse)
	defer s.Close()
	site = s.URL
	var said []string
	a := &api{id: "my-id", secret: secret, dir: t.TempDir(), http: s.Client(), say: func(x string) { said = append(said, x) }}
	err := a.run()
	files, _ := filepath.Glob(filepath.Join(a.dir, "*"))
	for _, f := range files {
		b, _ := os.ReadFile(f)
		for _, k := range []string{"my-id", "my-secret", "my-token"} {
			if strings.Contains(string(b), k) {
				t.Error("the key is in", f)
			}
		}
	}
	return err, said, a.dir, *n
}

func TestAll(t *testing.T) {
	err, _, dir, n := try(t, "my-secret", false)
	if err != nil || n < 45 {
		t.Fatal(err, n)
	}
	for _, f := range []string{"rankings-1", "rankings-2", "events-casts", "player-buffs", "limits"} {
		if _, err := os.Stat(filepath.Join(dir, f+".json")); err != nil {
			t.Error(err)
		}
	}
	if _, err := os.Stat(filepath.Join(dir, "rankings-9.json")); err == nil {
		t.Error("another raid's boss was asked for")
	}
	t.Log(n, "questions")
}

func TestRefusals(t *testing.T) {
	if err, _, _, _ := try(t, "wrong", false); err == nil || strings.Contains(err.Error(), "wrong") {
		t.Error(err)
	}
	err, _, _, n := try(t, "my-secret", true)
	if err == nil || n != 1 || !strings.Contains(err.Error(), "new API rate limits") || strings.Contains(err.Error(), "my-token") {
		t.Error(err, n)
	}
}

func TestPage(t *testing.T) {
	p := &app{key: "k", dir: t.TempDir(), add: "127.0.0.1:1"}
	get := func(method, path, host, key, body string) int {
		r := httptest.NewRequest(method, path, strings.NewReader(body))
		r.Host = host
		r.Header.Set("X-Key", key)
		w := httptest.NewRecorder()
		p.handler().ServeHTTP(w, r)
		return w.Code
	}
	if get("GET", "/", "evil.example", "", "") != 403 || get("POST", "/go", "127.0.0.1:1", "x", "{}") != 403 || get("POST", "/go", "127.0.0.1:1", "k", "{}") != 400 || get("GET", "/", "127.0.0.1:1", "", "") != 200 {
		t.Error("the page lets in the wrong ones")
	}
	json.NewEncoder(io.Discard).Encode(p.lines)
}
