// Release helper: `keygen` creates the update signing key, `sign` writes latest.json for a release.
package main

import (
	"crypto/ed25519"
	"crypto/rand"
	"encoding/base64"
	"encoding/json"
	"flag"
	"fmt"
	"log"
	"os"
	"path/filepath"

	"wordbar/internal/update"
)

func defaultKeyPath() string {
	home, _ := os.UserHomeDir()
	return filepath.Join(home, ".config", "wordbar", "update_ed25519")
}

func main() {
	if len(os.Args) < 2 {
		log.Fatal("usage: release keygen | sign -version X -windows exe -mac zip -base-url URL -out latest.json")
	}
	switch os.Args[1] {
	case "keygen":
		keygen()
	case "sign":
		sign(os.Args[2:])
	default:
		log.Fatalf("unknown command %q", os.Args[1])
	}
}

func keygen() {
	path := defaultKeyPath()
	if _, err := os.Stat(path); err == nil {
		log.Fatalf("%s already exists; refusing to overwrite (old releases would stop verifying)", path)
	}
	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		log.Fatal(err)
	}
	if err := os.MkdirAll(filepath.Dir(path), 0o700); err != nil {
		log.Fatal(err)
	}
	if err := os.WriteFile(path, []byte(base64.StdEncoding.EncodeToString(priv.Seed())), 0o600); err != nil {
		log.Fatal(err)
	}
	fmt.Println(base64.StdEncoding.EncodeToString(pub))
}

func loadKey(path string) ed25519.PrivateKey {
	data, err := os.ReadFile(path)
	if err != nil {
		log.Fatalf("update key: %v (run `release keygen` first)", err)
	}
	seed, err := base64.StdEncoding.DecodeString(string(data))
	if err != nil || len(seed) != ed25519.SeedSize {
		log.Fatal("update key is corrupted")
	}
	return ed25519.NewKeyFromSeed(seed)
}

func sign(args []string) {
	fs := flag.NewFlagSet("sign", flag.ExitOnError)
	version := fs.String("version", "", "release version, e.g. 1.0.1")
	winPath := fs.String("windows", "", "path to WordBar.exe")
	macPath := fs.String("mac", "", "path to WordBar-mac.zip")
	baseURL := fs.String("base-url", "", "release download URL prefix")
	notes := fs.String("notes", "", "release notes")
	out := fs.String("out", "latest.json", "output manifest")
	keyPath := fs.String("key", defaultKeyPath(), "private key path")
	_ = fs.Parse(args)
	if *version == "" || *baseURL == "" {
		log.Fatal("-version and -base-url are required")
	}

	priv := loadKey(*keyPath)
	m := update.Manifest{Version: *version, Notes: *notes}
	var err error
	if *winPath != "" {
		if m.Windows, err = update.Sign(priv, "windows", *version, *winPath, *baseURL+"/"+filepath.Base(*winPath)); err != nil {
			log.Fatal(err)
		}
	}
	if *macPath != "" {
		if m.Mac, err = update.Sign(priv, "mac", *version, *macPath, *baseURL+"/"+filepath.Base(*macPath)); err != nil {
			log.Fatal(err)
		}
	}
	data, _ := json.MarshalIndent(m, "", "  ")
	if err := os.WriteFile(*out, data, 0o644); err != nil {
		log.Fatal(err)
	}
	fmt.Println("wrote", *out)
}
