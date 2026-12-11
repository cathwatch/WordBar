package core

import (
	"context"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
	"unicode/utf8"
)

func TestIsCorrect(t *testing.T) {
	cases := []struct {
		answer   string
		expected []string
		want     bool
	}{
		{"щастя", []string{"щастя"}, true},
		{"Щастя!", []string{"щастя"}, true},
		{"щасття", []string{"щастя"}, true},
		{"кіт", []string{"кит"}, false},
		{"to run", []string{"run"}, true},
		{"the apple", []string{"an apple"}, true},
		{"бігти", []string{"бігати, бігти; мчати"}, true},
		{"мчати", []string{"бігати, бігти; мчати"}, true},
		{"обʼєкт", []string{"об'єкт"}, true},
		{"", []string{"x"}, false},
		{"well-known", []string{"well known"}, true},
		{"serendipiti", []string{"serendipity"}, true},
	}
	for _, c := range cases {
		if got := IsCorrect(c.answer, c.expected); got != c.want {
			t.Errorf("IsCorrect(%q, %q) = %v, want %v", c.answer, c.expected, got, c.want)
		}
	}
}

// Same shape JSONEncoder(.iso8601) produces in the Mac app
const macJSON = `[
  {
    "added" : "2026-12-02T09:45:00Z",
    "alternatives" : [ "випадковість" ],
    "box" : 2,
    "correct" : 3,
    "id" : "7C5B2A1E-1111-4C2D-9E3F-ABCDEF012345",
    "nextReview" : "2026-12-05T09:45:00Z",
    "sourceLang" : "en",
    "text" : "serendipity",
    "translation" : "щаслива випадковість",
    "wrong" : 1
  }
]`

func TestMacCompatibility(t *testing.T) {
	dir := t.TempDir()
	if err := os.WriteFile(filepath.Join(dir, "words.json"), []byte(macJSON), 0o644); err != nil {
		t.Fatal(err)
	}
	s, err := NewStore(dir)
	if err != nil {
		t.Fatal(err)
	}
	ws := s.Words()
	if len(ws) != 1 || ws[0].Box != 2 || ws[0].Added.Year() != 2026 {
		t.Fatalf("unexpected words: %+v", ws)
	}
	s.Add("cat", "кіт", nil, "en")
	data, _ := os.ReadFile(filepath.Join(dir, "words.json"))
	if strings.Contains(string(data), "null") {
		t.Errorf("Swift Codable can't decode null arrays:\n%s", data)
	}
	var raw []map[string]any
	if err := json.Unmarshal(data, &raw); err != nil {
		t.Fatal(err)
	}
	for _, w := range raw {
		for _, k := range []string{"id", "text", "translation", "alternatives", "sourceLang", "added", "box", "nextReview", "correct", "wrong"} {
			if _, ok := w[k]; !ok {
				t.Errorf("missing key %q", k)
			}
		}
		if _, err := time.Parse(time.RFC3339, w["added"].(string)); err != nil || strings.Contains(w["added"].(string), ".") {
			t.Errorf("date %q must be ISO8601 without fractional seconds", w["added"])
		}
	}
}

func TestLeitner(t *testing.T) {
	s, _ := NewStore(t.TempDir())
	w := s.Add("cat", "кіт", nil, "en")
	if s.DueCount() != 1 {
		t.Fatal("new word should be due")
	}
	s.Record(w.ID, true)
	if s.DueCount() != 0 || s.Words()[0].Box != 1 {
		t.Fatal("correct answer should move to box 1")
	}
	if s.NextQuizWord("", false) != nil {
		t.Fatal("nothing should be due")
	}
	if s.NextQuizWord("", true) == nil {
		t.Fatal("practice should return a word")
	}
	s.Record(w.ID, false)
	got := s.Words()[0]
	if got.Box != 0 || got.Wrong != 1 || time.Until(got.NextReview.Time) < 9*time.Minute {
		t.Fatalf("wrong answer should reset to box 0 for 10 minutes: %+v", got)
	}
}

func TestTranslateLive(t *testing.T) {
	if os.Getenv("LIVE") == "" {
		t.Skip("set LIVE=1 to hit the translation endpoints")
	}
	for _, in := range []string{"serendipity", "весело", "break a leg"} {
		r, err := Translate(context.Background(), in, "en", "uk")
		if err != nil {
			t.Fatalf("%s: %v", in, err)
		}
		t.Logf("%s → %+v", in, *r)
	}
}

func TestSplitSpeech(t *testing.T) {
	if got := SplitSpeech("  hello   world "); len(got) != 1 || got[0] != "hello world" {
		t.Fatalf("short: %q", got)
	}
	long := strings.Repeat("слово ", 100)
	for _, c := range SplitSpeech(long) {
		if n := utf8.RuneCountInString(c); n > ttsChunk || n == 0 {
			t.Fatalf("chunk len %d", n)
		}
	}
	if got := SplitSpeech(strings.Repeat("a", 400)); len(got) != 3 {
		t.Fatalf("huge word: %d chunks", len(got))
	}
}
