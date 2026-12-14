package main

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"sync"
	"testing"
)

func TestApplySupervisorDNSChangesOnlyAfterMatchingSnapshot(t *testing.T) {
	var mu sync.Mutex
	current := "8.8.8.8"
	writes := 0
	server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		mu.Lock()
		defer mu.Unlock()
		switch {
		case r.Method == http.MethodGet && r.URL.Path == "/ip/dns":
			w.Header().Set("Content-Type", "application/json")
			_ = json.NewEncoder(w).Encode(map[string]string{"servers": current})
		case r.Method == http.MethodPost && r.URL.Path == "/ip/dns/set":
			var body map[string]string
			if err := json.NewDecoder(r.Body).Decode(&body); err != nil { t.Errorf("decode body: %v", err); w.WriteHeader(400); return }
			current = body["servers"]
			writes++
			w.WriteHeader(http.StatusOK)
			_, _ = w.Write([]byte("[]"))
		default:
			http.NotFound(w, r)
		}
	}))
	defer server.Close()
	client := &routerOSClient{baseURL: server.URL, http: server.Client()}

	if err := applySupervisorDNS(context.Background(), client, "8.8.8.8", "1.1.1.1, 9.9.9.9"); err != nil { t.Fatal(err) }
	mu.Lock()
	defer mu.Unlock()
	if current != "1.1.1.1,9.9.9.9" || writes != 1 {
		t.Fatalf("unexpected DNS state=%q writes=%d", current, writes)
	}
}

func TestApplySupervisorDNSBlocksIfRouterStateChangedAfterApproval(t *testing.T) {
	var mu sync.Mutex
	current := "4.4.4.4"
	writes := 0
	server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		mu.Lock()
		defer mu.Unlock()
		if r.Method == http.MethodGet && r.URL.Path == "/ip/dns" {
			w.Header().Set("Content-Type", "application/json")
			_ = json.NewEncoder(w).Encode(map[string]string{"servers": current})
			return
		}
		if r.Method == http.MethodPost && r.URL.Path == "/ip/dns/set" {
			writes++
			w.WriteHeader(http.StatusOK)
			return
		}
		http.NotFound(w, r)
	}))
	defer server.Close()
	client := &routerOSClient{baseURL: server.URL, http: server.Client()}
	err := applySupervisorDNS(context.Background(), client, "8.8.8.8", "1.1.1.1")
	if err == nil { t.Fatal("expected stale snapshot to block execution") }
	if writes != 0 { t.Fatalf("write happened despite stale snapshot: %d", writes) }
}
