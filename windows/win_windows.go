package main

import (
	"os"
	"os/exec"
	"sync/atomic"
	"syscall"
	"unsafe"

	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/registry"
)

var (
	user32                       = windows.NewLazySystemDLL("user32.dll")
	procEnumWindows              = user32.NewProc("EnumWindows")
	procGetWindowTextW           = user32.NewProc("GetWindowTextW")
	procGetWindowThreadProcessId = user32.NewProc("GetWindowThreadProcessId")
	procGetWindowLongPtrW        = user32.NewProc("GetWindowLongPtrW")
	procSetWindowLongPtrW        = user32.NewProc("SetWindowLongPtrW")
	procCallWindowProcW          = user32.NewProc("CallWindowProcW")
	procSetWindowPos             = user32.NewProc("SetWindowPos")
	procGetWindowRect            = user32.NewProc("GetWindowRect")
	procGetDpiForWindow          = user32.NewProc("GetDpiForWindow")
	procMonitorFromWindow        = user32.NewProc("MonitorFromWindow")
	procMonitorFromPoint         = user32.NewProc("MonitorFromPoint")
	procGetMonitorInfoW          = user32.NewProc("GetMonitorInfoW")
	procSetForegroundWindow      = user32.NewProc("SetForegroundWindow")
	procIsWindowVisible          = user32.NewProc("IsWindowVisible")
)

const (
	gwlpWndProc = ^uintptr(3)  // -4
	gwlExStyle  = ^uintptr(19) // -20

	wsExToolWindow = 0x00000080
	wsExAppWindow  = 0x00040000

	wmActivate          = 0x0006
	wmWindowPosChanging = 0x0046
	wmExitSizeMove      = 0x0232

	swpNoSize       = 0x0001
	swpNoMove       = 0x0002
	swpNoZOrder     = 0x0004
	swpNoActivate   = 0x0010
	swpFrameChanged = 0x0020

	hwndTop       = 0
	hwndBottom    = 1
	hwndTopmost   = ^uintptr(0) // -1
	hwndNoTopmost = ^uintptr(1) // -2

	monitorDefaultToNearest = 2
	monitorDefaultToPrimary = 1
)

type rect struct{ Left, Top, Right, Bottom int32 }

type monitorInfo struct {
	CbSize  uint32
	Monitor rect
	Work    rect
	Flags   uint32
}

type windowPos struct {
	Hwnd            uintptr
	HwndInsertAfter uintptr
	X, Y, Cx, Cy    int32
	Flags           uint32
}

type nativeWindow struct {
	hwnd         uintptr
	pinned       atomic.Bool
	origProc     uintptr
	onMoved      func()
	onDeactivate func()
	procThunk    uintptr
}

func findOwnWindow(title string) uintptr {
	pid := uint32(os.Getpid())
	var found uintptr
	cb := syscall.NewCallback(func(hwnd, _ uintptr) uintptr {
		var wpid uint32
		procGetWindowThreadProcessId.Call(hwnd, uintptr(unsafe.Pointer(&wpid)))
		if wpid != pid {
			return 1
		}
		buf := make([]uint16, 256)
		n, _, _ := procGetWindowTextW.Call(hwnd, uintptr(unsafe.Pointer(&buf[0])), uintptr(len(buf)))
		if windows.UTF16ToString(buf[:n]) == title {
			found = hwnd
			return 0
		}
		return 1
	})
	procEnumWindows.Call(cb, 0)
	return found
}

func newNativeWindow(hwnd uintptr, onMoved, onDeactivate func()) *nativeWindow {
	w := &nativeWindow{hwnd: hwnd, onMoved: onMoved, onDeactivate: onDeactivate}

	// A tool window has no taskbar button and is skipped by Alt+Tab, like a desktop gadget
	ex, _, _ := procGetWindowLongPtrW.Call(hwnd, gwlExStyle)
	procSetWindowLongPtrW.Call(hwnd, gwlExStyle, (ex&^wsExAppWindow)|wsExToolWindow)
	procSetWindowPos.Call(hwnd, 0, 0, 0, 0, 0, swpNoMove|swpNoSize|swpNoZOrder|swpNoActivate|swpFrameChanged)

	w.procThunk = syscall.NewCallback(w.wndProc)
	w.origProc, _, _ = procSetWindowLongPtrW.Call(hwnd, gwlpWndProc, w.procThunk)
	return w
}

func (w *nativeWindow) wndProc(hwnd, msg, wparam, lparam uintptr) uintptr {
	switch msg {
	case wmWindowPosChanging:
		// Activating or clicking the widget would raise it above other windows; keep it under everything instead
		if w.pinned.Load() {
			wp := (*windowPos)(unsafe.Pointer(lparam))
			wp.HwndInsertAfter = hwndBottom
			wp.Flags &^= swpNoZOrder
		}
	case wmActivate:
		if wparam&0xFFFF == 0 && w.onDeactivate != nil {
			go w.onDeactivate()
		}
	case wmExitSizeMove:
		if w.onMoved != nil {
			go w.onMoved()
		}
	}
	r, _, _ := procCallWindowProcW.Call(w.origProc, hwnd, msg, wparam, lparam)
	return r
}

func (w *nativeWindow) setPinned(on bool) {
	w.pinned.Store(on)
	if on {
		procSetWindowPos.Call(w.hwnd, hwndBottom, 0, 0, 0, 0, swpNoMove|swpNoSize|swpNoActivate)
	} else {
		procSetWindowPos.Call(w.hwnd, hwndTop, 0, 0, 0, 0, swpNoMove|swpNoSize)
		procSetForegroundWindow.Call(w.hwnd)
	}
}

func (w *nativeWindow) setTopmost(on bool) {
	after := hwndNoTopmost
	if on {
		after = hwndTopmost
	}
	procSetWindowPos.Call(w.hwnd, after, 0, 0, 0, 0, swpNoMove|swpNoSize|swpNoActivate)
}

func (w *nativeWindow) rect() rect {
	var r rect
	procGetWindowRect.Call(w.hwnd, uintptr(unsafe.Pointer(&r)))
	return r
}

func (w *nativeWindow) visible() bool {
	r, _, _ := procIsWindowVisible.Call(w.hwnd)
	return r != 0
}

func (w *nativeWindow) scale(dip int) int32 {
	dpi, _, _ := procGetDpiForWindow.Call(w.hwnd)
	if dpi == 0 {
		dpi = 96
	}
	return int32(dip * int(dpi) / 96)
}

func workAreaFor(monitor uintptr) rect {
	mi := monitorInfo{CbSize: uint32(unsafe.Sizeof(monitorInfo{}))}
	procGetMonitorInfoW.Call(monitor, uintptr(unsafe.Pointer(&mi)))
	return mi.Work
}

func primaryWorkArea() rect {
	m, _, _ := procMonitorFromPoint.Call(0, monitorDefaultToPrimary)
	return workAreaFor(m)
}

// place sets the top-left (physical pixels) and size (DIPs), keeping the window inside its monitor's work area
func (w *nativeWindow) place(x, y int32, widthDIP, heightDIP int) {
	cx, cy := w.scale(widthDIP), w.scale(heightDIP)
	procSetWindowPos.Call(w.hwnd, 0, uintptr(x), uintptr(y), uintptr(cx), uintptr(cy), swpNoZOrder|swpNoActivate)
	m, _, _ := procMonitorFromWindow.Call(w.hwnd, monitorDefaultToNearest)
	wa := workAreaFor(m)
	cx, cy = w.scale(widthDIP), w.scale(heightDIP)
	x = max(wa.Left, min(x, wa.Right-cx))
	y = max(wa.Top, min(y, wa.Bottom-cy))
	procSetWindowPos.Call(w.hwnd, 0, uintptr(x), uintptr(y), uintptr(cx), uintptr(cy), swpNoZOrder|swpNoActivate)
}

const runKey = `Software\Microsoft\Windows\CurrentVersion\Run`

func launchAtLogin() bool {
	k, err := registry.OpenKey(registry.CURRENT_USER, runKey, registry.QUERY_VALUE)
	if err != nil {
		return false
	}
	defer k.Close()
	_, _, err = k.GetStringValue("WordBar")
	return err == nil
}

func setLaunchAtLogin(on bool) error {
	return setLaunchAtLoginPath(on, currentExe())
}

func setLaunchAtLoginPath(on bool, exe string) error {
	k, _, err := registry.CreateKey(registry.CURRENT_USER, runKey, registry.SET_VALUE)
	if err != nil {
		return err
	}
	defer k.Close()
	if !on {
		if err := k.DeleteValue("WordBar"); err != nil && err != registry.ErrNotExist {
			return err
		}
		return nil
	}
	return k.SetStringValue("WordBar", `"`+exe+`"`)
}

func openFolder(dir string) {
	_ = exec.Command("explorer", dir).Start()
}
