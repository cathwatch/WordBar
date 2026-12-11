package main

import (
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	goruntime "runtime"
	"strings"
	"syscall"
	"time"
	"unsafe"

	"github.com/go-ole/go-ole"
	"github.com/go-ole/go-ole/oleutil"
	"golang.org/x/sys/windows"
	"golang.org/x/sys/windows/registry"
)

const (
	uninstallKey = `Software\Microsoft\Windows\CurrentVersion\Uninstall\WordBar`
)

var procMessageBoxW = user32.NewProc("MessageBoxW")

func installDir() string {
	return filepath.Join(os.Getenv("LOCALAPPDATA"), "Programs", "WordBar")
}

func installedExe() string { return filepath.Join(installDir(), "WordBar.exe") }

func startMenuShortcut() string {
	return filepath.Join(os.Getenv("APPDATA"), `Microsoft\Windows\Start Menu\Programs\WordBar.lnk`)
}

func currentExe() string {
	exe, err := os.Executable()
	if err != nil {
		return ""
	}
	if r, err := filepath.EvalSymlinks(exe); err == nil {
		exe = r
	}
	return filepath.Clean(exe)
}

// unblock drops the "downloaded from the internet" mark, which makes Windows ask
// "the publisher could not be verified" on every launch, autostart included
func unblock(path string) {
	_ = os.Remove(path + ":Zone.Identifier")
}

// selfInstall copies the exe to %LOCALAPPDATA%\Programs\WordBar, registers it like a normal app
// and relaunches from there. Returns true when this process should exit.
func selfInstall(extraArgs ...string) bool {
	exe := currentExe()
	target := installedExe()
	if exe == "" || strings.EqualFold(exe, target) {
		unblock(exe)
		return false
	}
	if err := os.MkdirAll(installDir(), 0o755); err != nil {
		return false
	}
	_, statErr := os.Stat(target)
	firstInstall := os.IsNotExist(statErr)
	if err := copyExe(exe, target); err != nil {
		// Updating over a running copy: the exe is locked until that process exits
		killOtherInstances()
		time.Sleep(700 * time.Millisecond)
		if err := copyExe(exe, target); err != nil {
			message("WordBar", tr("Не вдалося встановити WordBar: %s\nПрограма запуститься без встановлення.", err.Error()))
			return false
		}
	}
	_ = createShortcut(startMenuShortcut(), target)
	_ = registerUninstall(target)
	// On update keep the user's autostart choice, just repoint it at the installed copy
	if firstInstall || launchAtLogin() {
		_ = setLaunchAtLoginPath(true, target)
	}
	if err := exec.Command(target, extraArgs...).Start(); err != nil {
		return false
	}
	return true
}

// copyExe copies only the main data stream, so the Zone.Identifier mark doesn't come along
func copyExe(src, dst string) error {
	in, err := os.Open(src)
	if err != nil {
		return err
	}
	defer in.Close()
	tmp := dst + ".new"
	out, err := os.Create(tmp)
	if err != nil {
		return err
	}
	if _, err := io.Copy(out, in); err != nil {
		out.Close()
		os.Remove(tmp)
		return err
	}
	if err := out.Close(); err != nil {
		os.Remove(tmp)
		return err
	}
	if err := os.Rename(tmp, dst); err != nil {
		os.Remove(tmp)
		return err
	}
	return nil
}

func hiddenCommand(name string, args ...string) *exec.Cmd {
	cmd := exec.Command(name, args...)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000} // CREATE_NO_WINDOW
	return cmd
}

func killOtherInstances() {
	_ = hiddenCommand("taskkill", "/F", "/IM", "WordBar.exe", "/FI", fmt.Sprintf("PID ne %d", os.Getpid())).Run()
}

func createShortcut(lnk, target string) error {
	goruntime.LockOSThread()
	defer goruntime.UnlockOSThread()
	if err := ole.CoInitializeEx(0, ole.COINIT_APARTMENTTHREADED); err != nil {
		return err
	}
	defer ole.CoUninitialize()
	unknown, err := oleutil.CreateObject("WScript.Shell")
	if err != nil {
		return err
	}
	defer unknown.Release()
	shell, err := unknown.QueryInterface(ole.IID_IDispatch)
	if err != nil {
		return err
	}
	defer shell.Release()
	v, err := oleutil.CallMethod(shell, "CreateShortcut", lnk)
	if err != nil {
		return err
	}
	sc := v.ToIDispatch()
	defer sc.Release()
	for prop, val := range map[string]string{
		"TargetPath":       target,
		"WorkingDirectory": filepath.Dir(target),
		"Description":      tr("WordBar — словник і тренування слів"),
		"IconLocation":     target + ",0",
	} {
		if _, err := oleutil.PutProperty(sc, prop, val); err != nil {
			return err
		}
	}
	_, err = oleutil.CallMethod(sc, "Save")
	return err
}

// registerUninstall makes WordBar show up in Settings → Apps with a working "Uninstall" button
func registerUninstall(target string) error {
	k, _, err := registry.CreateKey(registry.CURRENT_USER, uninstallKey, registry.SET_VALUE)
	if err != nil {
		return err
	}
	defer k.Close()
	size := uint32(0)
	if fi, err := os.Stat(target); err == nil {
		size = uint32(fi.Size() / 1024)
	}
	for name, val := range map[string]string{
		"DisplayName":     "WordBar",
		"DisplayIcon":     target,
		"DisplayVersion":  version,
		"Publisher":       "WordBar",
		"InstallLocation": filepath.Dir(target),
		"UninstallString": `"` + target + `" --uninstall`,
	} {
		if err := k.SetStringValue(name, val); err != nil {
			return err
		}
	}
	_ = k.SetDWordValue("NoModify", 1)
	_ = k.SetDWordValue("NoRepair", 1)
	_ = k.SetDWordValue("EstimatedSize", size)
	return nil
}

// uninstall removes the program but keeps the words in %APPDATA%\WordBar
func uninstall(dataDir string) {
	killOtherInstances()
	_ = setLaunchAtLoginPath(false, "")
	_ = os.Remove(startMenuShortcut())
	_ = registry.DeleteKey(registry.CURRENT_USER, uninstallKey)
	// A running exe can't delete itself, so let cmd do it once we've exited
	_ = hiddenCommand("cmd", "/C", "ping 127.0.0.1 -n 3 >nul & rmdir /S /Q \""+installDir()+"\"").Start()
	message("WordBar", tr("WordBar видалено.\nТвої слова залишились у %s — якщо встановиш знову, вони підтягнуться.", dataDir))
}

// waitForExit lets an update replace the exe only after the old process is gone
func waitForExit(pid int) {
	h, err := windows.OpenProcess(windows.SYNCHRONIZE, false, uint32(pid))
	if err != nil {
		return
	}
	defer windows.CloseHandle(h)
	_, _ = windows.WaitForSingleObject(h, 15000)
}

func message(title, text string) {
	t, _ := syscall.UTF16PtrFromString(title)
	m, _ := syscall.UTF16PtrFromString(text)
	procMessageBoxW.Call(0, uintptr(unsafe.Pointer(m)), uintptr(unsafe.Pointer(t)), 0x40) // MB_ICONINFORMATION
}
