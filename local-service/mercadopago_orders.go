package main

import (
	"context"
	"encoding/json"
	"fmt"
	"io"
	"math"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

type mpOrderResponse struct {
	ID string `json:"id"`
	Status string `json:"status"`
	StatusDetail string `json:"status_detail"`
	ExternalReference string `json:"external_reference"`
	TotalAmount string `json:"total_amount"`
	TotalPaidAmount string `json:"total_paid_amount"`
	CountryCode string `json:"country_code"`
	CreatedDate string `json:"created_date"`
	LastUpdatedDate string `json:"last_updated_date"`
	Transactions struct {
		Payments []struct {
			Status string `json:"status"`
			StatusDetail string `json:"status_detail"`
			Amount string `json:"amount"`
			PaidAmount string `json:"paid_amount"`
			PaymentMethod struct {
				QRCode string `json:"qr_code"`
				QRCodeBase64 string `json:"qr_code_base64"`
				TicketURL string `json:"ticket_url"`
			} `json:"payment_method"`
		} `json:"payments"`
	} `json:"transactions"`
}

type mpOrderSearchResponse struct {
	Data []mpOrderResponse `json:"data"`
}

func isMPOrderID(id string) bool {
	return strings.HasPrefix(id, "ORD") && isMPResourceID(id)
}

func amountString(cents int64) string {
	return fmt.Sprintf("%d.%02d", cents/100, cents%100)
}

func amountToCents(raw string) (int64, bool) {
	value, err := strconv.ParseFloat(strings.TrimSpace(raw), 64)
	if err != nil || math.IsNaN(value) || math.IsInf(value, 0) || value < 0 {
		return 0, false
	}
	cents := int64(math.Round(value * 100))
	if math.Abs(value*100-float64(cents)) > 0.000001 {
		return 0, false
	}
	return cents, true
}

func mpOrderLocalStatus(data mpOrderResponse, expectedReference string, expectedAmount int64) (string, time.Time, error) {
	if data.ID == "" || data.ExternalReference != expectedReference {
		return "", time.Time{}, fmt.Errorf("Mercado Pago order identity did not match the local order")
	}
	if data.CountryCode != "BRA" {
		return "", time.Time{}, fmt.Errorf("Mercado Pago order country is missing or is not Brazil")
	}
	total, ok := amountToCents(data.TotalAmount)
	if !ok || total != expectedAmount {
		return "", time.Time{}, fmt.Errorf("Mercado Pago order amount did not match the local order")
	}
	for _, payment := range data.Transactions.Payments {
		switch strings.ToLower(payment.Status) {
		case "refunded":
			return "refunded", time.Time{}, nil
		case "failed", "rejected":
			return "rejected", time.Time{}, nil
		case "canceled", "cancelled", "expired":
			return "expired", time.Time{}, nil
		}
		switch strings.ToLower(payment.StatusDetail) {
		case "refunded", "partially_refunded":
			return "refunded", time.Time{}, nil
		case "expired", "canceled":
			return "expired", time.Time{}, nil
		}
	}
	switch strings.ToLower(data.StatusDetail) {
	case "refunded", "partially_refunded":
		return "refunded", time.Time{}, nil
	case "expired", "canceled":
		return "expired", time.Time{}, nil
	}
	switch strings.ToLower(data.Status) {
	case "processed":
		paid, paidOK := amountToCents(data.TotalPaidAmount)
		if !paidOK || paid < expectedAmount {
			return "", time.Time{}, fmt.Errorf("Mercado Pago order is processed without the full expected paid amount")
		}
		return "approved", parseApprovalTime(data.LastUpdatedDate, time.Now().UTC()), nil
	case "refunded":
		return "refunded", time.Time{}, nil
	case "failed":
		return "rejected", time.Time{}, nil
	case "canceled", "cancelled":
		return "expired", time.Time{}, nil
	case "created", "action_required", "processing", "":
		return "pending", time.Time{}, nil
	default:
		return "pending", time.Time{}, nil
	}
}

// createMPOrder uses the Checkout API Orders endpoint used by the supplied
// HotSpot reference project. The local public ID is also the idempotency key
// and external_reference, so a retried request cannot create a second charge.
func (p *paymentClient) createMPOrder(ctx context.Context, req createPaymentRequest, publicID, token string) (order, error) {
	if token == "" {
		return order{}, fmt.Errorf("Mercado Pago token is not configured")
	}
	price := req.priceCents
	if price < 100 {
		return order{}, fmt.Errorf("invalid plan price")
	}
	body := map[string]any{
		"type": "online",
		"external_reference": publicID,
		"description": "Acesso ErnestoNet — 30 dias",
		"total_amount": amountString(price),
		"processing_mode": "automatic",
		"payer": map[string]any{
			"email": req.Email,
			"identification": map[string]string{"type": "CPF", "number": req.CPF},
		},
		"transactions": map[string]any{
			"payments": []any{map[string]any{
				"amount": amountString(price),
				"payment_method": map[string]string{"id": "pix", "type": "bank_transfer"},
				"expiration_time": "PT30M",
			}},
		},
	}
	raw, err := json.Marshal(body)
	if err != nil {
		return order{}, err
	}
	httpReq, err := http.NewRequestWithContext(ctx, http.MethodPost, p.baseURLValue()+"/v1/orders", strings.NewReader(string(raw)))
	if err != nil {
		return order{}, err
	}
	httpReq.Header.Set("Authorization", "Bearer "+token)
	httpReq.Header.Set("Content-Type", "application/json")
	httpReq.Header.Set("Accept", "application/json")
	httpReq.Header.Set("X-Idempotency-Key", publicID)
	resp, err := p.http.Do(httpReq)
	if err != nil {
		return order{}, err
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return order{}, fmt.Errorf("Mercado Pago Orders create returned HTTP %d", resp.StatusCode)
	}
	var result mpOrderResponse
	if err := json.NewDecoder(io.LimitReader(resp.Body, 1024*1024)).Decode(&result); err != nil {
		return order{}, err
	}
	if !isMPOrderID(result.ID) || result.ExternalReference != publicID {
		return order{}, fmt.Errorf("Mercado Pago Orders response identity or reference did not match")
	}
	total, ok := amountToCents(result.TotalAmount)
	if !ok || total != price {
		return order{}, fmt.Errorf("Mercado Pago Orders response amount did not match")
	}
	if len(result.Transactions.Payments) == 0 {
		return order{}, fmt.Errorf("Mercado Pago Orders response contains no Pix transaction")
	}
	pm := result.Transactions.Payments[0].PaymentMethod
	if pm.QRCode == "" && pm.TicketURL == "" {
		return order{}, fmt.Errorf("Mercado Pago Orders response contains no Pix QR code")
	}
	status, approvedAt, err := mpOrderLocalStatus(result, publicID, price)
	if err != nil && strings.EqualFold(result.Status, "processed") {
		return order{}, err
	}
	if err != nil {
		status = "pending"
	}
	now := time.Now().UTC()
	o := order{
		PublicID: publicID,
		ProviderID: result.ID,
		Provider: "mercadopago",
		Name: req.Name,
		Email: req.Email,
		Phone: req.Phone,
		Status: status,
		AmountCents: price,
		QRCode: pm.QRCode,
		QRCodeBase64: pm.QRCodeBase64,
		TicketURL: pm.TicketURL,
		CreatedAt: now,
		UpdatedAt: now,
	}
	if status == "approved" {
		o.ApprovedAt = approvedAt
	}
	return o, nil
}

func (p *paymentClient) statusMPOrder(ctx context.Context, providerID, token, expectedReference string, expectedAmount int64) (string, time.Time, error) {
	if token == "" {
		return "", time.Time{}, fmt.Errorf("payment credential unavailable")
	}
	if !strings.HasPrefix(providerID, "ORD") {
		return "", time.Time{}, fmt.Errorf("invalid Mercado Pago order ID")
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, p.baseURLValue()+"/v1/orders/"+url.PathEscape(providerID), nil)
	if err != nil {
		return "", time.Time{}, err
	}
	req.Header.Set("Authorization", "Bearer "+token)
	req.Header.Set("Accept", "application/json")
	resp, err := p.http.Do(req)
	if err != nil {
		return "", time.Time{}, err
	}
	defer resp.Body.Close()
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return "", time.Time{}, fmt.Errorf("Mercado Pago Orders status returned HTTP %d", resp.StatusCode)
	}
	var result mpOrderResponse
	if err := json.NewDecoder(io.LimitReader(resp.Body, 256*1024)).Decode(&result); err != nil {
		return "", time.Time{}, err
	}
	if result.ID != providerID {
		return "", time.Time{}, fmt.Errorf("Mercado Pago order ID did not match the local order")
	}
	return mpOrderLocalStatus(result, expectedReference, expectedAmount)
}

func (p *paymentClient) findMPOrderByExternalReference(ctx context.Context, reference, token string, expectedAmount int64) (order, bool, error) {
	if token == "" {
		return order{}, false, fmt.Errorf("payment credential unavailable")
	}
	now := time.Now().UTC()
	query := url.Values{}
	query.Set("external_reference", reference)
	query.Set("begin_date", now.Add(-time.Hour).Format(time.RFC3339))
	query.Set("end_date", now.Format(time.RFC3339))
	query.Set("page", "1")
	query.Set("page_size", "100")
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, p.baseURLValue()+"/v1/orders?"+query.Encode(), nil)
	if err != nil {
		return order{}, false, err
	}
	req.Header.Set("Authorization", "Bearer "+token)
	req.Header.Set("Accept", "application/json")
	resp, err := p.http.Do(req)
	if err != nil {
		return order{}, false, err
	}
	defer resp.Body.Close()
	if resp.StatusCode == http.StatusNotFound {
		// Preserve recovery of older Payments API charges on accounts where
		// the Orders search resource is not enabled.
		return order{}, false, nil
	}
	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return order{}, false, fmt.Errorf("Mercado Pago Orders search returned HTTP %d", resp.StatusCode)
	}
	var result mpOrderSearchResponse
	if err := json.NewDecoder(io.LimitReader(resp.Body, 1024*1024)).Decode(&result); err != nil {
		return order{}, false, err
	}
	for _, item := range result.Data {
		if item.ExternalReference != reference {
			continue
		}
		total, ok := amountToCents(item.TotalAmount)
		if !ok || total != expectedAmount || !isMPOrderID(item.ID) || item.CountryCode != "BRA" {
			continue
		}
		status, approvedAt, statusErr := mpOrderLocalStatus(item, reference, expectedAmount)
		if statusErr != nil && strings.EqualFold(item.Status, "processed") {
			continue
		}
		if statusErr != nil {
			status = "pending"
		}
		o := order{
			PublicID: reference,
			ProviderID: item.ID,
			Provider: "mercadopago",
			Status: status,
			AmountCents: expectedAmount,
			CreatedAt: now,
			UpdatedAt: now,
		}
		if len(item.Transactions.Payments) > 0 {
			pm := item.Transactions.Payments[0].PaymentMethod
			o.QRCode, o.QRCodeBase64, o.TicketURL = pm.QRCode, pm.QRCodeBase64, pm.TicketURL
		}
		if status == "approved" {
			o.ApprovedAt = approvedAt
		}
		return o, true, nil
	}
	return order{}, false, nil
}
