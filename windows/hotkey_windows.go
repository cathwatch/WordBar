package main

import (
	goruntime "runtime"
	"time"
	"unsafe"

	"golang.org/x/sys/windows"
)

var (
	procRegisterHotKey             = user32.NewProc("RegisterHotKey")
	procGetMessageW                = user32.NewProc("GetMessageW")
	procSendInput                  = user32.NewProc("SendInput")
	procGetAsyncKeyState           = user32.NewProc("GetAsyncKeyState")
	procGetClipboardSequenceNumber = user32.NewProc("GetClipboardSequenceNumber")
	procGetCursorPos               = user32.NewProc("GetCursorPos")
	procGetForegroundWindow        = user32.NewProc("GetForegroundWindow")
	procUnregisterHotKey           = user32.NewProc("UnregisterHotKey")
	procPeekMessageW               = user32.NewProc("PeekMessageW")
	procPostThreadMessageW         = user32.NewProc("PostThreadMessageW")
	procGetCurrentThreadId         = windows.NewLazySystemDLL("kernel32.dll").NewProc("GetCurrentThreadId")
)

const (
	modAlt      = 0x0001
	modControl  = 0x0002
	modShift    = 0x0004
	modWin      = 0x0008
	modNoRepeat = 0x4000

	wmHotkey = 0x0312
	wmApp    = 0x8000

	vkShift   = 0x10
	vkControl = 0x11
	vkMenu    = 0x12
	vkLWin    = 0x5B
	vkRWin    = 0x5C

	inputKeyboard  = 1
	keyEventFKeyUp = 0x0002
)

type point struct{ X, Y int32 }

type winMsg struct {
	Hwnd    uintptr
	Message uint32
	WParam  uintptr
	LParam  uintptr
	Time    uint32
	Pt      point
	_       [8]byte
}

type keyInput struct {
	Type  uint32
	_     uint32
	Vk    uint16
	Scan  uint16
	Flags uint32
	Time  uint32
	Extra uintptr
	_     [8]byte
}

type hotkeyReq struct {
	mods, vk uint32
	reply    chan error
}

// hotkeys owns one OS thread: WM_HOTKEY goes to the registering thread, and only that thread can unregister
type hotkeys struct {
	tid  uintptr
	reqs chan hotkeyReq
}

func startHotkeys(fn func()) *hotkeys {
	h := &hotkeys{reqs: make(chan hotkeyReq, 1)}
	ready := make(chan struct{})
	go func() {
		goruntime.LockOSThread()
		h.tid, _, _ = procGetCurrentThreadId.Call()
		var m winMsg
		// PostThreadMessage fails until the thread has a message queue; peeking creates it
		procPeekMessageW.Call(uintptr(unsafe.Pointer(&m)), 0, 0, 0, 0)
		close(ready)
		var cur hotkeyReq
		for {
			r, _, _ := procGetMessageW.Call(uintptr(unsafe.Pointer(&m)), 0, 0, 0)
			if int32(r) <= 0 {
				return
			}
			switch m.Message {
			case wmHotkey:
				go fn()
			case wmApp:
				for len(h.reqs) > 0 {
					req := <-h.reqs
					procUnregisterHotKey.Call(0, 1)
					if req.vk == 0 {
						req.reply <- nil
						continue
					}
					ok, _, err := procRegisterHotKey.Call(0, 1, uintptr(req.mods|modNoRepeat), uintptr(req.vk))
					if ok == 0 {
						if cur.vk != 0 {
							procRegisterHotKey.Call(0, 1, uintptr(cur.mods|modNoRepeat), uintptr(cur.vk))
						}
						req.reply <- err
						continue
					}
					cur = req
					req.reply <- nil
				}
			}
		}
	}()
	<-ready
	return h
}

// set replaces the hotkey; vk == 0 just unregisters. On failure the previous hotkey stays active.
func (h *hotkeys) set(mods, vk uint32) error {
	req := hotkeyReq{mods: mods, vk: vk, reply: make(chan error, 1)}
	h.reqs <- req
	procPostThreadMessageW.Call(h.tid, wmApp, 0, 0)
	return <-req.reply
}

func keyDown(vk uint16) bool {
	r, _, _ := procGetAsyncKeyState.Call(uintptr(vk))
	return r&0x8000 != 0
}

func sendKeys(keys []keyInput) {
	procSendInput.Call(uintptr(len(keys)), uintptr(unsafe.Pointer(&keys[0])), unsafe.Sizeof(keys[0]))
}

func clipboardSeq() uintptr {
	r, _, _ := procGetClipboardSequenceNumber.Call()
	return r
}

// copySelection presses Ctrl+C in the focused app and reports whether the clipboard changed
func copySelection(hotkeyVk uint16) bool {
	// The user is still holding the hotkey; with Shift down our Ctrl+C would become Ctrl+Shift+C (DevTools in browsers)
	deadline := time.Now().Add(700 * time.Millisecond)
	held := func() bool {
		return keyDown(vkShift) || keyDown(vkMenu) || keyDown(vkLWin) || keyDown(vkRWin) || keyDown(hotkeyVk)
	}
	for held() && time.Now().Before(deadline) {
		time.Sleep(10 * time.Millisecond)
	}
	var keys []keyInput
	for _, vk := range []uint16{vkShift, vkMenu, vkLWin, vkRWin} {
		if keyDown(vk) {
			keys = append(keys, keyInput{Type: inputKeyboard, Vk: vk, Flags: keyEventFKeyUp})
		}
	}
	keys = append(keys,
		keyInput{Type: inputKeyboard, Vk: vkControl},
		keyInput{Type: inputKeyboard, Vk: 'C'},
		keyInput{Type: inputKeyboard, Vk: 'C', Flags: keyEventFKeyUp},
	)
	if !keyDown(vkControl) {
		keys = append(keys, keyInput{Type: inputKeyboard, Vk: vkControl, Flags: keyEventFKeyUp})
	}

	seq := clipboardSeq()
	sendKeys(keys)
	for i := 0; i < 40; i++ {
		time.Sleep(10 * time.Millisecond)
		if clipboardSeq() != seq {
			// Some apps write the clipboard in several steps
			time.Sleep(30 * time.Millisecond)
			return true
		}
	}
	return false
}

func cursorPos() point {
	var p point
	procGetCursorPos.Call(uintptr(unsafe.Pointer(&p)))
	return p
}

func foregroundWindow() uintptr {
	r, _, _ := procGetForegroundWindow.Call()
	return r
}

func activate(hwnd uintptr) {
	if hwnd != 0 {
		procSetForegroundWindow.Call(hwnd)
	}
}
