package main

import (
	goruntime "runtime"
	"sync"

	"github.com/energye/systray"

	"wordbar/internal/icon"
)

type tray struct {
	mu        sync.Mutex
	ready     bool
	due       int
	widget    bool
	widgetBox *systray.MenuItem
	openItem  *systray.MenuItem
	quitItem  *systray.MenuItem
	icons     map[bool][]byte
}

// The tray gets its own OS thread with its own message loop; Wails owns the main thread
func startTray(a *App) *tray {
	t := &tray{due: -1, icons: map[bool][]byte{false: icon.TrayICO(false), true: icon.TrayICO(true)}}
	go func() {
		goruntime.LockOSThread()
		systray.Run(func() {
			systray.SetTitle(title)
			systray.SetOnClick(func(systray.IMenu) { go a.ToggleExpanded() })
			open := systray.AddMenuItem(tr("Відкрити WordBar"), "")
			open.Click(func() { go a.SetExpanded(true) })
			t.mu.Lock()
			t.openItem = open
			t.widgetBox = systray.AddMenuItemCheckbox(tr("Віджет на робочому столі"), "", true)
			t.mu.Unlock()
			t.widgetBox.Click(func() {
				t.mu.Lock()
				on := !t.widget
				t.mu.Unlock()
				go a.SetWidgetVisible(on)
			})
			systray.AddSeparator()
			quit := systray.AddMenuItem(tr("Вийти"), "")
			quit.Click(func() { go a.Quit() })

			t.mu.Lock()
			t.quitItem = quit
			t.ready = true
			due, widget := t.due, t.widget
			t.due = -1
			t.mu.Unlock()
			t.update(max(due, 0), widget)
		}, nil)
	}()
	return t
}

func (t *tray) update(due int, widget bool) {
	t.mu.Lock()
	defer t.mu.Unlock()
	if !t.ready {
		t.due, t.widget = due, widget
		return
	}
	if due != t.due {
		systray.SetIcon(t.icons[due > 0])
		tip := tr("WordBar — все повторено")
		if due > 0 {
			tip = tr("WordBar — на повторення: %d", due)
		}
		systray.SetTooltip(tip)
		t.due = due
	}
	t.widget = widget
	if widget {
		t.widgetBox.Check()
	} else {
		t.widgetBox.Uncheck()
	}
}

func (t *tray) retitle() {
	t.mu.Lock()
	defer t.mu.Unlock()
	if !t.ready {
		return
	}
	t.openItem.SetTitle(tr("Відкрити WordBar"))
	t.widgetBox.SetTitle(tr("Віджет на робочому столі"))
	t.quitItem.SetTitle(tr("Вийти"))
	t.due = -1
}

func (t *tray) quit() {
	systray.Quit()
}
