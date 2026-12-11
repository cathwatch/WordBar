package core

import (
	"context"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strings"
	"unicode/utf8"
)

var ErrSpeech = errors.New("Не вдалося отримати озвучку")

// translate_tts rejects queries longer than ~200 characters, so long phrases go in several requests
const ttsChunk = 180

func SplitSpeech(text string) []string {
	var chunks []string
	var cur strings.Builder
	for _, w := range strings.Fields(text) {
		for utf8.RuneCountInString(w) > ttsChunk {
			r := []rune(w)
			chunks = append(chunks, string(r[:ttsChunk]))
			w = string(r[ttsChunk:])
		}
		if cur.Len() > 0 && utf8.RuneCountInString(cur.String())+1+utf8.RuneCountInString(w) > ttsChunk {
			chunks = append(chunks, cur.String())
			cur.Reset()
		}
		if cur.Len() > 0 {
			cur.WriteByte(' ')
		}
		cur.WriteString(w)
	}
	if cur.Len() > 0 {
		chunks = append(chunks, cur.String())
	}
	return chunks
}

// GoogleSpeech returns MP3 audio from the unofficial Google Translate TTS endpoint.
// MP3 frames are self-contained, so chunk responses can simply be concatenated.
func GoogleSpeech(ctx context.Context, text, lang string) ([]byte, error) {
	chunks := SplitSpeech(text)
	if len(chunks) == 0 {
		return nil, ErrSpeech
	}
	var out []byte
	for i, c := range chunks {
		q := url.Values{}
		q.Set("ie", "UTF-8")
		q.Set("client", "tw-ob")
		q.Set("tl", lang)
		q.Set("q", c)
		q.Set("total", fmt.Sprint(len(chunks)))
		q.Set("idx", fmt.Sprint(i))
		q.Set("textlen", fmt.Sprint(utf8.RuneCountInString(c)))
		req, _ := http.NewRequestWithContext(ctx, http.MethodGet, "https://translate.google.com/translate_tts?"+q.Encode(), nil)
		req.Header.Set("User-Agent", "Mozilla/5.0")
		resp, err := client.Do(req)
		if err != nil {
			return nil, err
		}
		b, err := io.ReadAll(io.LimitReader(resp.Body, 5<<20))
		resp.Body.Close()
		if err != nil {
			return nil, err
		}
		if resp.StatusCode != http.StatusOK || !strings.HasPrefix(resp.Header.Get("Content-Type"), "audio/") {
			return nil, ErrSpeech
		}
		out = append(out, b...)
	}
	return out, nil
}
