package update

import (
	"crypto/ed25519"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"os"
	"strconv"
	"strings"
)

const ManifestURL = "https://github.com/cathwatch/WordBar/releases/latest/download/latest.json"

type Asset struct {
	URL       string `json:"url"`
	SHA256    string `json:"sha256"`
	Signature string `json:"signature"`
}

type Manifest struct {
	Version string `json:"version"`
	Notes   string `json:"notes,omitempty"`
	Windows *Asset `json:"windows,omitempty"`
	Mac     *Asset `json:"mac,omitempty"`
}

// Message is what gets signed: binding platform and version to the file hash
// stops an old signed build from being served as a "newer" one
func Message(platform, version, sha256hex string) []byte {
	return []byte("wordbar:" + platform + ":" + version + ":" + strings.ToLower(sha256hex))
}

func FileSHA256(path string) (string, error) {
	f, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer f.Close()
	h := sha256.New()
	if _, err := io.Copy(h, f); err != nil {
		return "", err
	}
	return hex.EncodeToString(h.Sum(nil)), nil
}

func Sign(priv ed25519.PrivateKey, platform, version, path, url string) (*Asset, error) {
	sum, err := FileSHA256(path)
	if err != nil {
		return nil, err
	}
	sig := ed25519.Sign(priv, Message(platform, version, sum))
	return &Asset{URL: url, SHA256: sum, Signature: base64.StdEncoding.EncodeToString(sig)}, nil
}

func Verify(pubB64, platform, version string, a *Asset, path string) error {
	pub, err := base64.StdEncoding.DecodeString(pubB64)
	if err != nil || len(pub) != ed25519.PublicKeySize {
		return errors.New("bad update public key")
	}
	sum, err := FileSHA256(path)
	if err != nil {
		return err
	}
	if !strings.EqualFold(sum, a.SHA256) {
		return fmt.Errorf("sha256 mismatch: got %s", sum)
	}
	sig, err := base64.StdEncoding.DecodeString(a.Signature)
	if err != nil || !ed25519.Verify(pub, Message(platform, version, sum), sig) {
		return errors.New("bad signature")
	}
	return nil
}

// Newer reports whether version a is greater than b ("1.10.0" > "1.9.3")
func Newer(a, b string) bool {
	pa, pb := parts(a), parts(b)
	for i := 0; i < max(len(pa), len(pb)); i++ {
		var x, y int
		if i < len(pa) {
			x = pa[i]
		}
		if i < len(pb) {
			y = pb[i]
		}
		if x != y {
			return x > y
		}
	}
	return false
}

func parts(v string) []int {
	var out []int
	for _, p := range strings.Split(strings.TrimPrefix(strings.TrimSpace(v), "v"), ".") {
		n, err := strconv.Atoi(p)
		if err != nil {
			return nil
		}
		out = append(out, n)
	}
	return out
}
