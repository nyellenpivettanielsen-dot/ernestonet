package main

import (
	"context"
	"errors"
	"fmt"
	"strings"
)

// ensureOwnerAccount creates the owner exactly once during first boot. Existing
// passwords are never reset from environment variables on subsequent restarts.
func ensureOwnerAccount(ctx context.Context, router *routerOSClient, vault *passwordVault, store *fileStore, phone, username, bootstrapPassword, profile string) error {
	phone = normalizePhone(phone)
	username = normalizeUsername(username)
	if !validPhone(phone) { return errors.New("ADMIN_OWNER_PHONE is invalid") }
	existing, exists := store.getAccount(phone)
	if exists {
		if existing.Role != "owner" { return errors.New("ADMIN_OWNER_PHONE belongs to a non-owner account") }
		changed := false
		if username != "" {
			if !validUsername(username) { return errors.New("ADMIN_OWNER_USERNAME is invalid") }
			if existing.Username != "" && normalizeUsername(existing.Username) != username { return errors.New("stored owner username differs from ADMIN_OWNER_USERNAME") }
			if other, ok := store.getAccountByUsername(username); ok && other.Phone != phone { return errors.New("ADMIN_OWNER_USERNAME belongs to another account") }
			if existing.Username == "" { existing.Username = username; changed = true }
		}
		if existing.Disabled { existing.Disabled = false; changed = true }
		if changed { return store.putAccount(existing) }
		return nil // legacy owner remains recoverable by phone until an owner username is configured.
	}
	if !validUsername(username) { return errors.New("ADMIN_OWNER_USERNAME is required for first-time owner provisioning") }
	if len(bootstrapPassword) < 12 || len(bootstrapPassword) > 72 {
		return errors.New("BOOTSTRAP_OWNER_PASSWORD must be configured locally (12–72 characters) for first-time owner provisioning")
	}
	if other, ok := store.getAccountByUsername(username); ok { return fmt.Errorf("owner username already belongs to account %s", other.Phone) }
	routerID, err := router.findUser(ctx, phone)
	if err != nil { return fmt.Errorf("check existing RouterOS owner: %w", err) }
	if routerID != "" { return errors.New("a RouterOS user already exists for ADMIN_OWNER_PHONE but no local owner record exists; manual migration is required") }
	cipher, err := vault.seal(bootstrapPassword)
	if err != nil { return err }
	routerID, err = router.upsertUser(ctx, phone, bootstrapPassword, profile, "ErnestoNet owner free access", "")
	if err != nil { return fmt.Errorf("provision owner in RouterOS: %w", err) }
	acct := account{Name:"Proprietária ErnestoNet", Username:username, Phone:phone, PasswordCipher:cipher, RouterOSUserID:routerID, Role:"owner", Disabled:false}
	if err := store.putAccount(acct); err != nil {
		_ = router.disableAndDisconnect(ctx, phone, routerID)
		return fmt.Errorf("persist owner account: %w", err)
	}
	return nil
}

// ensureTestAccount creates a protected customer with no entitlement. It can
// only obtain internet after the ordinary payment approval/provisioning flow.
func ensureTestAccount(vault *passwordVault, store *fileStore, username, phone, email, password, ownerPhone string) error {
	username = normalizeUsername(username)
	phone = normalizePhone(phone)
	email = strings.TrimSpace(email)
	if username == "" && phone == "" && email == "" && password == "" { return nil }
	if !validUsername(username) || !validPhone(phone) || phone == normalizePhone(ownerPhone) || !validEmail(email) || len(password) < 12 || len(password) > 72 {
		return errors.New("BOOTSTRAP_TEST_USERNAME, TEST_PHONE, TEST_EMAIL and TEST_PASSWORD must be configured locally; use a distinct phone and a 12–72 character password")
	}
	if existing, ok := store.getAccount(phone); ok {
		if normalizeUsername(existing.Username) != username || existing.Role == "owner" || existing.Role == "admin" {
			return errors.New("test phone already belongs to a different or privileged account")
		}
		if existing.ProtectedFromPromotion { return nil } // idempotent: never reset the test account password.
		existing.ProtectedFromPromotion = true
		if existing.Email == "" { existing.Email = email }
		return store.putAccount(existing)
	}
	if existing, ok := store.getAccountByUsername(username); ok {
		if existing.Phone != phone || existing.Role == "owner" || existing.Role == "admin" { return errors.New("test username already belongs to another account") }
	}
	if store.hasAccountEmail(email) { return errors.New("test email already belongs to another account") }
	cipher, err := vault.seal(password)
	if err != nil { return err }
	acct := account{Name:"Conta de teste ErnestoNet", Username:username, Phone:phone, Email:email, PasswordCipher:cipher, Role:"customer", Disabled:true, ProtectedFromPromotion:true}
	if err := store.putAccount(acct); err != nil { return fmt.Errorf("persist test account: %w", err) }
	return nil
}
