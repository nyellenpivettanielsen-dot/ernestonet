package main

import (
	"bytes"
	"context"
	"encoding/json"
	"net"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"
	"time"
)

func TestRecomputeExpiryUsesThirtyDaysForNewGrant(t *testing.T) {
	approved := time.Date(2026, 12, 1, 12, 0, 0, 0, time.UTC)
	acct := account{Grants: []paymentGrant{{PaymentID: "new-payment", ApprovedAt: approved, DurationHours: 30 * 24}}}
	got, id := recomputeExpiry(acct)
	want := approved.Add(30 * 24 * time.Hour)
	if !got.Equal(want) || id != "new-payment" {
		t.Fatalf("recomputeExpiry() = %v, %q; want %v, %q", got, id, want, "new-payment")
	}
}

func TestRecomputeExpiryPreservesLegacyTwentyFourHourGrant(t *testing.T) {
	approved := time.Date(2026, 12, 1, 12, 0, 0, 0, time.UTC)
	acct := account{Grants: []paymentGrant{{PaymentID: "legacy-payment", ApprovedAt: approved}}}
	got, _ := recomputeExpiry(acct)
	if want := approved.Add(24 * time.Hour); !got.Equal(want) {
		t.Fatalf("legacy grant expiry = %v; want %v", got, want)
	}
}

func TestPlanPricePersists(t *testing.T) {
	path := filepath.Join(t.TempDir(), "state", "state.json")
	store, err := newFileStore(path)
	if err != nil { t.Fatal(err) }
	if err := store.setPriceCents(2750); err != nil { t.Fatal(err) }
	reopened, err := newFileStore(path)
	if err != nil { t.Fatal(err) }
	if got := reopened.getPriceCents(); got != 2750 {
		t.Fatalf("persisted price = %d; want 2750", got)
	}
	if err := reopened.setPriceCents(99); err == nil {
		t.Fatal("price below R$ 1,00 should be rejected")
	}
}

func TestAdminPlanPriceRequiresAuthenticationAndPersists(t *testing.T) {
	store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
	if err != nil { t.Fatal(err) }
	salt, hash, err := newAdminPasswordHash("Strong-Admin-Password-2026")
	if err != nil { t.Fatal(err) }
	_, cidr, err := net.ParseCIDR("127.0.0.1/32")
	if err != nil { t.Fatal(err) }
	a := &app{
		store: store,
		payments: &paymentClient{priceCents: 1500},
		adminUsername: "admin-root",
		adminPasswordSalt: salt,
		adminPasswordHash: hash,
		adminCIDRs: []*net.IPNet{cidr},
		adminLimiter: newRateLimiter(10, time.Minute),
	}
	handler := a.adminOnly(http.HandlerFunc(a.adminSetPlan))
	body := []byte(`{"price_cents":2750}`)
	unauth := httptest.NewRequest(http.MethodPost, "/admin/api/plan", bytes.NewReader(body))
	unauth.RemoteAddr = "127.0.0.1:12345"
	unauth.Host = "portal.test"
	unauth.Header.Set("Origin", "https://portal.test")
	unauthResult := httptest.NewRecorder()
	handler.ServeHTTP(unauthResult, unauth)
	if unauthResult.Code != http.StatusUnauthorized {
		t.Fatalf("unauthenticated request status = %d; want 401", unauthResult.Code)
	}

	auth := httptest.NewRequest(http.MethodPost, "/admin/api/plan", bytes.NewReader(body))
	auth.RemoteAddr = "127.0.0.1:12345"
	auth.Host = "portal.test"
	auth.Header.Set("Origin", "https://portal.test")
	auth.SetBasicAuth("admin-root", "Strong-Admin-Password-2026")
	result := httptest.NewRecorder()
	handler.ServeHTTP(result, auth)
	if result.Code != http.StatusOK {
		t.Fatalf("authenticated request status = %d, body=%s; want 200", result.Code, result.Body.String())
	}
	if got := store.getPriceCents(); got != 2750 { t.Fatalf("stored price = %d; want 2750", got) }
	if got := a.payments.currentPrice(); got != 2750 { t.Fatalf("live price = %d; want 2750", got) }
	var response map[string]any
	if err := json.Unmarshal(result.Body.Bytes(), &response); err != nil { t.Fatal(err) }
	if response["plan_duration_days"] != float64(30) { t.Fatalf("unexpected plan duration response: %v", response) }
}

func TestMercadoPagoUsesOrderPriceSnapshot(t *testing.T) {
	var received createPaymentBody
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost || r.URL.Path != "/v1/payments" { t.Fatalf("unexpected request %s %s", r.Method, r.URL.Path) }
		if err := json.NewDecoder(r.Body).Decode(&received); err != nil { t.Fatal(err) }
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"id":123,"status":"pending","external_reference":"order-1","transaction_amount":27.5,"currency_id":"BRL","point_of_interaction":{"transaction_data":{"qr_code":"pix-copy-paste"}}}`))
	}))
	defer server.Close()
	client := &paymentClient{token:"test-token",baseURL:server.URL,http:server.Client(),priceCents:1500}
	req := createPaymentRequest{Email:"cliente@example.com",CPF:"52998224725",priceCents:2750}
	created, err := client.create(context.Background(), req, "order-1", "test-token")
	if err != nil { t.Fatal(err) }
	if received.TransactionAmount != 27.5 { t.Fatalf("provider amount = %v; want 27.5", received.TransactionAmount) }
	if created.AmountCents != 2750 { t.Fatalf("order amount = %d; want 2750", created.AmountCents) }
	if received.Description != "Acesso ErnestoNet — 30 dias" { t.Fatalf("unexpected description: %q", received.Description) }
}


func TestFindByExternalReferenceUsesReservedOrderAmount(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Query().Get("external_reference") != "order-1" { t.Fatalf("unexpected search query: %s", r.URL.RawQuery) }
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"results":[{"id":123,"status":"pending","external_reference":"order-1","transaction_amount":27.5,"currency_id":"BRL"}]}`))
	}))
	defer server.Close()
	client := &paymentClient{baseURL:server.URL,http:server.Client()}
	found, ok, err := client.findByExternalReference(context.Background(), "order-1", "test-token", 2750)
	if err != nil { t.Fatal(err) }
	if !ok || found.AmountCents != 2750 { t.Fatalf("recovered order=%+v found=%v", found, ok) }
	_, ok, err = client.findByExternalReference(context.Background(), "order-1", "test-token", 3000)
	if err != nil { t.Fatal(err) }
	if ok { t.Fatal("recovery must reject provider amount that differs from reserved order amount") }
}
