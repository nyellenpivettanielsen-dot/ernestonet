package main

import (
	"bytes"
	"crypto/subtle"
	"encoding/json"
	"io"
	"net/http"
	"strings"
	"time"
)

type mcpRequest struct {
	JSONRPC string          `json:"jsonrpc"`
	ID      json.RawMessage `json:"id"`
	Method  string          `json:"method"`
	Params  json.RawMessage `json:"params,omitempty"`
}

type mcpResponse struct {
	JSONRPC string       `json:"jsonrpc"`
	ID      any          `json:"id"`
	Result  any          `json:"result,omitempty"`
	Error   *mcpRPCError `json:"error,omitempty"`
}

type mcpRPCError struct {
	Code    int    `json:"code"`
	Message string `json:"message"`
}

type mcpToolCallParams struct {
	Name      string                     `json:"name"`
	Arguments map[string]json.RawMessage `json:"arguments"`
}

func (a *app) mcpHTTP(w http.ResponseWriter, r *http.Request) {
	// MCP is disabled unless a dedicated, independently generated bearer token
	// is configured. RouterOS credentials are never accepted by this endpoint.
	if a.mcpToken == "" {
		http.NotFound(w, r)
		return
	}
	if r.Method != http.MethodPost {
		w.Header().Set("Allow", http.MethodPost)
		http.Error(w, "method not allowed", http.StatusMethodNotAllowed)
		return
	}
	if r.TLS == nil {
		http.Error(w, "HTTPS required", http.StatusUpgradeRequired)
		return
	}
	const prefix = "Bearer "
	header := r.Header.Get("Authorization")
	if !strings.HasPrefix(header, prefix) ||
		subtle.ConstantTimeCompare([]byte(strings.TrimSpace(strings.TrimPrefix(header, prefix))), []byte(a.mcpToken)) != 1 {
		http.Error(w, "unauthorized", http.StatusUnauthorized)
		return
	}

	r.Body = http.MaxBytesReader(w, r.Body, 64*1024)
	raw, err := io.ReadAll(r.Body)
	if err != nil {
		http.Error(w, "invalid request body", http.StatusBadRequest)
		return
	}
	var request mcpRequest
	decoder := json.NewDecoder(bytes.NewReader(raw))
	decoder.DisallowUnknownFields()
	if err := decoder.Decode(&request); err != nil || request.JSONRPC != "2.0" || request.Method == "" {
		a.writeMCPError(w, request.ID, -32600, "Invalid Request")
		return
	}

	if len(request.ID) == 0 && strings.HasPrefix(request.Method, "notifications/") {
		w.WriteHeader(http.StatusAccepted)
		return
	}
	switch request.Method {
	case "initialize":
		a.writeMCPResult(w, request.ID, map[string]any{
			"protocolVersion": "2025-03-26",
			"capabilities": map[string]any{"tools": map[string]any{}},
			"serverInfo": map[string]string{"name": "ernestonet-supervisor", "version": "0.1.0"},
			"instructions": "Somente diagnóstico RouterOS de leitura. Nenhum comando arbitrário ou alteração de configuração está disponível.",
		})
	case "ping":
		a.writeMCPResult(w, request.ID, map[string]any{})
	case "tools/list":
		a.writeMCPResult(w, request.ID, map[string]any{"tools": []map[string]any{{
			"name": "router_diagnostics",
			"description": "Consulta um resumo operacional sanitizado do MikroTik. Somente leitura; não altera configurações.",
			"inputSchema": map[string]any{"type": "object", "properties": map[string]any{}, "additionalProperties": false},
		}}})
	case "tools/call":
		var params mcpToolCallParams
		if err := json.Unmarshal(request.Params, &params); err != nil || params.Name != "router_diagnostics" || len(params.Arguments) != 0 {
			a.writeMCPError(w, request.ID, -32602, "Unknown tool or invalid arguments")
			return
		}
		recorder := &mcpCaptureWriter{header: make(http.Header)}
		diagnosticRequest, _ := http.NewRequestWithContext(r.Context(), http.MethodGet, "https://localhost/admin/api/supervisor/diagnostics", nil)
		a.supervisorDiagnostics(recorder, diagnosticRequest)
		if recorder.status < 200 || recorder.status >= 300 {
			a.writeMCPResult(w, request.ID, map[string]any{"content": []map[string]string{{"type": "text", "text": "Falha ao consultar diagnóstico do RouterOS."}}, "isError": true})
			return
		}
		if a.audit != nil {
			_ = a.audit.Record(auditEvent{At: time.Now().UTC(), Actor: "mcp-connector", Role: "read-only", Method: http.MethodGet, Action: "/mcp/tools/router_diagnostics", Status: http.StatusOK, RemoteIP: clientIP(r)})
		}
		a.writeMCPResult(w, request.ID, map[string]any{"content": []map[string]string{{"type": "text", "text": recorder.body.String()}}, "isError": false})
	default:
		a.writeMCPError(w, request.ID, -32601, "Method not found")
	}
}

type mcpCaptureWriter struct {
	header http.Header
	status int
	body   bytes.Buffer
}

func (w *mcpCaptureWriter) Header() http.Header { return w.header }
func (w *mcpCaptureWriter) WriteHeader(status int) {
	if w.status == 0 {
		w.status = status
	}
}
func (w *mcpCaptureWriter) Write(body []byte) (int, error) {
	if w.status == 0 {
		w.status = http.StatusOK
	}
	return w.body.Write(body)
}

func (a *app) writeMCPResult(w http.ResponseWriter, id json.RawMessage, result any) {
	a.writeMCPResponse(w, mcpResponse{JSONRPC: "2.0", ID: mcpID(id), Result: result})
}

func (a *app) writeMCPError(w http.ResponseWriter, id json.RawMessage, code int, message string) {
	a.writeMCPResponse(w, mcpResponse{JSONRPC: "2.0", ID: mcpID(id), Error: &mcpRPCError{Code: code, Message: message}})
}

func (a *app) writeMCPResponse(w http.ResponseWriter, response mcpResponse) {
	w.Header().Set("Content-Type", "application/json")
	w.Header().Set("Cache-Control", "no-store")
	w.WriteHeader(http.StatusOK)
	_ = json.NewEncoder(w).Encode(response)
}

func mcpID(raw json.RawMessage) any {
	if len(raw) == 0 {
		return nil
	}
	var id any
	if json.Unmarshal(raw, &id) != nil {
		return nil
	}
	return id
}
