package main

import (
	_ "embed"
	"net/http"
)

//go:embed setup.html
var setupHTML []byte

// setupPage serves the authenticated provider configuration assistant.
// The first iteration is deliberately planning-only: it does not write to
// RouterOS or persist credentials. Applying a reviewed plan will be added
// only after typed RouterOS operations, backup verification and rollback exist.
func (a *app) setupPage(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "text/html; charset=utf-8")
	w.Header().Set("Cache-Control", "no-store")
	w.Header().Set("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; connect-src 'self'; base-uri 'none'; form-action 'self'; frame-ancestors 'none'")
	w.Header().Set("X-Frame-Options", "DENY")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	w.Header().Set("Referrer-Policy", "no-referrer")
	_, _ = w.Write(setupHTML)
}
