package main

import (
 "testing"
 "net/http/httptest"
 "strings"
)

func TestAdminPasswordHash(t *testing.T) {
	salt, hash, err := newAdminPasswordHash("Example-Master-Password-2026!")
	if err != nil { t.Fatal(err) }
	if len(salt) != 16 || len(hash) != 32 { t.Fatalf("unexpected verifier lengths: salt=%d hash=%d", len(salt), len(hash)) }
	if !verifyAdminPassword("Example-Master-Password-2026!", salt, hash) { t.Fatal("correct password rejected") }
	if verifyAdminPassword("wrong-password", salt, hash) { t.Fatal("incorrect password accepted") }
}

func TestAdminLoginAndPageRespectIPAllowlist(t *testing.T) {
 networks, err := parseAdminCIDRs("10.77.77.0/24")
 if err != nil { t.Fatal(err) }
 a := &app{adminCIDRs: networks}

 login := httptest.NewRequest("POST", "/admin/api/login", strings.NewReader("{}"))
 login.Header.Set("Origin", "https://portal.example")
 login.Host = "portal.example"
 login.RemoteAddr = "192.168.88.25:50000"
 loginResult := httptest.NewRecorder()
 a.adminLogin(loginResult, login)
 if loginResult.Code != 404 { t.Fatalf("login outside allowlist got %d, want 404", loginResult.Code) }

 page := httptest.NewRequest("GET", "/admin/login", nil)
 page.RemoteAddr = "192.168.88.25:50000"
 pageResult := httptest.NewRecorder()
 a.adminLoginPage(pageResult, page)
 if pageResult.Code != 404 { t.Fatalf("login page outside allowlist got %d, want 404", pageResult.Code) }

 allowed := httptest.NewRequest("GET", "/admin/login", nil)
 allowed.RemoteAddr = "10.77.77.2:50000"
 allowedResult := httptest.NewRecorder()
 a.adminLoginPage(allowedResult, allowed)
 if allowedResult.Code != 200 { t.Fatalf("login page inside allowlist got %d, want 200", allowedResult.Code) }
}
