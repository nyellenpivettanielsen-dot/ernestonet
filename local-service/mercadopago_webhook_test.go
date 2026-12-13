package main

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"net/http/httptest"
	"net/url"
	"strings"
	"testing"
	"time"
)

func signedMPWebhook(secret, id, requestID string, at time.Time) string {
	ts := fmt.Sprintf("%d", at.UnixMilli())
	manifest := fmt.Sprintf("id:%s;request-id:%s;ts:%s;", strings.ToLower(id), requestID, ts)
	mac := hmac.New(sha256.New, []byte(secret))
	_, _ = mac.Write([]byte(manifest))
	return "ts=" + ts + ",v1=" + hex.EncodeToString(mac.Sum(nil))
}

func TestVerifyMercadoPagoWebhookSignature(t *testing.T) {
	now := time.Now()
	secret := "test-webhook-secret"
	signature := signedMPWebhook(secret, "123456", "request-123", now)
	if !verifyMercadoPagoWebhookSignature(signature, "request-123", "123456", secret, now) {
		t.Fatal("valid signature was rejected")
	}
	orderID := "ORD01JQ4S4KY8HWQ6NA5PXB65B3D3"
	orderSignature := signedMPWebhook(secret, orderID, "request-order", now)
	if !verifyMercadoPagoWebhookSignature(orderSignature, "request-order", orderID, secret, now) {
		t.Fatal("valid Orders API signature was rejected")
	}
	for name, tc := range map[string]struct {
		signature string
		requestID string
		id        string
		secret    string
		now       time.Time
	}{
		"wrong secret": {signature, "request-123", "123456", "wrong", now},
		"modified id": {signature, "request-123", "654321", secret, now},
		"modified request id": {signature, "request-999", "123456", secret, now},
		"expired timestamp": {signedMPWebhook(secret, "123456", "request-123", now.Add(-6*time.Minute)), "request-123", "123456", secret, now},
		"future timestamp": {signedMPWebhook(secret, "123456", "request-123", now.Add(6*time.Minute)), "request-123", "123456", secret, now},
		"malformed id": {signature, "request-123", "123x", secret, now},
		"empty secret": {signature, "request-123", "123456", "", now},
		"duplicate signature": {signature + ",v1=" + strings.Repeat("0", 64), "request-123", "123456", secret, now},
	} {
		t.Run(name, func(t *testing.T) {
			if verifyMercadoPagoWebhookSignature(tc.signature, tc.requestID, tc.id, tc.secret, tc.now) {
				t.Fatal("invalid signature was accepted")
			}
		})
	}
}

func TestMercadoPagoNotificationID(t *testing.T) {
	for _, tc := range []struct {
		name string
		url  string
		body string
		want string
	}{
		{"query string wins", "/hook?data.id=123", `{"data":{"id":"456"}}`, "123"},
		{"body string", "/hook", `{"data":{"id":"456"}}`, "456"},
		{"body number", "/hook", `{"data":{"id":789}}`, "789"},
		{"missing", "/hook", `{"action":"payment.updated"}`, ""},
	} {
		t.Run(tc.name, func(t *testing.T) {
			u, _ := url.Parse(tc.url)
			r := httptest.NewRequest("POST", u.String(), nil)
			if got := mercadoPagoNotificationID(r, []byte(tc.body)); got != tc.want {
				t.Fatalf("got %q, want %q", got, tc.want)
			}
		})
	}
}
