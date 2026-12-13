package main

import (
	"strconv"
	"testing"
	"time"
)

func TestRateLimiterDoesNotResetActiveEntriesAtCapacity(t *testing.T) {
	limiter := newRateLimiter(1, time.Minute)
	for i := 0; i < maxRateLimitEntries; i++ {
		if !limiter.allow("client-" + strconv.Itoa(i)) {
			t.Fatalf("first request for client %d should be allowed", i)
		}
	}
	if limiter.allow("new-client") {
		t.Fatal("new identity should fail closed while the bounded table is full")
	}
	if limiter.allow("client-0") {
		t.Fatal("existing client's active limit must not reset when the table is full")
	}
	if got := len(limiter.entries); got != maxRateLimitEntries {
		t.Fatalf("entry count=%d want=%d", got, maxRateLimitEntries)
	}
}

func TestRateLimiterReclaimsExpiredEntriesAtCapacity(t *testing.T) {
	limiter := newRateLimiter(1, time.Minute)
	for i := 0; i < maxRateLimitEntries; i++ {
		if !limiter.allow("client-" + strconv.Itoa(i)) {
			t.Fatalf("first request for client %d should be allowed", i)
		}
	}
	limiter.mu.Lock()
	for key, entry := range limiter.entries {
		entry.reset = time.Now().Add(-time.Second)
		limiter.entries[key] = entry
	}
	limiter.mu.Unlock()

	if !limiter.allow("new-client") {
		t.Fatal("new identity should be allowed after expired entries are reclaimed")
	}
	if got := len(limiter.entries); got != 1 {
		t.Fatalf("entry count=%d want=1 after cleanup", got)
	}
}
