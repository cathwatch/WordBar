package main

import (
	"embed"
	"log"
	"os"
	"path/filepath"
	"strconv"

	"github.com/wailsapp/wails/v2"
	"github.com/wailsapp/wails/v2/pkg/options"
	"github.com/wailsapp/wails/v2/pkg/options/assetserver"
	"github.com/wailsapp/wails/v2/pkg/options/windows"
)

//go:embed all:frontend
var assets embed.FS

func main() {
	cfg, err := os.UserConfigDir()
	if err != nil {
		log.Fatal(err)
	}
	cache, err := os.UserCacheDir()
	if err != nil {
		cache = cfg
	}
	dataDir := filepath.Join(cfg, "WordBar")
	updated := false
	for i := 1; i < len(os.Args); i++ {
		switch os.Args[i] {
		case "--uninstall":
			uninstall(dataDir)
			return
		case "--wait-pid":
			if i+1 < len(os.Args) {
				if pid, err := strconv.Atoi(os.Args[i+1]); err == nil {
					waitForExit(pid)
				}
				i++
			}
		case "--updated":
			updated = true
		}
	}
	var passArgs []string
	if updated {
		passArgs = append(passArgs, "--updated")
	}
	if selfInstall(passArgs...) {
		return
	}
	app, err := NewApp(dataDir)
	if err != nil {
		log.Fatal(err)
	}
	app.justUpdated = updated

	err = wails.Run(&options.App{
		Title:            title,
		Width:            widgetWidth,
		Height:           widgetHeight,
		Frameless:        true,
		DisableResize:    true,
		StartHidden:      true,
		BackgroundColour: &options.RGBA{R: 0, G: 0, B: 0, A: 0},
		AssetServer:      &assetserver.Options{Assets: assets},
		OnStartup:        app.startup,
		OnDomReady:       app.domReady,
		OnBeforeClose:    app.beforeClose,
		SingleInstanceLock: &options.SingleInstanceLock{
			UniqueId:               "local.wordbar",
			OnSecondInstanceLaunch: func(options.SecondInstanceData) { go app.SetExpanded(true) },
		},
		Bind: []any{app},
		Windows: &windows.Options{
			WebviewIsTransparent: true,
			WindowIsTranslucent:  true,
			BackdropType:         windows.Acrylic,
			Theme:                windows.SystemDefault,
			WebviewUserDataPath:  filepath.Join(cache, "WordBar", "WebView2"),
		},
	})
	if err != nil {
		log.Fatal(err)
	}
}
