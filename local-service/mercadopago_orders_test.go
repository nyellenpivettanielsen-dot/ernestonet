package main

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestCreateMPOrderUsesCheckoutOrdersAPI(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodPost || r.URL.Path != "/v1/orders" {
			t.Fatalf("unexpected request %s %s", r.Method, r.URL.Path)
		}
		if r.Header.Get("Authorization") != "Bearer test-token" {
			t.Fatal("missing bearer token")
		}
		if r.Header.Get("X-Idempotency-Key") != "public-order-reference" {
			t.Fatal("missing stable idempotency key")
		}
		var body map[string]any
		if err := json.NewDecoder(r.Body).Decode(&body); err != nil {
			t.Fatal(err)
		}
		if body["type"] != "online" || body["processing_mode"] != "automatic" || body["external_reference"] != "public-order-reference" || body["total_amount"] != "15.00" {
			t.Fatalf("unexpected Orders API payload: %#v", body)
		}
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{
			"id":"ORD01TESTORDER",
			"status":"action_required",
			"external_reference":"public-order-reference",
			"total_amount":"15.00",
			"country_code":"BRA",
			"transactions":{"payments":[{"status":"action_required","payment_method":{"id":"pix","type":"bank_transfer","qr_code":"000201PIX","qr_code_base64":"aW1hZ2U=","ticket_url":"https://example.invalid/pix"}}]}
		}`))
	}))
	defer server.Close()

	client := &paymentClient{baseURL: server.URL, http: server.Client()}
	req := createPaymentRequest{priceCents: 1500, Name: "Cliente", Email: "cliente@example.com", Phone: "5551999999999", CPF: "12345678909"}
	got, err := client.createMPOrder(context.Background(), req, "public-order-reference", "test-token")
	if err != nil {
		t.Fatal(err)
	}
	if got.ProviderID != "ORD01TESTORDER" || got.Provider != "mercadopago" || got.Status != "pending" || got.QRCode != "000201PIX" || got.QRCodeBase64 != "aW1hZ2U=" {
		t.Fatalf("unexpected local order: %#v", got)
	}
}

func TestStatusMPOrderRequiresIdentityAndFullPaidAmount(t *testing.T) {
	payload := `{"id":"ORD01TESTORDER","status":"processed","external_reference":"local-ref","total_amount":"15.00","total_paid_amount":"15.00","country_code":"BRA","last_updated_date":"2026-12-13T12:00:00Z"}`
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/v1/orders/ORD01TESTORDER" {
			t.Fatalf("unexpected path %s", r.URL.Path)
		}
		_, _ = w.Write([]byte(payload))
	}))
	defer server.Close()
	client := &paymentClient{baseURL: server.URL, http: server.Client()}
	status, _, err := client.statusMPOrder(context.Background(), "ORD01TESTORDER", "token", "local-ref", 1500)
	if err != nil || status != "approved" {
		t.Fatalf("expected approved order, got status=%q err=%v", status, err)
	}
	payload = strings.Replace(payload, `"external_reference":"local-ref"`, `"external_reference":"other-ref"`, 1)
	if _, _, err := client.statusMPOrder(context.Background(), "ORD01TESTORDER", "token", "local-ref", 1500); err == nil {
		t.Fatal("mismatched external reference was accepted")
	}
	payload = strings.Replace(payload, `"external_reference":"other-ref"`, `"external_reference":"local-ref"`, 1)
	payload = strings.Replace(payload, `"total_paid_amount":"15.00"`, `"total_paid_amount":"1.00"`, 1)
	if _, _, err := client.statusMPOrder(context.Background(), "ORD01TESTORDER", "token", "local-ref", 1500); err == nil {
		t.Fatal("underpaid processed order was accepted")
	}
}

func TestFindMPOrderByExternalReference(t *testing.T) {
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/v1/orders" || r.URL.Query().Get("external_reference") != "local-ref" || r.URL.Query().Get("begin_date") == "" || r.URL.Query().Get("end_date") == "" {
			t.Fatalf("unexpected search request: %s", r.URL.String())
		}
		_, _ = w.Write([]byte(`{"data":[{"id":"ORD01TESTORDER","status":"action_required","external_reference":"local-ref","total_amount":"15.00","country_code":"BRA","transactions":{"payments":[{"payment_method":{"qr_code":"PIX-CODE"}}]}}]}`))
	}))
	defer server.Close()
	client := &paymentClient{baseURL: server.URL, http: server.Client()}
	got, ok, err := client.findMPOrderByExternalReference(context.Background(), "local-ref", "token", 1500)
	if err != nil || !ok || got.ProviderID != "ORD01TESTORDER" || got.QRCode != "PIX-CODE" {
		t.Fatalf("unexpected recovery result: found=%v order=%#v err=%v", ok, got, err)
	}
}

func TestMPOrderLocalStatusRejectsUnderpaidProcessedOrder(t *testing.T) {
	data := mpOrderResponse{ID:"ORD01TESTORDER", Status:"processed", ExternalReference:"ref", TotalAmount:"15.00", TotalPaidAmount:"14.99", CountryCode:"BRA"}
	if _, _, err := mpOrderLocalStatus(data, "ref", 1500); err == nil {
		t.Fatal("underpaid order was accepted")
	}
}

func TestMPOrderLocalStatusHonorsTransactionRefund(t *testing.T) {
	data := mpOrderResponse{ID:"ORD01TESTORDER", Status:"processed", ExternalReference:"ref", TotalAmount:"15.00", TotalPaidAmount:"15.00", CountryCode:"BRA"}
	data.Transactions.Payments = append(data.Transactions.Payments, struct {
		Status string `json:"status"`
		StatusDetail string `json:"status_detail"`
		Amount string `json:"amount"`
		PaidAmount string `json:"paid_amount"`
		PaymentMethod struct {
			QRCode string `json:"qr_code"`
			QRCodeBase64 string `json:"qr_code_base64"`
			TicketURL string `json:"ticket_url"`
		} `json:"payment_method"`
	}{Status:"refunded"})
	status, _, err := mpOrderLocalStatus(data, "ref", 1500)
	if err != nil || status != "refunded" {
		t.Fatalf("expected transaction refund to be honored, got status=%q err=%v", status, err)
	}
}

func TestMPResourceIDAcceptsOrdersAndLegacyPaymentIDs(t *testing.T) {
	for _, id := range []string{"ORD01ABCDEF", "PAY01ABCDEF", "123456789"} {
		if !isMPResourceID(id) {
			t.Fatalf("valid Mercado Pago resource ID rejected: %s", id)
		}
	}
	for _, id := range []string{"", "ORD/../../x", "abc def", strings.Repeat("A", 129)} {
		if isMPResourceID(id) {
			t.Fatalf("invalid Mercado Pago resource ID accepted: %q", id)
		}
	}
}
