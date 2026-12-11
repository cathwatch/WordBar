package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"os"
	"os/exec"
	"path/filepath"
	"strconv"
	"sync"
	"time"

	"wordbar/internal/update"
)

// Set at build time from ../VERSION via -ldflags
var version = "dev"

const updatePublicKey = "8pFDgHPp+XOSAxd2MXcvDKD5jk/XJUvOehaNx3qVrwM="

type updater struct {
	app    *App
	dir    string
	client *http.Client

	mu      sync.Mutex
	status  string
	running bool
	ready   string
	readyV  string
}

func newUpdater(a *App) *updater {
	return &updater{
		app:    a,
		dir:    filepath.Join(os.Getenv("LOCALAPPDATA"), "WordBar", "update"),
		client: &http.Client{Timeout: 5 * time.Minute},
	}
}

func (u *updater) Status() string {
	u.mu.Lock()
	defer u.mu.Unlock()
	return u.status
}

func (u *updater) setStatus(s string) {
	u.mu.Lock()
	u.status = s
	u.mu.Unlock()
	u.app.changed()
}

func (u *updater) start() {
	_ = os.RemoveAll(u.dir)
	go func() {
		time.Sleep(30 * time.Second)
		for {
			u.check()
			time.Sleep(6 * time.Hour)
		}
	}()
}

func (u *updater) check() {
	u.mu.Lock()
	if u.running || u.ready != "" {
		u.mu.Unlock()
		return
	}
	u.running = true
	u.mu.Unlock()
	defer func() {
		u.mu.Lock()
		u.running = false
		u.mu.Unlock()
	}()

	if version == "dev" {
		u.setStatus("збірка для розробки — оновлення вимкнені")
		return
	}
	u.setStatus("перевіряю оновлення…")
	path, newVersion, err := u.download()
	if err != nil {
		u.setStatus("не вдалося перевірити оновлення")
		return
	}
	if path == "" {
		u.setStatus("остання версія")
		return
	}
	u.mu.Lock()
	u.ready, u.readyV = path, newVersion
	u.mu.Unlock()
	u.setStatus(fmt.Sprintf("доступна версія %s", newVersion))
}

func (u *updater) readyVersion() string {
	u.mu.Lock()
	defer u.mu.Unlock()
	return u.readyV
}

func (u *updater) download() (path, newVersion string, err error) {
	req, _ := http.NewRequest(http.MethodGet, update.ManifestURL, nil)
	req.Header.Set("User-Agent", "WordBar/"+version)
	resp, err := u.client.Do(req)
	if err != nil {
		return "", "", err
	}
	defer resp.Body.Close()
	if resp.StatusCode == http.StatusNotFound {
		return "", "", nil
	}
	if resp.StatusCode != http.StatusOK {
		return "", "", fmt.Errorf("manifest: HTTP %d", resp.StatusCode)
	}
	var m update.Manifest
	if err := json.NewDecoder(io.LimitReader(resp.Body, 1<<20)).Decode(&m); err != nil {
		return "", "", err
	}
	if m.Windows == nil || !update.Newer(m.Version, version) {
		return "", "", nil
	}

	if err := os.MkdirAll(u.dir, 0o755); err != nil {
		return "", "", err
	}
	path = filepath.Join(u.dir, "WordBar-"+m.Version+".exe")
	part := path + ".part"
	dl, err := u.client.Get(m.Windows.URL)
	if err != nil {
		return "", "", err
	}
	defer dl.Body.Close()
	if dl.StatusCode != http.StatusOK {
		return "", "", fmt.Errorf("download: HTTP %d", dl.StatusCode)
	}
	f, err := os.Create(part)
	if err != nil {
		return "", "", err
	}
	_, err = io.Copy(f, io.LimitReader(dl.Body, 200<<20))
	if cerr := f.Close(); err == nil {
		err = cerr
	}
	if err == nil {
		err = update.Verify(updatePublicKey, "windows", m.Version, m.Windows, part)
	}
	if err == nil {
		err = os.Rename(part, path)
	}
	if err != nil {
		os.Remove(part)
		return "", "", err
	}
	return path, m.Version, nil
}

// install hands over to the downloaded exe; only ever called when the user clicks "update"
func (u *updater) install() error {
	u.mu.Lock()
	path := u.ready
	u.mu.Unlock()
	if path == "" {
		return errNoUpdater
	}
	cmd := exec.Command(path, "--wait-pid", strconv.Itoa(os.Getpid()), "--updated")
	if err := cmd.Start(); err != nil {
		u.mu.Lock()
		u.ready, u.readyV = "", ""
		u.mu.Unlock()
		u.setStatus("не вдалося встановити оновлення")
		return err
	}
	go u.app.Quit()
	return nil
}

var errNoUpdater = errors.New("оновлення недоступні")
