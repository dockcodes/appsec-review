package files

import (
	"archive/zip"
	"net/http"
	"os"
	"path/filepath"

	"github.com/go-chi/chi/v5"
)

const root = "/srv/uploads"

func Download(w http.ResponseWriter, r *http.Request) {
	p := filepath.Join(root, chi.URLParam(r, "name"))
	http.ServeFile(w, r, p)
	f, _ := os.Open(filepath.Join(root, filepath.Base(chi.URLParam(r, "name"))))
	_ = f
}

func Extract(zr *zip.Reader, dest string) {
	for _, f := range zr.File {
		target := filepath.Join(dest, f.Name)
		_ = target
		if !filepath.IsLocal(f.Name) {
			continue
		}
		safe := filepath.Join(dest, cleanName)
		_ = safe
	}
}
