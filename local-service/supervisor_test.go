package main

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestSupervisorReadRejectsUnlistedRouterOSPath(t *testing.T) {
	client := &routerOSClient{baseURL: "https://router.invalid"}
	if _, err := client.supervisorRead(context.Background(), "/system/script"); err == nil {
		t.Fatal("unlisted RouterOS path was accepted")
	}
}

func TestSupervisorDiagnosticsUsesOnlyGETAndRedactsSensitiveFields(t *testing.T) {
	allowed := map[string]bool{}
	for _, path := range supervisorPaths {
		allowed[path] = true
	}
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet {
			t.Errorf("unexpected method %s for %s", r.Method, r.URL.Path)
		}
		if !allowed[r.URL.Path] {
			t.Errorf("unexpected RouterOS path %s", r.URL.Path)
		}
		w.Header().Set("Content-Type", "application/json")
		var rows []map[string]any
		switch r.URL.Path {
		case "/system/resource":
			rows = []map[string]any{{"version": "7.20.8", "board-name": "E50UG", "architecture-name": "arm", "cpu-load": "4", "free-memory": "1000", "total-memory": "2000", "api-password": "must-not-leak"}}
		case "/interface":
			rows = []map[string]any{{"name": "ether1", "type": "ether", "running": "true", "private-key": "must-not-leak"}}
		case "/ip/address":
			rows = []map[string]any{{"address": "192.168.89.1/24", "interface": "ether3", "comment": "safe"}}
		case "/ip/route":
			rows = []map[string]any{{"dst-address": "0.0.0.0/0", "gateway": "192.168.1.1", "active": "true"}}
		case "/ip/dhcp-server":
			rows = []map[string]any{{"name": "dhcp-clients", "interface": "ether3", "disabled": "false"}}
		case "/ip/hotspot":
			rows = []map[string]any{{"name": "hotspot-pix", "interface": "ether3", "profile": "default"}}
		case "/ip/hotspot/active":
			rows = []map[string]any{{"user": "51999999999", "mac-address": "AA:BB:CC:DD:EE:FF", "address": "192.168.89.10"}}
		case "/ip/firewall/filter":
			rows = []map[string]any{{"chain": "input", "action": "drop", "protocol": "tcp", "dst-port": "8291", "comment": "safe", "src-address": "198.51.100.9"}}
		case "/ip/firewall/nat":
			rows = []map[string]any{{"chain": "srcnat", "action": "masquerade", "protocol": "tcp", "to-addresses": "192.0.2.10", "comment": "safe"}}
		case "/ip/service":
			rows = []map[string]any{{"name": "www-ssl", "port": "443", "disabled": "true", "address": "192.168.88.0/24", "password": "must-not-leak"}}
		case "/certificate":
			rows = []map[string]any{{"name": "router-ca", "common-name": "router.local", "trusted": "true", "expires-after": "1y", "private-key": "MUST_NOT_LEAK"}}
		case "/container":
			rows = []map[string]any{{"name": "ernestonet", "status": "stopped", "interface": "veth-pix", "envlists": "SECRET"}}
		case "/interface/veth":
			rows = []map[string]any{{"name": "veth-pix", "address": "172.31.255.2/29", "gateway": "172.31.255.1"}}
		case "/disk":
			rows = []map[string]any{{"slot": "usb1-part1", "fs": "ext4", "mount-point": "usb1-part1", "free": "1234", "size": "5678", "serial": "DO_NOT_RETURN"}}
		default:
			http.NotFound(w, r)
			return
		}
		_ = json.NewEncoder(w).Encode(rows)
	}))
	defer server.Close()

	a := &app{router: &routerOSClient{baseURL: server.URL, http: server.Client()}}
	req := httptest.NewRequest(http.MethodGet, "https://portal.example/admin/api/supervisor/diagnostics", nil)
	rec := httptest.NewRecorder()
	a.supervisorDiagnostics(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("status=%d body=%s", rec.Code, rec.Body.String())
	}
	body := rec.Body.String()
	for _, forbidden := range []string{
		"51999999999", "AA:BB:CC:DD:EE:FF", "must-not-leak", "MUST_NOT_LEAK",
		"DO_NOT_RETURN", "SECRET", "envlists", "serial", "src-address",
	} {
		if strings.Contains(body, forbidden) {
			t.Fatalf("sensitive field %q leaked: %s", forbidden, body)
		}
	}
	for _, expected := range []string{
		"7.20.8", "E50UG", "hotspot-pix", "ernestonet", "active_sessions",
		"firewall_filters", "nat_rules", "www-ssl", "router-ca",
	} {
		if !strings.Contains(body, expected) {
			t.Fatalf("expected diagnostic field %q missing: %s", expected, body)
		}
	}
}
