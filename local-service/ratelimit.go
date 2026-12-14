package main

import (
	"sync"
	"time"
)

const maxRateLimitEntries = 4096

type rateEntry struct {
	count int
	reset time.Time
}

type rateLimiter struct {
	mu sync.Mutex
	limit int
	window time.Duration
	entries map[string]rateEntry
}

func newRateLimiter(limit int, window time.Duration) *rateLimiter {
	return &rateLimiter{limit:limit, window:window, entries:map[string]rateEntry{}}
}

func (l *rateLimiter) allow(key string) bool {
	if key == "" || l.limit <= 0 || l.window <= 0 {
		return false
	}
	l.mu.Lock()
	defer l.mu.Unlock()

	now := time.Now()
	entry, exists := l.entries[key]
	if !exists && len(l.entries) >= maxRateLimitEntries {
		// Expire old identities before refusing new ones. Never clear the
		// whole table: doing so would reset every active caller's rate limit.
		for existingKey, existing := range l.entries {
			if !now.Before(existing.reset) {
				delete(l.entries, existingKey)
			}
		}
		if len(l.entries) >= maxRateLimitEntries {
			return false
		}
	}
	if !exists || !now.Before(entry.reset) {
		entry = rateEntry{reset:now.Add(l.window)}
	}
	entry.count++
	l.entries[key] = entry
	return entry.count <= l.limit
}
