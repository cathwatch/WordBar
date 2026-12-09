package main

import (
	"image/png"
	"log"
	"os"

	"wordbar/internal/icon"
)

func main() {
	if len(os.Args) != 2 {
		log.Fatal("usage: icon <out.png>")
	}
	f, err := os.Create(os.Args[1])
	if err != nil {
		log.Fatal(err)
	}
	defer f.Close()
	if err := png.Encode(f, icon.Draw(256, false)); err != nil {
		log.Fatal(err)
	}
}
