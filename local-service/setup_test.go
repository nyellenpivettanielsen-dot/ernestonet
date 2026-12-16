package main

import (
	"net/http/httptest"
	"strings"
	"testing"
)

func TestSetupPageServesPlanningOnlyWizard(t *testing.T) {
	app := &app{}
	req := httptest.NewRequest("GET", "/admin/setup", nil)
	rec := httptest.NewRecorder()
	app.setupPage(rec, req)

	if rec.Code != 200 {
		t.Fatalf("setup page status = %d, want 200", rec.Code)
	}
	if got := rec.Header().Get("Cache-Control"); got != "no-store" {
		t.Fatalf("Cache-Control = %q, want no-store", got)
	}
	body := rec.Body.String()
	for _, required := range []string{
		"ErnestoNet Setup",
		"Identidade do provedor",
		"Internet, rede local e Wi-Fi",
		"Planos e regras comerciais",
		"Proprietário e acesso administrativo",
		"Pagamentos e conectividade",
		"PLANEJAMENTO",
		"apply_changes",
	} {
		if !strings.Contains(body, required) {
			t.Errorf("setup page missing %q", required)
		}
	}
	if strings.Contains(body, "2512pcxm") {
		t.Fatal("a user password must never be embedded in the setup page")
	}
}
