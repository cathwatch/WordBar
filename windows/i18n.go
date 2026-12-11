package main

import (
	"fmt"
	"strings"
	"sync/atomic"

	"golang.org/x/sys/windows"
)

var uiLang atomic.Value

var studyLangs = map[string]bool{"en": true, "uk": true, "pl": true, "de": true, "fr": true, "es": true, "it": true}

func systemLang() string {
	langs, err := windows.GetUserPreferredUILanguages(windows.MUI_LANGUAGE_NAME)
	if err == nil && len(langs) > 0 && strings.HasPrefix(strings.ToLower(langs[0]), "uk") {
		return "uk"
	}
	return "en"
}

func setUILang(lang string) {
	if lang != "uk" && lang != "en" {
		lang = systemLang()
	}
	uiLang.Store(lang)
}

func currentUILang() string {
	if l, ok := uiLang.Load().(string); ok {
		return l
	}
	setUILang("")
	return uiLang.Load().(string)
}

// Only for text Go shows itself (tray, installer dialogs); messages sent to the page are translated there
func tr(key string, args ...any) string {
	s := key
	if currentUILang() != "uk" {
		if e, ok := goEnglish[key]; ok {
			s = e
		}
	}
	if len(args) > 0 {
		s = fmt.Sprintf(s, args...)
	}
	return s
}

var goEnglish = map[string]string{
	"Відкрити WordBar":         "Open WordBar",
	"Віджет на робочому столі": "Desktop widget",
	"Вийти":                       "Quit",
	"WordBar — все повторено":     "WordBar — all reviewed",
	"WordBar — на повторення: %d": "WordBar — to review: %d",
	"Не вдалося встановити WordBar: %s\nПрограма запуститься без встановлення.":                "Couldn't install WordBar: %s\nThe app will run without installing.",
	"WordBar видалено.\nТвої слова залишились у %s — якщо встановиш знову, вони підтягнуться.": "WordBar has been removed.\nYour words are still in %s — if you install it again, they'll be picked up.",
	"WordBar — словник і тренування слів":                                                      "WordBar — vocabulary and word practice",
}
