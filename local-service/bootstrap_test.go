package main

import (
	"context"
	"encoding/pem"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"strings"
	"testing"
	"time"
)

func TestEnsureOwnerAccountCreatesFreeOwnerOnlyOnce(t *testing.T) {
	var putCount int
	server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		switch {
		case r.Method == http.MethodGet && r.URL.Path == "/ip/hotspot/user":
			_, _ = w.Write([]byte("[]"))
		case r.Method == http.MethodPut && r.URL.Path == "/ip/hotspot/user":
			putCount++
			_, _ = w.Write([]byte("{\".id\":\"*A1\"}"))
		default:
			http.Error(w, "unexpected route", http.StatusNotFound)
		}
	}))
	defer server.Close()
	cert := pem.EncodeToMemory(&pem.Block{Type:"CERTIFICATE", Bytes:server.Certificate().Raw})
	caPath := filepath.Join(t.TempDir(), "router-ca.pem")
	if err := os.WriteFile(caPath, cert, 0600); err != nil { t.Fatal(err) }
	router, err := newRouterOSClient(server.URL, "svc", "secret", caPath)
	if err != nil { t.Fatal(err) }
	vault, err := newPasswordVault("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=")
	if err != nil { t.Fatal(err) }
	store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
	if err != nil { t.Fatal(err) }
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	ownerPass := strings.Repeat("o", 16)
	if err := ensureOwnerAccount(ctx, router, vault, store, "55599990000", "ErnestoGM", ownerPass, "plano-30d"); err != nil { t.Fatal(err) }
	acct, ok := store.getAccount("55599990000")
	if !ok || acct.Username != "ernestogm" || acct.Role != "owner" || acct.Disabled || acct.RouterOSUserID != "*A1" { t.Fatalf("unexpected owner bootstrap: %+v", acct) }
	password, err := vault.open(acct.PasswordCipher)
	if err != nil || password != ownerPass { t.Fatal("owner password was not stored encrypted and recoverable for RouterOS") }
	if err := ensureOwnerAccount(ctx, router, vault, store, "55599990000", "ernestogm", strings.Repeat("z", 16), "plano-30d"); err != nil { t.Fatal(err) }
	again, _ := store.getAccount("55599990000")
	password, err = vault.open(again.PasswordCipher)
	if err != nil || password != ownerPass || putCount != 1 { t.Fatal("owner bootstrap must be idempotent and must never reset the password") }
}

func TestEnsureTestAccountIsDisabledPayingCustomerAndCannotBePromoted(t *testing.T) {
	vault, err := newPasswordVault("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=")
	if err != nil { t.Fatal(err) }
	store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
	if err != nil { t.Fatal(err) }
	testPass := strings.Repeat("t", 16)
	if err := ensureTestAccount(vault, store, "ErnestoTeste", "55599990001", "teste@example.com", testPass, "55599990000"); err != nil { t.Fatal(err) }
	acct, ok := store.getAccount("55599990001")
	if !ok || acct.Username != "ernestoteste" || acct.Role != "customer" || !acct.Disabled || !acct.ExpiresAt.IsZero() || !acct.ProtectedFromPromotion { t.Fatalf("test account must have no entitlement and require payment: %+v", acct) }
	if _, err := store.promoteAccount(acct.Phone, "55599990000", "*A1"); err == nil { t.Fatal("paying test account must not be promotable") }
	cipher := acct.PasswordCipher
	if err := ensureTestAccount(vault, store, "ErnestoTeste", "55599990001", "teste@example.com", strings.Repeat("n", 16), "55599990000"); err != nil { t.Fatal(err) }
	again, _ := store.getAccount(acct.Phone)
	if again.PasswordCipher != cipher { t.Fatal("repeated bootstrap must not overwrite test account password") }
}

func TestEnsureTestAccountRejectsOwnerPhoneAndInvalidContact(t *testing.T) {
	vault, err := newPasswordVault("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=")
	if err != nil { t.Fatal(err) }
	store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
	if err != nil { t.Fatal(err) }
	pass := strings.Repeat("t", 16)
	if err := ensureTestAccount(vault, store, "ErnestoTeste", "55599990000", "teste@example.com", pass, "55599990000"); err == nil {
		t.Fatal("test account cannot share owner phone")
	}
	if err := ensureTestAccount(vault, store, "ErnestoTeste", "55599990001", "not-an-email", pass, "55599990000"); err == nil {
		t.Fatal("invalid test email must be rejected")
	}
}
