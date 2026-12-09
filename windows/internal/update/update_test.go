package update

import (
	"crypto/ed25519"
	"encoding/base64"
	"os"
	"path/filepath"
	"testing"
)

func TestNewer(t *testing.T) {
	cases := []struct {
		a, b string
		want bool
	}{
		{"1.0.1", "1.0.0", true},
		{"1.10.0", "1.9.3", true},
		{"1.0", "1.0.0", false},
		{"1.0.0", "1.0.0", false},
		{"0.9.9", "1.0.0", false},
		{"v2.0.0", "1.9.9", true},
		{"garbage", "1.0.0", false},
	}
	for _, c := range cases {
		if got := Newer(c.a, c.b); got != c.want {
			t.Errorf("Newer(%q, %q) = %v", c.a, c.b, got)
		}
	}
}

func TestSignVerify(t *testing.T) {
	pub, priv, _ := ed25519.GenerateKey(nil)
	pubB64 := base64.StdEncoding.EncodeToString(pub)
	path := filepath.Join(t.TempDir(), "WordBar.exe")
	os.WriteFile(path, []byte("binary"), 0o644)

	a, err := Sign(priv, "windows", "1.2.0", path, "https://example/WordBar.exe")
	if err != nil {
		t.Fatal(err)
	}
	if err := Verify(pubB64, "windows", "1.2.0", a, path); err != nil {
		t.Fatalf("valid update rejected: %v", err)
	}
	if Verify(pubB64, "windows", "1.3.0", a, path) == nil {
		t.Error("signature must be bound to the version")
	}
	if Verify(pubB64, "mac", "1.2.0", a, path) == nil {
		t.Error("signature must be bound to the platform")
	}
	os.WriteFile(path, []byte("tampered"), 0o644)
	if Verify(pubB64, "windows", "1.2.0", a, path) == nil {
		t.Error("tampered file accepted")
	}
}
