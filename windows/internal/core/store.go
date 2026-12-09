package core

import (
	"crypto/rand"
	"encoding/json"
	"fmt"
	"math"
	mrand "math/rand/v2"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"
)

const LearnedBox = 4

// Leitner intervals in days, indexed by box
var Intervals = []float64{0, 1, 3, 7, 14, 30, 60}

// Time is serialized like Swift's .iso8601 strategy (no fractional seconds), so words.json stays compatible with the Mac app
type Time struct{ time.Time }

func (t Time) MarshalJSON() ([]byte, error) {
	return json.Marshal(t.UTC().Format(time.RFC3339))
}

func (t *Time) UnmarshalJSON(b []byte) error {
	var s string
	if err := json.Unmarshal(b, &s); err != nil {
		return err
	}
	p, err := time.Parse(time.RFC3339, s)
	if err != nil {
		return err
	}
	t.Time = p
	return nil
}

type Word struct {
	ID           string   `json:"id"`
	Text         string   `json:"text"`
	Translation  string   `json:"translation"`
	Alternatives []string `json:"alternatives"`
	SourceLang   string   `json:"sourceLang"`
	Added        Time     `json:"added"`
	Box          int      `json:"box"`
	NextReview   Time     `json:"nextReview"`
	Correct      int      `json:"correct"`
	Wrong        int      `json:"wrong"`
}

func (w Word) IsLearned() bool { return w.Box >= LearnedBox }

type Store struct {
	mu       sync.Mutex
	words    []Word
	path     string
	OnChange func()
}

func NewStore(dir string) (*Store, error) {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return nil, err
	}
	s := &Store{path: filepath.Join(dir, "words.json")}
	if data, err := os.ReadFile(s.path); err == nil {
		if err := json.Unmarshal(data, &s.words); err != nil {
			return nil, fmt.Errorf("words.json: %w", err)
		}
	}
	return s, nil
}

func NormalizedKey(s string) string {
	return strings.ToLower(strings.TrimSpace(s))
}

func newID() string {
	var b [16]byte
	_, _ = rand.Read(b[:])
	b[6] = b[6]&0x0f | 0x40
	b[8] = b[8]&0x3f | 0x80
	return strings.ToUpper(fmt.Sprintf("%x-%x-%x-%x-%x", b[0:4], b[4:6], b[6:8], b[8:10], b[10:]))
}

func (s *Store) Words() []Word {
	s.mu.Lock()
	defer s.mu.Unlock()
	return append([]Word(nil), s.words...)
}

func (s *Store) dueLocked(now time.Time) []Word {
	var out []Word
	for _, w := range s.words {
		if !w.NextReview.After(now) {
			out = append(out, w)
		}
	}
	return out
}

func (s *Store) DueCount() int {
	s.mu.Lock()
	defer s.mu.Unlock()
	return len(s.dueLocked(time.Now()))
}

func (s *Store) indexLocked(id string) int {
	for i, w := range s.words {
		if w.ID == id {
			return i
		}
	}
	return -1
}

func (s *Store) Find(text string) *Word {
	s.mu.Lock()
	defer s.mu.Unlock()
	key := NormalizedKey(text)
	for _, w := range s.words {
		if NormalizedKey(w.Text) == key {
			return &w
		}
	}
	return nil
}

func (s *Store) Add(text, translation string, alternatives []string, sourceLang string) Word {
	if alternatives == nil {
		alternatives = []string{}
	}
	s.mu.Lock()
	key := NormalizedKey(text)
	for i, w := range s.words {
		if NormalizedKey(w.Text) == key {
			s.words[i].Translation = translation
			s.words[i].Alternatives = alternatives
			w = s.words[i]
			s.saveLocked()
			return w
		}
	}
	now := Time{time.Now()}
	w := Word{
		ID: newID(), Text: text, Translation: translation, Alternatives: alternatives,
		SourceLang: sourceLang, Added: now, NextReview: now,
	}
	s.words = append([]Word{w}, s.words...)
	s.saveLocked()
	return w
}

func (s *Store) mutate(id string, fn func(w *Word)) {
	s.mu.Lock()
	i := s.indexLocked(id)
	if i < 0 {
		s.mu.Unlock()
		return
	}
	fn(&s.words[i])
	s.saveLocked()
}

func (s *Store) SetTranslation(id, translation string) {
	s.mutate(id, func(w *Word) { w.Translation = translation })
}

func (s *Store) ResetProgress(id string) {
	s.mutate(id, func(w *Word) {
		w.Box = 0
		w.NextReview = Time{time.Now()}
	})
}

func (s *Store) Record(id string, correct bool) {
	s.mutate(id, func(w *Word) {
		if correct {
			w.Correct++
			w.Box = min(w.Box+1, len(Intervals)-1)
			w.NextReview = Time{time.Now().Add(time.Duration(Intervals[w.Box] * 86400 * float64(time.Second)))}
		} else {
			w.Wrong++
			w.Box = 0
			w.NextReview = Time{time.Now().Add(10 * time.Minute)}
		}
	})
}

func (s *Store) Delete(id string) {
	s.mu.Lock()
	i := s.indexLocked(id)
	if i < 0 {
		s.mu.Unlock()
		return
	}
	s.words = append(s.words[:i], s.words[i+1:]...)
	s.saveLocked()
}

func (s *Store) NextQuizWord(excluding string, practice bool) *Word {
	s.mu.Lock()
	defer s.mu.Unlock()
	pool := s.words
	if !practice {
		pool = s.dueLocked(time.Now())
	}
	if len(pool) == 0 {
		return nil
	}
	var candidates []Word
	for _, w := range pool {
		if w.ID != excluding {
			candidates = append(candidates, w)
		}
	}
	if len(candidates) == 0 {
		w := pool[0]
		return &w
	}
	if practice {
		minBox := math.MaxInt
		for _, w := range candidates {
			minBox = min(minBox, w.Box)
		}
		var weak []Word
		for _, w := range candidates {
			if w.Box <= minBox+1 {
				weak = append(weak, w)
			}
		}
		candidates = weak
	}
	w := candidates[mrand.IntN(len(candidates))]
	return &w
}

// saveLocked must be called with mu held; it releases mu before notifying listeners
func (s *Store) saveLocked() {
	for i := range s.words {
		if s.words[i].Alternatives == nil {
			s.words[i].Alternatives = []string{}
		}
	}
	data, err := json.MarshalIndent(s.words, "", "  ")
	if err == nil {
		tmp := s.path + ".tmp"
		if os.WriteFile(tmp, data, 0o644) == nil {
			_ = os.Rename(tmp, s.path)
		}
	}
	s.mu.Unlock()
	if s.OnChange != nil {
		s.OnChange()
	}
}
