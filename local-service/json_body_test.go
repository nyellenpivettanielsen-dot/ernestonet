package main

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestDecodeJSONBodyAcceptsSingleObjectAndWhitespace(t *testing.T) {
	req := httptest.NewRequest(http.MethodPost, "/api", strings.NewReader("{\"phone\":\"51999998888\"} \n\t"))
	rec := httptest.NewRecorder()
	var got struct {
		Phone string `json:"phone"`
	}
	if err := decodeJSONBody(rec, req, 128, &got); err != nil {
		t.Fatalf("valid JSON rejected: %v", err)
	}
	if got.Phone != "51999998888" {
		t.Fatalf("phone=%q", got.Phone)
	}
}

func TestDecodeJSONBodyRejectsTrailingJSON(t *testing.T) {
	req := httptest.NewRequest(http.MethodPost, "/api", strings.NewReader("{\"phone\":\"51999998888\"} {\"admin\":true}"))
	rec := httptest.NewRecorder()
	var got struct {
		Phone string `json:"phone"`
	}
	if err := decodeJSONBody(rec, req, 128, &got); err == nil {
		t.Fatal("trailing JSON value must be rejected")
	}
}

func TestDecodeJSONBodyRejectsUnknownFields(t *testing.T) {
	req := httptest.NewRequest(http.MethodPost, "/api", strings.NewReader("{\"phone\":\"51999998888\",\"role\":\"owner\"}"))
	rec := httptest.NewRecorder()
	var got struct {
		Phone string `json:"phone"`
	}
	if err := decodeJSONBody(rec, req, 128, &got); err == nil {
		t.Fatal("unknown field must be rejected")
	}
}

func TestDecodeJSONBodyEnforcesSizeLimit(t *testing.T) {
	req := httptest.NewRequest(http.MethodPost, "/api", strings.NewReader("{\"value\":\"this body is too large\"}"))
	rec := httptest.NewRecorder()
	var got struct {
		Value string `json:"value"`
	}
	if err := decodeJSONBody(rec, req, 8, &got); err == nil {
		t.Fatal("oversized request body must be rejected")
	}
}
