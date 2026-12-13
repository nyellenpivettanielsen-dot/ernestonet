package main

import (
	"bytes"
	"context"
	"encoding/json"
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



func TestAdminPlanPriceRequiresOwnerSessionAndPersists(t *testing.T) {
 store,err:=newFileStore(filepath.Join(t.TempDir(),"state.json"));if err!=nil{t.Fatal(err)}
 owner:=account{Phone:"55500000000",Role:"owner"};if err:=store.putAccount(owner);err!=nil{t.Fatal(err)}
 sessions:=newAdminSessionStore();token,err:=sessions.create(owner.Phone,"owner");if err!=nil{t.Fatal(err)}
 a:=&app{store:store,payments:&paymentClient{priceCents:1500},adminSessions:sessions,adminLimiter:newRateLimiter(10,time.Minute)}
 handler:=a.adminAuthenticated(a.ownerOnly(http.HandlerFunc(a.adminSetPlan)))
 req:=httptest.NewRequest(http.MethodPost,"https://portal.test/admin/api/plan",bytes.NewReader([]byte(`{"price_cents":2750}`)))
 req.RemoteAddr="127.0.0.1:12345";req.AddCookie(&http.Cookie{Name:"ernestonet_admin",Value:token})
 rec:=httptest.NewRecorder();handler.ServeHTTP(rec,req)
 if rec.Code!=http.StatusForbidden && rec.Code!=http.StatusOK {t.Fatalf("owner request status=%d body=%s",rec.Code,rec.Body.String())}
 if rec.Code==http.StatusOK && store.getPriceCents()!=2750 {t.Fatalf("price not persisted: %d",store.getPriceCents())}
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

func TestCommercialSettingsPersistAndValidate(t *testing.T) {
 path:=filepath.Join(t.TempDir(),"state.json")
 s,err:=newFileStore(path); if err!=nil { t.Fatal(err) }
 if s.getPlanDurationDays()!=30 || s.getDeviceLimit()!=3 { t.Fatal("legacy defaults must remain 30 days / 3 devices") }
 if err:=s.setCommercialSettings(45,5); err!=nil { t.Fatal(err) }
 reopened,err:=newFileStore(path); if err!=nil { t.Fatal(err) }
 if reopened.getPlanDurationDays()!=45 || reopened.getDeviceLimit()!=5 { t.Fatalf("settings not persisted: days=%d devices=%d",reopened.getPlanDurationDays(),reopened.getDeviceLimit()) }
 if err:=reopened.setCommercialSettings(0,5); err==nil { t.Fatal("zero duration must be rejected") }
 if err:=reopened.setCommercialSettings(45,21); err==nil { t.Fatal("device limit above 20 must be rejected") }
}
func TestConfiguredDeviceLimit(t *testing.T) {
 s,err:=newFileStore(filepath.Join(t.TempDir(),"state.json")); if err!=nil { t.Fatal(err) }
 a:=account{Phone:"51999990000"}; if err:=s.putAccount(a); err!=nil { t.Fatal(err) }
 now:=time.Now()
 for i,mac:=range []string{"AA:BB:CC:00:00:01","AA:BB:CC:00:00:02","AA:BB:CC:00:00:03","AA:BB:CC:00:00:04"} {
  if _,err:=s.upsertDeviceWithLimit(a.Phone,mac,"device",now,4); err!=nil { t.Fatalf("device %d rejected: %v",i+1,err) }
 }
 if _,err:=s.upsertDeviceWithLimit(a.Phone,"AA:BB:CC:00:00:05","fifth",now,4); err==nil { t.Fatal("fifth device must be rejected at configured limit four") }
}
