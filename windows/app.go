package main

import (
	"context"
	"encoding/base64"
	"encoding/json"
	"errors"
	"os"
	"path/filepath"
	"strings"
	"sync"
	"time"
	"unicode/utf8"

	"github.com/wailsapp/wails/v2/pkg/runtime"

	"wordbar/internal/core"
)

const (
	title        = "WordBar"
	widgetWidth  = 320
	widgetHeight = 340
	fullWidth    = 464
	fullHeight   = 506
	quickWidth   = 360
	quickHeight  = 300
)

type Settings struct {
	ForeignLang   string  `json:"foreignLang"`
	NativeLang    string  `json:"nativeLang"`
	QuizMode      string  `json:"quizMode"`
	QuizDirection string  `json:"quizDirection"`
	WidgetX       *int32  `json:"widgetX,omitempty"`
	WidgetY       *int32  `json:"widgetY,omitempty"`
	WidgetHidden  bool    `json:"widgetHidden"`
	HotkeyMods    uint32  `json:"hotkeyMods"`
	HotkeyVk      uint32  `json:"hotkeyVk"`
	HotkeyLabel   string  `json:"hotkeyLabel"`
	AppLang       string  `json:"appLang"`
	Voice         string  `json:"voice"`
	SpeechRate    float64 `json:"speechRate"`
}

type State struct {
	Words         []core.Word `json:"words"`
	Due           int         `json:"due"`
	Settings      Settings    `json:"settings"`
	Expanded      bool        `json:"expanded"`
	Quick         bool        `json:"quick"`
	LaunchAtLogin bool        `json:"launchAtLogin"`
	HotkeyError   string      `json:"hotkeyError"`
	Version       string      `json:"version"`
	UpdateStatus  string      `json:"updateStatus"`
	UpdateReady   string      `json:"updateReady"`
}

// quickAdd is the popup opened by the global hotkey; it remembers what to go back to
type quickAdd struct {
	active       bool
	opened       time.Time
	prevFg       uintptr
	prevVisible  bool
	prevExpanded bool
	prevRect     rect
}

type App struct {
	ctx   context.Context
	store *core.Store
	dir   string
	win   *nativeWindow
	tray  *tray
	upd   *updater

	justUpdated bool

	mu              sync.Mutex
	settings        Settings
	expanded        bool
	quick           quickAdd
	hotkeyErr       string
	hk              *hotkeys
	quitting        bool
	cancelTranslate context.CancelFunc
	lastDue         int
}

func NewApp(dir string) (*App, error) {
	store, err := core.NewStore(dir)
	if err != nil {
		return nil, err
	}
	a := &App{
		store: store,
		dir:   dir,
		settings: Settings{
			ForeignLang: "en", NativeLang: "uk", QuizMode: "cards", QuizDirection: "toNative", SpeechRate: 0.9,
			HotkeyMods: modControl | modShift, HotkeyVk: 'E', HotkeyLabel: "Ctrl+Shift+E",
		},
	}
	if data, err := os.ReadFile(a.settingsPath()); err == nil {
		_ = json.Unmarshal(data, &a.settings)
	}
	if !studyLangs[a.settings.ForeignLang] {
		a.settings.ForeignLang = "en"
	}
	if !studyLangs[a.settings.NativeLang] {
		a.settings.NativeLang = "uk"
	}
	setUILang(a.settings.AppLang)
	store.OnChange = a.changed
	return a, nil
}

func (a *App) settingsPath() string { return filepath.Join(a.dir, "settings.json") }

func (a *App) saveSettingsLocked() {
	data, _ := json.MarshalIndent(a.settings, "", "  ")
	_ = os.WriteFile(a.settingsPath(), data, 0o644)
}

func (a *App) startup(ctx context.Context) {
	a.ctx = ctx
}

func (a *App) domReady(ctx context.Context) {
	if a.win != nil {
		return
	}
	hwnd := findOwnWindow(title)
	if hwnd == 0 {
		runtime.WindowShow(ctx)
		return
	}
	a.win = newNativeWindow(hwnd, a.windowMoved, a.deactivated)
	a.tray = startTray(a)
	a.hk = startHotkeys(a.onHotkey)
	a.registerCurrentHotkey()
	a.upd = newUpdater(a)
	if a.justUpdated {
		a.upd.status = "оновлено до " + version
	}
	a.upd.start()
	a.changed()

	a.mu.Lock()
	hidden := a.settings.WidgetHidden
	a.mu.Unlock()
	a.SetExpanded(hidden)

	go func() {
		for range time.Tick(time.Minute) {
			if a.store.DueCount() != a.dueSnapshot() {
				a.changed()
			}
		}
	}()
}

func (a *App) dueSnapshot() int {
	a.mu.Lock()
	defer a.mu.Unlock()
	return a.lastDue
}

func (a *App) beforeClose(ctx context.Context) bool {
	a.mu.Lock()
	quitting, expanded, quick := a.quitting, a.expanded, a.quick.active
	a.mu.Unlock()
	if quitting {
		return false
	}
	if quick {
		go a.closeQuick(true)
		return true
	}
	// Alt+F4 shouldn't kill the app: collapse the panel, or hide the widget
	if expanded {
		go a.SetExpanded(false)
	} else {
		go a.SetWidgetVisible(false)
	}
	return true
}

func (a *App) changed() {
	if a.ctx == nil {
		return
	}
	st := a.State()
	a.mu.Lock()
	a.lastDue = st.Due
	a.mu.Unlock()
	runtime.EventsEmit(a.ctx, "state", st)
	if a.tray != nil {
		a.tray.update(st.Due, !st.Settings.WidgetHidden)
	}
}

func (a *App) windowMoved() {
	a.mu.Lock()
	defer a.mu.Unlock()
	if a.expanded || a.quick.active || a.win == nil {
		return
	}
	r := a.win.rect()
	a.settings.WidgetX, a.settings.WidgetY = &r.Left, &r.Top
	a.saveSettingsLocked()
}

func (a *App) widgetOrigin() (int32, int32) {
	a.mu.Lock()
	defer a.mu.Unlock()
	if a.settings.WidgetX != nil && a.settings.WidgetY != nil {
		return *a.settings.WidgetX, *a.settings.WidgetY
	}
	wa := primaryWorkArea()
	return wa.Right - a.win.scale(widgetWidth) - a.win.scale(24), wa.Top + a.win.scale(24)
}

// Bound to JS below

func (a *App) State() State {
	a.mu.Lock()
	s, exp, quick, hkErr := a.settings, a.expanded, a.quick.active, a.hotkeyErr
	a.mu.Unlock()
	s.AppLang = currentUILang()
	return State{
		Words:         a.store.Words(),
		Due:           a.store.DueCount(),
		Settings:      s,
		Expanded:      exp,
		Quick:         quick,
		LaunchAtLogin: launchAtLogin(),
		HotkeyError:   hkErr,
		Version:       version,
		UpdateStatus:  a.updateStatus(),
		UpdateReady:   a.updateReady(),
	}
}

func (a *App) SetExpanded(on bool) {
	if a.win == nil {
		return
	}
	a.mu.Lock()
	wasExpanded := a.expanded
	if wasExpanded && !on && !a.win.visible() {
		wasExpanded = false
	}
	r := a.win.rect()
	q := a.quick
	if q.active {
		wasExpanded = q.prevExpanded && q.prevVisible
		r = q.prevRect
		a.quick.active = false
	}
	a.expanded = on
	hidden := a.settings.WidgetHidden
	a.mu.Unlock()
	if q.active {
		a.win.setTopmost(false)
	}

	if on {
		x, y := r.Left, r.Top
		if !wasExpanded {
			x, y = a.widgetOrigin()
		}
		a.win.setPinned(false)
		a.win.place(x, y, fullWidth, fullHeight)
		runtime.WindowShow(a.ctx)
		a.win.setPinned(false)
	} else {
		x, y := a.widgetOrigin()
		a.win.place(x, y, widgetWidth, widgetHeight)
		if hidden {
			runtime.WindowHide(a.ctx)
		} else {
			a.win.setPinned(true)
			runtime.WindowShow(a.ctx)
			a.win.setPinned(true)
		}
	}
	a.changed()
}

func (a *App) onHotkey() {
	a.mu.Lock()
	open := a.quick.active
	a.mu.Unlock()
	if open {
		a.closeQuick(true)
		return
	}

	fg := foregroundWindow()
	text := ""
	if fg != a.win.hwnd {
		old, _ := runtime.ClipboardGetText(a.ctx)
		a.mu.Lock()
		vk := a.settings.HotkeyVk
		a.mu.Unlock()
		if copySelection(uint16(vk)) {
			text, _ = runtime.ClipboardGetText(a.ctx)
			if old != "" && old != text {
				_ = runtime.ClipboardSetText(a.ctx, old)
			}
		}
	}
	text = strings.Join(strings.Fields(text), " ")
	if utf8.RuneCountInString(text) > 200 {
		text = string([]rune(text)[:200])
	}

	a.mu.Lock()
	a.quick = quickAdd{
		active:       true,
		opened:       time.Now(),
		prevFg:       fg,
		prevVisible:  a.win.visible(),
		prevExpanded: a.expanded,
		prevRect:     a.win.rect(),
	}
	a.mu.Unlock()

	runtime.EventsEmit(a.ctx, "quickAdd", text)
	a.changed()
	p := cursorPos()
	a.win.setPinned(false)
	a.win.place(p.X-a.win.scale(40), p.Y+a.win.scale(18), quickWidth, quickHeight)
	a.win.setTopmost(true)
	runtime.WindowShow(a.ctx)
	a.win.setPinned(false)
}

func (a *App) closeQuick(restoreFocus bool) {
	a.mu.Lock()
	q := a.quick
	a.quick.active = false
	a.mu.Unlock()
	if !q.active {
		return
	}
	a.win.setTopmost(false)
	switch {
	case !q.prevVisible:
		runtime.WindowHide(a.ctx)
	case q.prevExpanded:
		a.win.place(q.prevRect.Left, q.prevRect.Top, fullWidth, fullHeight)
	default:
		x, y := a.widgetOrigin()
		a.win.place(x, y, widgetWidth, widgetHeight)
		a.win.setPinned(true)
	}
	a.changed()
	if restoreFocus {
		activate(q.prevFg)
	}
}

// Clicking anywhere else closes the popup, like a popover
func (a *App) deactivated() {
	a.mu.Lock()
	close := a.quick.active && time.Since(a.quick.opened) > 400*time.Millisecond
	a.mu.Unlock()
	if close {
		a.closeQuick(false)
	}
}

func (a *App) CloseQuick() { a.closeQuick(true) }

func (a *App) updateStatus() string {
	if a.upd == nil {
		return ""
	}
	return a.upd.Status()
}

func (a *App) updateReady() string {
	if a.upd == nil {
		return ""
	}
	return a.upd.readyVersion()
}

func (a *App) InstallUpdate() error {
	if a.upd == nil {
		return errNoUpdater
	}
	return a.upd.install()
}

func (a *App) CheckUpdates() error {
	if a.upd == nil {
		return errNoUpdater
	}
	go a.upd.check()
	return nil
}

func (a *App) registerCurrentHotkey() {
	a.mu.Lock()
	mods, vk, label := a.settings.HotkeyMods, a.settings.HotkeyVk, a.settings.HotkeyLabel
	a.mu.Unlock()
	msg := ""
	if err := a.hk.set(mods, vk); err != nil {
		msg = label + " вже зайняте іншою програмою — вибери іншу комбінацію"
	}
	a.mu.Lock()
	a.hotkeyErr = msg
	a.mu.Unlock()
}

// SuspendHotkey frees the combination while the settings recorder listens, so pressing it reaches the page
func (a *App) SuspendHotkey(on bool) {
	if a.hk == nil {
		return
	}
	if on {
		_ = a.hk.set(0, 0)
		return
	}
	a.registerCurrentHotkey()
	a.changed()
}

func (a *App) SetHotkey(mods, vk uint32, label string) error {
	if a.hk == nil {
		return errors.New("гарячі клавіші недоступні")
	}
	if mods&(modControl|modAlt|modWin) == 0 || vk == 0 {
		return errors.New("Потрібна хоча б одна з клавіш Ctrl, Alt або Win")
	}
	if err := a.hk.set(mods, vk); err != nil {
		a.SuspendHotkey(false)
		return errors.New(label + " зайняте іншою програмою або Windows")
	}
	a.mu.Lock()
	a.settings.HotkeyMods, a.settings.HotkeyVk, a.settings.HotkeyLabel = mods, vk, label
	a.hotkeyErr = ""
	a.saveSettingsLocked()
	a.mu.Unlock()
	a.changed()
	return nil
}

func (a *App) ToggleExpanded() {
	a.mu.Lock()
	on := !a.expanded || !a.win.visible()
	a.mu.Unlock()
	a.SetExpanded(on)
}

func (a *App) SetWidgetVisible(on bool) {
	a.mu.Lock()
	a.settings.WidgetHidden = !on
	a.saveSettingsLocked()
	expanded := a.expanded
	a.mu.Unlock()
	if !expanded {
		a.SetExpanded(false)
	} else {
		a.changed()
	}
}

func (a *App) SaveSettings(s Settings) {
	a.mu.Lock()
	a.settings.ForeignLang = s.ForeignLang
	a.settings.NativeLang = s.NativeLang
	a.settings.QuizMode = s.QuizMode
	a.settings.QuizDirection = s.QuizDirection
	a.settings.Voice = s.Voice
	a.settings.SpeechRate = s.SpeechRate
	langChanged := s.AppLang != "" && s.AppLang != currentUILang()
	if s.AppLang != "" {
		a.settings.AppLang = s.AppLang
		setUILang(s.AppLang)
	}
	a.saveSettingsLocked()
	a.mu.Unlock()
	if langChanged && a.tray != nil {
		a.tray.retitle()
	}
	a.changed()
}

func (a *App) Translate(text string) (*core.TranslationResult, error) {
	ctx, cancel := context.WithCancel(context.Background())
	a.mu.Lock()
	if a.cancelTranslate != nil {
		a.cancelTranslate()
	}
	a.cancelTranslate = cancel
	foreign, native := a.settings.ForeignLang, a.settings.NativeLang
	a.mu.Unlock()

	r, err := core.Translate(ctx, text, foreign, native)
	if errors.Is(err, context.Canceled) {
		return nil, errors.New("cancelled")
	}
	if err != nil && !errors.Is(err, core.ErrTranslate) {
		return nil, errors.New("Помилка мережі")
	}
	if err != nil {
		return nil, core.ErrTranslate
	}
	return r, nil
}

// Speech returns MP3 audio as base64: Wails would otherwise encode []byte as a JSON number array
func (a *App) Speech(text, lang string) (string, error) {
	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
	defer cancel()
	b, err := core.GoogleSpeech(ctx, text, lang)
	if err != nil {
		return "", core.ErrSpeech
	}
	return base64.StdEncoding.EncodeToString(b), nil
}

func (a *App) Exists(text string) bool { return a.store.Find(text) != nil }

func (a *App) AddWord(text, translation string, alternatives []string, sourceLang string) {
	a.store.Add(text, translation, alternatives, sourceLang)
}

func (a *App) SetTranslation(id, translation string) { a.store.SetTranslation(id, translation) }
func (a *App) DeleteWord(id string)                  { a.store.Delete(id) }
func (a *App) ResetProgress(id string)               { a.store.ResetProgress(id) }
func (a *App) Record(id string, correct bool)        { a.store.Record(id, correct) }

func (a *App) NextQuizWord(excluding string, practice bool) *core.Word {
	return a.store.NextQuizWord(excluding, practice)
}

func (a *App) CheckAnswer(answer string, expected []string) bool {
	return core.IsCorrect(answer, expected)
}

func (a *App) SetLaunchAtLogin(on bool) error {
	err := setLaunchAtLogin(on)
	a.changed()
	return err
}

func (a *App) OpenDataDir() { openFolder(a.dir) }

func (a *App) Quit() {
	a.mu.Lock()
	a.quitting = true
	a.mu.Unlock()
	if a.tray != nil {
		a.tray.quit()
	}
	runtime.Quit(a.ctx)
}
