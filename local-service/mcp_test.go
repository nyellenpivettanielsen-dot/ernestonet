package main

import (
	"context"
	"crypto/tls"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func newMCPRequest(body, token string) *http.Request {
	req := httptest.NewRequest(http.MethodPost, "https://portal.example/mcp", strings.NewReader(body))
	req.TLS = &tls.ConnectionState{}
	req.Header.Set("Authorization", "Bearer "+token)
	req.Header.Set("Content-Type", "application/json")
	return req
}

func TestMCPRequiresConfiguredBearerTokenAndTLS(t *testing.T) {
	a := &app{}
	rec := httptest.NewRecorder()
	a.mcpHTTP(rec, newMCPRequest(`{"jsonrpc":"2.0","id":1,"method":"ping"}`, "some-token"))
	if rec.Code != http.StatusNotFound {
		t.Fatalf("MCP should be disabled without a configured token, got %d", rec.Code)
	}

	a.mcpToken = "0123456789abcdef0123456789abcdef"
	req := httptest.NewRequest(http.MethodPost, "http://portal.example/mcp", strings.NewReader(`{"jsonrpc":"2.0","id":1,"method":"ping"}`))
	req.Header.Set("Authorization", "Bearer "+a.mcpToken)
	rec = httptest.NewRecorder()
	a.mcpHTTP(rec, req)
	if rec.Code != http.StatusUpgradeRequired {
		t.Fatalf("plain HTTP should be rejected, got %d", rec.Code)
	}
}

func TestMCPInitializeAndToolsList(t *testing.T) {
	a := &app{mcpToken: "0123456789abcdef0123456789abcdef"}
	for _, body := range []string{
		`{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-03-26","capabilities":{},"clientInfo":{"name":"test","version":"1"}}}`,
		`{"jsonrpc":"2.0","id":2,"method":"tools/list"}`,
	} {
		rec := httptest.NewRecorder()
		a.mcpHTTP(rec, newMCPRequest(body, a.mcpToken))
		if rec.Code != http.StatusOK {
			t.Fatalf("status=%d body=%s", rec.Code, rec.Body.String())
		}
		var response map[string]any
		if err := json.Unmarshal(rec.Body.Bytes(), &response); err != nil {
			t.Fatalf("invalid JSON-RPC response: %v", err)
		}
		if response["jsonrpc"] != "2.0" || response["result"] == nil {
			t.Fatalf("unexpected MCP response: %s", rec.Body.String())
		}
	}
}

func TestMCPDiagnosticsToolIsReadOnlyAndAudited(t *testing.T) {
	allowed := map[string]bool{}
	for _, path := range supervisorPaths {
		allowed[path] = true
	}
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet || !allowed[r.URL.Path] {
			t.Errorf("unexpected RouterOS request %s %s", r.Method, r.URL.Path)
		}
		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode([]map[string]any{{"version": "7.20.8", "board-name": "E50UG"}})
	}))
	defer server.Close()

	a := &app{mcpToken: "0123456789abcdef0123456789abcdef", router: &routerOSClient{baseURL: server.URL, http: server.Client()}}
	body := `{"jsonrpc":"2.0","id":3,"method":"tools/call","params":{"name":"router_diagnostics","arguments":{}}}`
	rec := httptest.NewRecorder()
	a.mcpHTTP(rec, newMCPRequest(body, a.mcpToken))
	if rec.Code != http.StatusOK || !strings.Contains(rec.Body.String(), "7.20.8") {
		t.Fatalf("diagnostics tool failed: status=%d body=%s", rec.Code, rec.Body.String())
	}
}

func TestMCPRejectsUnknownToolAndNonEmptyArguments(t *testing.T) {
	a := &app{mcpToken: "0123456789abcdef0123456789abcdef"}
	for _, params := range []string{
		`{"name":"router_shell","arguments":{}}`,
		`{"name":"router_diagnostics","arguments":{"path":"/system/script"}}`,
	} {
		body := `{"jsonrpc":"2.0","id":4,"method":"tools/call","params":` + params + `}`
		rec := httptest.NewRecorder()
		a.mcpHTTP(rec, newMCPRequest(body, a.mcpToken))
		if !strings.Contains(rec.Body.String(), "Unknown tool or invalid arguments") {
			t.Fatalf("unexpected response for params %s: %s", params, rec.Body.String())
		}
	}
}

func TestSupervisorReadRejectsUnlistedRouterOSPathThroughMCPContext(t *testing.T) {
	client := &routerOSClient{baseURL: "https://router.invalid"}
	if _, err := client.supervisorRead(context.Background(), "/system/script"); err == nil {
		t.Fatal("unlisted RouterOS path was accepted")
	}
}
