package core

import (
	"strings"
	"unicode"
	"unicode/utf8"
)

func normalizeAnswer(s string) string {
	t := strings.ToLower(s)
	t = strings.NewReplacer("ʼ", "", "’", "", "'", "", "ё", "е").Replace(t)
	t = strings.Map(func(r rune) rune {
		if r != '-' && unicode.IsPunct(r) {
			return -1
		}
		return r
	}, t)
	t = strings.Join(strings.Fields(t), " ")
	for _, p := range []string{"to ", "a ", "an ", "the "} {
		t = strings.TrimPrefix(t, p)
	}
	return t
}

func answerVariants(s string) []string {
	var out []string
	for _, part := range strings.FieldsFunc(s, func(r rune) bool { return r == ',' || r == ';' || r == '/' }) {
		if n := normalizeAnswer(part); n != "" {
			out = append(out, n)
		}
	}
	return out
}

func IsCorrect(answer string, expected []string) bool {
	a := normalizeAnswer(answer)
	if a == "" {
		return false
	}
	var candidates []string
	for _, e := range expected {
		candidates = append(candidates, answerVariants(e)...)
	}
	for _, e := range expected {
		candidates = append(candidates, normalizeAnswer(e))
	}
	for _, c := range candidates {
		if a == c {
			return true
		}
		n := utf8.RuneCountInString(c)
		allowed := 0
		if n >= 10 {
			allowed = 2
		} else if n >= 5 {
			allowed = 1
		}
		if allowed > 0 && levenshtein(a, c) <= allowed {
			return true
		}
	}
	return false
}

func levenshtein(as, bs string) int {
	a, b := []rune(as), []rune(bs)
	if len(a) == 0 {
		return len(b)
	}
	if len(b) == 0 {
		return len(a)
	}
	prev := make([]int, len(b)+1)
	cur := make([]int, len(b)+1)
	for j := range prev {
		prev[j] = j
	}
	for i := 1; i <= len(a); i++ {
		cur[0] = i
		for j := 1; j <= len(b); j++ {
			cost := 1
			if a[i-1] == b[j-1] {
				cost = 0
			}
			cur[j] = min(prev[j]+1, cur[j-1]+1, prev[j-1]+cost)
		}
		prev, cur = cur, prev
	}
	return prev[len(b)]
}
