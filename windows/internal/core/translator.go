package core

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/url"
	"strings"
	"sync/atomic"
	"time"
)

type TranslationResult struct {
	Original     string   `json:"original"`
	Translation  string   `json:"translation"`
	Alternatives []string `json:"alternatives"`
	SourceLang   string   `json:"sourceLang"`
}

var ErrTranslate = errors.New("Не вдалося отримати переклад")

type googleResponse struct {
	Sentences []struct {
		Trans *string `json:"trans"`
	} `json:"sentences"`
	Dict []struct {
		Terms []string `json:"terms"`
	} `json:"dict"`
	Src string `json:"src"`
}

var endpoints = [][2]string{
	{"https://translate.googleapis.com/translate_a/single", "gtx"},
	{"https://clients5.google.com/translate_a/single", "dict-chrome-ex"},
}

var preferred atomic.Int32

var client = &http.Client{Timeout: 10 * time.Second}

// Google rate-limits each unofficial endpoint per IP separately (HTTP 429), so fall back to the other one
func googleRequest(ctx context.Context, text, from, to string) (*googleResponse, error) {
	lastErr := ErrTranslate
	start := int(preferred.Load())
	for i := range endpoints {
		idx := (start + i) % len(endpoints)
		r, err := googleRequestAt(ctx, text, from, to, endpoints[idx])
		if err == nil {
			preferred.Store(int32(idx))
			return r, nil
		}
		if ctx.Err() != nil {
			return nil, ctx.Err()
		}
		lastErr = err
	}
	return nil, lastErr
}

// Unofficial Google Translate endpoints used by browser extensions: no API key needed
func googleRequestAt(ctx context.Context, text, from, to string, ep [2]string) (*googleResponse, error) {
	q := url.Values{}
	q.Set("client", ep[1])
	q.Set("sl", from)
	q.Set("tl", to)
	q.Add("dt", "t")
	q.Add("dt", "bd")
	q.Set("dj", "1")
	q.Set("q", text)
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, ep[0]+"?"+q.Encode(), nil)
	resp, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil, fmt.Errorf("%w: HTTP %d", ErrTranslate, resp.StatusCode)
	}
	var r googleResponse
	if err := json.NewDecoder(resp.Body).Decode(&r); err != nil {
		return nil, err
	}
	return &r, nil
}

func joined(r *googleResponse) string {
	var b strings.Builder
	for _, s := range r.Sentences {
		if s.Trans != nil {
			b.WriteString(*s.Trans)
		}
	}
	return strings.TrimSpace(b.String())
}

func dictAlternatives(r *googleResponse, main string) []string {
	seen := map[string]bool{NormalizedKey(main): true}
	var out []string
	for _, d := range r.Dict {
		for _, t := range d.Terms {
			k := NormalizedKey(t)
			if !seen[k] {
				seen[k] = true
				out = append(out, t)
			}
		}
	}
	if len(out) > 8 {
		out = out[:8]
	}
	return out
}

type memoryResult struct {
	text  string
	score float64
}

// MyMemory handles idioms much better than the free Google endpoint, which translates phrases literally
func memory(ctx context.Context, text, from, to string) *memoryResult {
	ctx, cancel := context.WithTimeout(ctx, 8*time.Second)
	defer cancel()
	q := url.Values{"q": {text}, "langpair": {from + "|" + to}}
	req, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://api.mymemory.translated.net/get?"+q.Encode(), nil)
	resp, err := client.Do(req)
	if err != nil {
		return nil
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		return nil
	}
	// responseStatus and match come back as numbers or strings depending on the error path
	var r struct {
		ResponseData struct {
			TranslatedText string `json:"translatedText"`
			Match          any    `json:"match"`
		} `json:"responseData"`
		ResponseStatus any `json:"responseStatus"`
	}
	if json.NewDecoder(resp.Body).Decode(&r) != nil {
		return nil
	}
	if st, ok := r.ResponseStatus.(float64); r.ResponseStatus != nil && (!ok || st != 200) {
		return nil
	}
	t := strings.TrimSpace(r.ResponseData.TranslatedText)
	if t == "" || strings.Contains(strings.ToUpper(t), "MYMEMORY WARNING") {
		return nil
	}
	score, _ := r.ResponseData.Match.(float64)
	return &memoryResult{t, score}
}

func isPhrase(s string) bool { return len(strings.Fields(s)) > 1 }

// merge picks the primary translation between Google and MyMemory; the other one becomes an alternative
func merge(google string, mem *memoryResult, phrase bool, extra []string) (string, []string) {
	primary := google
	others := append([]string(nil), extra...)
	if mem != nil && NormalizedKey(mem.text) != NormalizedKey(google) {
		if phrase && mem.score >= 0.7 {
			primary = mem.text
			others = append([]string{google}, others...)
		} else if mem.score >= 0.5 {
			others = append([]string{mem.text}, others...)
		}
	}
	if primary == "" && len(others) > 0 {
		primary = others[0]
	}
	seen := map[string]bool{NormalizedKey(primary): true}
	out := []string{}
	for _, o := range others {
		k := NormalizedKey(o)
		if !seen[k] {
			seen[k] = true
			out = append(out, o)
		}
	}
	return primary, out
}

var cyrillicLangs = map[string]bool{"uk": true, "ru": true, "be": true, "bg": true, "sr": true, "mk": true}

// Translate goes foreign → native. If the input is already in the native language,
// it translates to the foreign one and swaps, so the card is always foreign → native.
func Translate(ctx context.Context, text, foreign, native string) (*TranslationResult, error) {
	input := strings.TrimSpace(text)
	r, err := googleRequest(ctx, input, "auto", native)
	if err != nil {
		return nil, err
	}
	detected := r.Src
	if detected == "" {
		detected = foreign
	}

	if detected != foreign && detected != native {
		// Short words are often misdetected (e.g. Ukrainian "весело" as Russian), so fall back to the alphabet
		hasCyrillic := strings.ContainsFunc(input, func(c rune) bool { return c >= 0x0400 && c <= 0x04FF })
		if cyrillicLangs[native] != cyrillicLangs[foreign] {
			if hasCyrillic == cyrillicLangs[native] {
				detected = native
			} else {
				detected = foreign
			}
		} else {
			detected = foreign
		}
		if detected == foreign {
			if r, err = googleRequest(ctx, input, foreign, native); err != nil {
				return nil, err
			}
		}
	}

	if detected == native {
		memCh := make(chan *memoryResult, 1)
		go func() { memCh <- memory(ctx, input, native, foreign) }()
		back, err := googleRequest(ctx, input, native, foreign)
		if err != nil {
			return nil, err
		}
		foreignText, _ := merge(joined(back), <-memCh, isPhrase(input), nil)
		if foreignText == "" {
			return nil, ErrTranslate
		}
		return &TranslationResult{Original: foreignText, Translation: input, Alternatives: []string{}, SourceLang: foreign}, nil
	}

	google := joined(r)
	mem := memory(ctx, input, detected, native)
	main, alts := merge(google, mem, isPhrase(input), dictAlternatives(r, google))
	if main == "" {
		return nil, ErrTranslate
	}
	if len(alts) > 8 {
		alts = alts[:8]
	}
	return &TranslationResult{Original: input, Translation: main, Alternatives: alts, SourceLang: detected}, nil
}
