package main

import (
	"crypto/tls"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestAdminAuthenticatedRequiresSameOriginForMutations(t *testing.T) {
	app := &app{origin: "https://portal.example"}
	handler := app.adminAuthenticated(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusNoContent)
	}))

	methods := []string{http.MethodPost, http.MethodPut, http.MethodPatch, http.MethodDelete}
	for _, method := range methods {
		t.Run(method, func(t *testing.T) {
			cases := []struct {
				name       string
				origin     string
				wantStatus int
			}{
				{name: "missing origin", origin: "", wantStatus: http.StatusForbidden},
				{name: "foreign origin", origin: "https://attacker.example", wantStatus: http.StatusForbidden},
				// A same-origin request passes the CSRF check and then reaches
				// normal authentication (401 here because no session cookie is set).
				{name: "same origin", origin: "https://portal.example", wantStatus: http.StatusUnauthorized},
				{name: "same origin host but not configured application origin", origin: "https://other.example", wantStatus: http.StatusForbidden},
			}
			for _, tc := range cases {
				t.Run(tc.name, func(t *testing.T) {
					req := httptest.NewRequest(method, "https://portal.example/admin/api/test", nil)
					req.TLS = &tls.ConnectionState{}
					req.RemoteAddr = "192.0.2.10:12345"
					if tc.origin != "" {
						req.Header.Set("Origin", tc.origin)
					}
					rec := httptest.NewRecorder()
					handler.ServeHTTP(rec, req)
					if rec.Code != tc.wantStatus {
						t.Fatalf("status=%d want=%d body=%s", rec.Code, tc.wantStatus, rec.Body.String())
					}
				})
			}
		})
	}
}

func TestAdminAuthenticatedDoesNotRequireOriginForReadOnlyRequests(t *testing.T) {
	app := &app{origin: "https://portal.example"}
	handler := app.adminAuthenticated(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusNoContent)
	}))
	req := httptest.NewRequest(http.MethodGet, "https://portal.example/admin/api/me", nil)
	req.TLS = &tls.ConnectionState{}
	req.RemoteAddr = "192.0.2.10:12345"
	rec := httptest.NewRecorder()
	handler.ServeHTTP(rec, req)
	if rec.Code != http.StatusUnauthorized {
		t.Fatalf("GET without Origin should reach authentication: status=%d body=%s", rec.Code, rec.Body.String())
	}
}
