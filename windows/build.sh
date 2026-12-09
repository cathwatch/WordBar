#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

ARCH="${1:-amd64}"
mkdir -p build
go run ./cmd/icon build/appicon.png
go run github.com/tc-hib/go-winres@v0.3.3 simply \
    --icon build/appicon.png --manifest gui --arch "$ARCH" \
    --product-name WordBar --file-description WordBar \
    --product-version 1.0.0 --file-version 1.0.0 \
    --out rsrc

GOOS=windows GOARCH="$ARCH" CGO_ENABLED=0 \
    go build -tags desktop,production -trimpath -ldflags "-w -s -H windowsgui" -o build/WordBar.exe .
echo "Built windows/build/WordBar.exe ($ARCH)"
