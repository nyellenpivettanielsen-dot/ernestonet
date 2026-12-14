package main

import (
	"path/filepath"
	"testing"
	"time"
)

func TestSupervisorProposalPersistsAndRequiresSingleOwnerReview(t *testing.T) {
	path := filepath.Join(t.TempDir(), "proposals.json")
	store, err := newSupervisorProposalStore(path)
	if err != nil { t.Fatal(err) }
	now := time.Date(2026, 12, 14, 12, 0, 0, 0, time.UTC)
	p, err := store.Create("set_dns_servers", map[string]string{"servers":"1.1.1.1, 8.8.8.8"}, "9.9.9.9", "owner-phone", now)
	if err != nil { t.Fatal(err) }
	if p.Status != "pending_approval" || p.Parameters["servers"] != "1.1.1.1,8.8.8.8" { t.Fatalf("unexpected proposal: %#v", p) }

	reloaded, err := newSupervisorProposalStore(path)
	if err != nil { t.Fatal(err) }
	approved, err := reloaded.Review(p.ID, "owner-phone", true, now.Add(time.Minute))
	if err != nil { t.Fatal(err) }
	if approved.Status != "approved_pending_execution" || approved.ReviewedBy != "owner-phone" { t.Fatalf("unexpected review: %#v", approved) }
	if _, err := reloaded.Review(p.ID, "owner-phone", true, now.Add(2*time.Minute)); err == nil { t.Fatal("proposal was approved twice") }
}

func TestSupervisorProposalExpiresAndCannotBeApproved(t *testing.T) {
	store, err := newSupervisorProposalStore(filepath.Join(t.TempDir(), "proposals.json"))
	if err != nil { t.Fatal(err) }
	now := time.Now().UTC()
	p, err := store.Create("set_dns_servers", map[string]string{"servers":"9.9.9.9"}, "8.8.8.8", "requester", now)
	if err != nil { t.Fatal(err) }
	expired, err := store.Review(p.ID, "owner", true, p.ExpiresAt)
	if err == nil || expired.Status != "expired" { t.Fatalf("expected expiration, proposal=%#v err=%v", expired, err) }
}

func TestSupervisorProposalInvalidatesChangedPayload(t *testing.T) {
	store, err := newSupervisorProposalStore(filepath.Join(t.TempDir(), "proposals.json"))
	if err != nil { t.Fatal(err) }
	now := time.Now().UTC()
	p, err := store.Create("set_dns_servers", map[string]string{"servers":"1.1.1.1"}, "8.8.8.8", "requester", now)
	if err != nil { t.Fatal(err) }
	store.mu.Lock()
	changed := store.items[p.ID]
	changed.Parameters["servers"] = "8.8.8.8"
	store.items[p.ID] = changed
	store.mu.Unlock()
	invalid, err := store.Review(p.ID, "owner", true, now.Add(time.Second))
	if err == nil || invalid.Status != "invalidated" { t.Fatalf("expected invalidation, proposal=%#v err=%v", invalid, err) }
}

func TestSupervisorProposalRejectsUnknownOrInvalidOperation(t *testing.T) {
	store, err := newSupervisorProposalStore(filepath.Join(t.TempDir(), "proposals.json"))
	if err != nil { t.Fatal(err) }
	for _, tc := range []struct{ op, servers string }{
		{"router_shell", "/system reboot"},
		{"set_dns_servers", "not-an-ip"},
		{"set_dns_servers", "1.1.1.1,2.2.2.2,3.3.3.3,4.4.4.4"},
	} {
		if _, err := store.Create(tc.op, map[string]string{"servers":tc.servers}, "8.8.4.4", "requester", time.Now()); err == nil {
			t.Fatalf("invalid operation accepted: %#v", tc)
		}
	}
}

func TestSupervisorProposalExecutionIsOneShot(t *testing.T) {
	store, err := newSupervisorProposalStore(filepath.Join(t.TempDir(), "proposals.json"))
	if err != nil { t.Fatal(err) }
	now := time.Now().UTC()
	p, err := store.Create("set_dns_servers", map[string]string{"servers":"1.1.1.1"}, "8.8.8.8", "requester", now)
	if err != nil { t.Fatal(err) }
	if _, err := store.Review(p.ID, "owner", true, now.Add(time.Second)); err != nil { t.Fatal(err) }
	claimed, err := store.ClaimExecution(p.ID, now.Add(2*time.Second))
	if err != nil || claimed.Status != "executing" { t.Fatalf("claim failed: %#v %v", claimed, err) }
	if _, err := store.ClaimExecution(p.ID, now.Add(3*time.Second)); err == nil { t.Fatal("second execution claim accepted") }
	finished, err := store.FinishExecution(p.ID, "executed", "verified", now.Add(4*time.Second))
	if err != nil || finished.Status != "executed" || finished.ExecutedAt.IsZero() { t.Fatalf("finish failed: %#v %v", finished, err) }
	if _, err := store.ClaimExecution(p.ID, now.Add(5*time.Second)); err == nil { t.Fatal("executed proposal was replayed") }
}
