package main

import (
	"crypto/hmac"
	"crypto/sha256"
	"context"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"strconv"
	"strings"
	"time"
)

// verifyMercadoPagoWebhookSignature validates the signed data.id manifest.
// The notification is only a wake-up signal: payment status and amount are
// always fetched independently from Mercado Pago before any access is granted.
func verifyMercadoPagoWebhookSignature(signatureHeader, requestID, dataID, secret string, now time.Time) bool {
	secret = strings.TrimSpace(secret)
	requestID = strings.TrimSpace(requestID)
	dataID = strings.TrimSpace(dataID)
	if secret == "" || requestID == "" || dataID == "" || len(requestID) > 128 {
		return false
	}
	for _, r := range requestID {
		if !(r >= 'a' && r <= 'z' || r >= 'A' && r <= 'Z' || r >= '0' && r <= '9' || r == '-') {
			return false
		}
	}
	if !isMPResourceID(dataID) {
		return false
	}

	fields := make(map[string]string, 2)
	for _, part := range strings.Split(signatureHeader, ",") {
		key, value, ok := strings.Cut(strings.TrimSpace(part), "=")
		if !ok || key == "" || value == "" {
			return false
		}
		if key == "ts" || key == "v1" {
			if _, exists := fields[key]; exists {
				return false
			}
			fields[key] = value
		}
	}
	ts := fields["ts"]
	sigHex := fields["v1"]
	if (len(ts) != 10 && len(ts) != 13) || !isDecimal(ts) || len(sigHex) != 64 {
		return false
	}
	sig, err := hex.DecodeString(sigHex)
	if err != nil || len(sig) != sha256.Size {
		return false
	}
	stamp, err := strconv.ParseInt(ts, 10, 64)
	if err != nil {
		return false
	}
	var signedAt time.Time
	if len(ts) == 13 {
		signedAt = time.UnixMilli(stamp)
	} else {
		signedAt = time.Unix(stamp, 0)
	}
	if delta := now.Sub(signedAt); delta > 5*time.Minute || delta < -5*time.Minute {
		return false
	}

	manifest := fmt.Sprintf("id:%s;request-id:%s;ts:%s;", strings.ToLower(dataID), requestID, ts)
	mac := hmac.New(sha256.New, []byte(secret))
	_, _ = mac.Write([]byte(manifest))
	return hmac.Equal(sig, mac.Sum(nil))
}

func isMPResourceID(value string) bool {
	if value == "" || len(value) > 128 {
		return false
	}
	for _, r := range value {
		if !(r >= 'a' && r <= 'z' || r >= 'A' && r <= 'Z' || r >= '0' && r <= '9' || r == '-' || r == '_') {
			return false
		}
	}
	return true
}

func isDecimal(value string) bool {
	if value == "" {
		return false
	}
	for _, r := range value {
		if r < '0' || r > '9' {
			return false
		}
	}
	return true
}

func mercadoPagoNotificationID(r *http.Request, body []byte) string {
	if id := strings.TrimSpace(r.URL.Query().Get("data.id")); id != "" {
		return id
	}
	var notification struct {
		Data struct {
			ID json.RawMessage `json:"id"`
		} `json:"data"`
	}
	if json.Unmarshal(body, &notification) != nil || len(notification.Data.ID) == 0 {
		return ""
	}
	var id string
	if json.Unmarshal(notification.Data.ID, &id) == nil {
		return strings.TrimSpace(id)
	}
	var number json.Number
	if json.Unmarshal(notification.Data.ID, &number) == nil {
		return number.String()
	}
	return ""
}

func (a *app) mercadoPagoWebhook(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodPost {
		writeJSON(w, http.StatusMethodNotAllowed, map[string]string{"error": "method not allowed"})
		return
	}
	if a.mpWebhookSecret == "" {
		writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "Mercado Pago webhook is not configured"})
		return
	}
	body, err := io.ReadAll(io.LimitReader(r.Body, 16*1024+1))
	if err != nil || len(body) > 16*1024 {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error": "invalid notification"})
		return
	}
	dataID := mercadoPagoNotificationID(r, body)
	if !verifyMercadoPagoWebhookSignature(r.Header.Get("x-signature"), r.Header.Get("x-request-id"), dataID, a.mpWebhookSecret, time.Now()) {
		writeJSON(w, http.StatusUnauthorized, map[string]string{"error": "invalid webhook signature"})
		return
	}
	if a.webhookLimiter != nil && !a.webhookLimiter.allow(clientIP(r)) {
		writeJSON(w, http.StatusTooManyRequests, map[string]string{"error": "rate limit exceeded"})
		return
	}

	// Serialize with the background reconciler and customer polling so one
	// notification cannot provision or reverse the same entitlement twice.
	a.billingMu.Lock()
	defer a.billingMu.Unlock()

	var matched order
	found := false
	for _, candidate := range a.store.listOrders() {
		if candidate.Provider == "mercadopago" && candidate.ProviderID == dataID {
			matched, found = candidate, true
			break
		}
	}
	if !found {
		// Unknown notifications are acknowledged: they cannot change local
		// state, and the normal reference-based recovery worker remains active.
		writeJSON(w, http.StatusOK, map[string]bool{"received": true})
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), 12*time.Second)
	defer cancel()
	status, approvedAt, err := a.providerStatus(ctx, matched)
	if err != nil {
		writeJSON(w, http.StatusBadGateway, map[string]string{"error": "could not verify payment with provider"})
		return
	}
	if err := a.applyProviderStatus(ctx, matched, status, approvedAt); err != nil {
		writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "could not persist payment status"})
		return
	}
	latest, err := a.store.get(matched.PublicID)
	if err == nil && latest.Status == "approved" && !latest.Provisioned {
		if err := a.provisionOrder(ctx, latest); err != nil {
			log.Printf("Mercado Pago webhook verified payment; provisioning retry pending for reference %s", latest.PublicID)
			writeJSON(w, http.StatusServiceUnavailable, map[string]string{"error": "payment verified; access provisioning will be retried"})
			return
		}
	}
	writeJSON(w, http.StatusOK, map[string]bool{"received": true})
}
