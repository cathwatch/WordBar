package icon

import (
	"bytes"
	"encoding/binary"
	"image"
	"image/color"
	"math"
)

var (
	accent = color.NRGBA{0x3B, 0x82, 0xF6, 0xFF}
	white  = color.NRGBA{0xFF, 0xFF, 0xFF, 0xFF}
	badge  = color.NRGBA{0xEF, 0x44, 0x44, 0xFF}
)

// Draw renders a closed book on a rounded square, with an optional red "due" dot.
// Shapes are computed analytically with 4x4 supersampling so the icon stays crisp at tray sizes.
func Draw(size int, dot bool) *image.NRGBA {
	img := image.NewNRGBA(image.Rect(0, 0, size, size))
	s := float64(size)
	const ss = 4
	for y := 0; y < size; y++ {
		for x := 0; x < size; x++ {
			var r, g, b, a float64
			for sy := 0; sy < ss; sy++ {
				for sx := 0; sx < ss; sx++ {
					u := (float64(x) + (float64(sx)+0.5)/ss) / s
					v := (float64(y) + (float64(sy)+0.5)/ss) / s
					c, ok := sample(u, v, dot)
					if ok {
						r += float64(c.R)
						g += float64(c.G)
						b += float64(c.B)
						a++
					}
				}
			}
			if a > 0 {
				img.SetNRGBA(x, y, color.NRGBA{uint8(r / a), uint8(g / a), uint8(b / a), uint8(a / ss / ss * 255)})
			}
		}
	}
	return img
}

func roundedRect(u, v, x0, y0, x1, y1, rad float64) bool {
	if u < x0 || u > x1 || v < y0 || v > y1 {
		return false
	}
	cx := math.Max(x0+rad, math.Min(u, x1-rad))
	cy := math.Max(y0+rad, math.Min(v, y1-rad))
	return (u-cx)*(u-cx)+(v-cy)*(v-cy) <= rad*rad
}

func sample(u, v float64, dot bool) (color.NRGBA, bool) {
	if dot && (u-0.80)*(u-0.80)+(v-0.20)*(v-0.20) <= 0.19*0.19 {
		return badge, true
	}
	if !roundedRect(u, v, 0.04, 0.04, 0.96, 0.96, 0.22) {
		return color.NRGBA{}, false
	}
	if roundedRect(u, v, 0.27, 0.20, 0.73, 0.80, 0.06) {
		if u > 0.34 && u < 0.39 && v > 0.24 && v < 0.76 {
			return accent, true
		}
		if u > 0.46 && u < 0.66 && v > 0.33 && v < 0.38 {
			return accent, true
		}
		return white, true
	}
	return accent, true
}

// ICO encodes the images as 32-bit BMP-based .ico entries, which LoadImage accepts on every Windows version
func ICO(imgs ...*image.NRGBA) []byte {
	le := binary.LittleEndian
	var dibs [][]byte
	for _, img := range imgs {
		w, h := img.Bounds().Dx(), img.Bounds().Dy()
		maskStride := ((w + 31) / 32) * 4
		dib := new(bytes.Buffer)
		_ = binary.Write(dib, le, struct {
			Size                   uint32
			Width, Height          int32
			Planes, BitCount       uint16
			Compression, SizeImage uint32
			XPels, YPels           int32
			ClrUsed, ClrImportant  uint32
		}{40, int32(w), int32(h * 2), 1, 32, 0, uint32(w*h*4 + maskStride*h), 0, 0, 0, 0})
		for y := h - 1; y >= 0; y-- {
			for x := 0; x < w; x++ {
				c := img.NRGBAAt(x, y)
				dib.Write([]byte{c.B, c.G, c.R, c.A})
			}
		}
		dib.Write(make([]byte, maskStride*h))
		dibs = append(dibs, dib.Bytes())
	}

	out := new(bytes.Buffer)
	_ = binary.Write(out, le, []uint16{0, 1, uint16(len(imgs))})
	offset := 6 + 16*len(imgs)
	for i, img := range imgs {
		w, h := img.Bounds().Dx(), img.Bounds().Dy()
		out.Write([]byte{byte(w % 256), byte(h % 256), 0, 0})
		_ = binary.Write(out, le, []uint16{1, 32})
		_ = binary.Write(out, le, []uint32{uint32(len(dibs[i])), uint32(offset)})
		offset += len(dibs[i])
	}
	for _, d := range dibs {
		out.Write(d)
	}
	return out.Bytes()
}

// TrayICO bundles the sizes Windows picks from for the notification area at common DPI scales
func TrayICO(dot bool) []byte {
	var imgs []*image.NRGBA
	for _, s := range []int{16, 20, 24, 32, 40, 48, 64} {
		imgs = append(imgs, Draw(s, dot))
	}
	return ICO(imgs...)
}
