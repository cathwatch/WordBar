package main

import (
	"embed"
	"log"
	"os"
	"path/filepath"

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
	if len(os.Args) > 1 && os.Args[1] == "--uninstall" {
		uninstall(dataDir)
		return
	}
	if selfInstall() {
		return
	}
	app, err := NewApp(dataDir)
	if err != nil {
		log.Fatal(err)
	}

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
