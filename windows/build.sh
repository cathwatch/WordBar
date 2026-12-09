#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

ARCH="${1:-amd64}"
VERSION="$(tr -d '[:space:]' < ../VERSION)"
mkdir -p build
go run ./cmd/icon build/appicon.png
go run github.com/tc-hib/go-winres@v0.3.3 simply \
    --icon build/appicon.png --manifest gui --arch "$ARCH" \
    --product-name WordBar --file-description WordBar \
    --product-version "$VERSION" --file-version "$VERSION" \
    --out rsrc

GOOS=windows GOARCH="$ARCH" CGO_ENABLED=0 \
    go build -tags desktop,production -trimpath \
    -ldflags "-w -s -H windowsgui -X main.version=$VERSION" -o build/WordBar.exe .
echo "Built windows/build/WordBar.exe $VERSION ($ARCH)"
