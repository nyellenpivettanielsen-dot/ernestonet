package main

import (
	"encoding/json"
	"errors"
	"fmt"
	"os"
	"path/filepath"
	"sync"
	"time"
	"strings"
	"strconv"
)

var errNotFound = errors.New("not found")

type paymentGrant struct {
	PaymentID string `json:"payment_id"`
	ApprovedAt time.Time `json:"approved_at"`
	Reversed bool `json:"reversed,omitempty"`
	Manual bool `json:"manual,omitempty"`
	DurationHours int `json:"duration_hours,omitempty"`
}

type registeredDevice struct {
	MAC string `json:"mac"`
	Name string `json:"name"`
	FirstSeen time.Time `json:"first_seen"`
	LastSeen time.Time `json:"last_seen"`
}

type account struct {
	Role string `json:"role,omitempty"`
	Username string `json:"username,omitempty"`
	ProtectedFromPromotion bool `json:"protected_from_promotion,omitempty"`
	PromotedPreviousDisabled bool `json:"promoted_previous_disabled,omitempty"`
	PromotedAt time.Time `json:"promoted_at,omitempty"`
	PromotedBy string `json:"promoted_by,omitempty"`
	Name string `json:"name,omitempty"`
	Phone string `json:"phone"`
	Email string `json:"email,omitempty"`
	Devices []registeredDevice `json:"devices,omitempty"`
	PasswordCipher string `json:"password_cipher"`
	RouterOSUserID string `json:"routeros_user_id"`
	ExpiresAt time.Time `json:"expires_at"`
	LegacyUntil time.Time `json:"legacy_until,omitempty"`
	Grants []paymentGrant `json:"grants,omitempty"`
	LastPaymentID string `json:"last_payment_id"`
	Disabled bool `json:"disabled"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type planPriceChange struct {
	PriceCents int64 `json:"price_cents"`
	ChangedAt time.Time `json:"changed_at"`
}

type storeData struct {
	Orders map[string]order `json:"orders"`
	Accounts map[string]account `json:"accounts"`
	MPTokenCipher string `json:"mp_token_cipher,omitempty"`
	MPAccountID int64 `json:"mp_account_id,omitempty"`
	PaymentProvider string `json:"payment_provider,omitempty"`
	InfinitePayHandle string `json:"infinitepay_handle,omitempty"`
	InfinitePayKeyCipher string `json:"infinitepay_key_cipher,omitempty"`
	PriceCents int64 `json:"price_cents,omitempty"`
	PlanDurationDays int `json:"plan_duration_days,omitempty"`
	DeviceLimit int `json:"device_limit,omitempty"`
	PriceHistory []planPriceChange `json:"price_history,omitempty"`
}

type fileStore struct {
	mu sync.RWMutex
	path string
	data storeData
}

func newFileStore(path string) (*fileStore, error) {
	if err := os.MkdirAll(filepath.Dir(path), 0700); err != nil { return nil, err }
	s := &fileStore{path:path, data:storeData{Orders:map[string]order{}, Accounts:map[string]account{}}}
	raw, err := os.ReadFile(path)
	if err != nil && !os.IsNotExist(err) { return nil, err }
	if err == nil {
		if err := json.Unmarshal(raw, &s.data); err != nil {
			// Backward compatibility with the original orders-only JSON map.
			var legacy map[string]order
			if legacyErr := json.Unmarshal(raw, &legacy); legacyErr != nil { return nil, err }
			s.data.Orders = legacy
		}
		if s.data.Orders == nil { s.data.Orders = map[string]order{} }
		if s.data.Accounts == nil { s.data.Accounts = map[string]account{} }
	}
	if s.data.PlanDurationDays == 0 { s.data.PlanDurationDays = 30 }
	if s.data.DeviceLimit == 0 { s.data.DeviceLimit = 3 }
	return s, nil
}

func (s *fileStore) put(o order) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	o.UpdatedAt = time.Now().UTC()
	if old, ok := s.data.Orders[o.PublicID]; ok {
		o.CreatedAt = old.CreatedAt
	} else if o.CreatedAt.IsZero() {
		o.CreatedAt = time.Now().UTC()
	}
	old, hadOld := s.data.Orders[o.PublicID]
	s.data.Orders[o.PublicID] = o
	if err := s.flushLocked(); err != nil {
		if hadOld { s.data.Orders[o.PublicID] = old } else { delete(s.data.Orders, o.PublicID) }
		return err
	}
	return nil
}

func (s *fileStore) get(id string) (order, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	o, ok := s.data.Orders[id]
	if !ok { return order{}, errNotFound }
	return o, nil
}

func (s *fileStore) putAccount(a account) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now().UTC()
	if old, ok := s.data.Accounts[a.Phone]; ok {
		if a.Username == "" { a.Username = old.Username }
		a.CreatedAt = old.CreatedAt
	} else if a.CreatedAt.IsZero() { a.CreatedAt = now }
	if a.Username != "" {
		a.Username = normalizeUsername(a.Username)
		if !validUsername(a.Username) { return errors.New("invalid username") }
		for phone, existing := range s.data.Accounts { if phone != a.Phone && normalizeUsername(existing.Username) == a.Username { return errors.New("username already exists") } }
	}
	a.UpdatedAt = now
	old, hadOld := s.data.Accounts[a.Phone]
	s.data.Accounts[a.Phone] = a
	if err := s.flushLocked(); err != nil {
		if hadOld { s.data.Accounts[a.Phone] = old } else { delete(s.data.Accounts, a.Phone) }
		return err
	}
	return nil
}


func (s *fileStore) putAccountWithPaymentExpiry(a account) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	now := time.Now().UTC()
	if old, ok := s.data.Accounts[a.Phone]; ok {
		if a.Username == "" { a.Username = old.Username }
		a.CreatedAt = old.CreatedAt
	} else if a.CreatedAt.IsZero() { a.CreatedAt = now }
	if a.Username != "" {
		a.Username = normalizeUsername(a.Username)
		if !validUsername(a.Username) { return errors.New("invalid username") }
		for phone, existing := range s.data.Accounts { if phone != a.Phone && normalizeUsername(existing.Username) == a.Username { return errors.New("username already exists") } }
	}
	a.UpdatedAt = now
	oldAccount, hadAccount := s.data.Accounts[a.Phone]
	oldExpiries := make(map[string]time.Time)
	for id, o := range s.data.Orders {
		if o.Phone == a.Phone && o.Status == "approved" {
			oldExpiries[id] = o.AccessExpiresAt
			o.AccessExpiresAt = a.ExpiresAt
			s.data.Orders[id] = o
		}
	}
	s.data.Accounts[a.Phone] = a
	if err := s.flushLocked(); err != nil {
		if hadAccount { s.data.Accounts[a.Phone] = oldAccount } else { delete(s.data.Accounts, a.Phone) }
		for id, expiry := range oldExpiries {
			o := s.data.Orders[id]
			o.AccessExpiresAt = expiry
			s.data.Orders[id] = o
		}
		return err
	}
	return nil
}

func (s *fileStore) promoteAccount(phone, actor, routerOSUserID string) (account, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	old, ok := s.data.Accounts[phone]
	if !ok { return account{}, errNotFound }
	if old.Role == "owner" { return account{}, errors.New("conta proprietária protegida") }
	if old.ProtectedFromPromotion { return account{}, errors.New("conta de teste deve permanecer cliente pagante") }
	if old.Role == "admin" { return account{}, errors.New("conta já é administradora") }
	updated := old
	updated.Role = "admin"
	updated.PromotedPreviousDisabled = old.Disabled
	updated.PromotedAt = time.Now().UTC()
	updated.PromotedBy = actor
	updated.Disabled = false
	updated.RouterOSUserID = routerOSUserID
	updated.UpdatedAt = time.Now().UTC()
	s.data.Accounts[phone] = updated
	if err := s.flushLocked(); err != nil { s.data.Accounts[phone] = old; return account{}, err }
	return updated, nil
}

func (s *fileStore) demoteAccount(phone string) (account, error) {
	s.mu.Lock()
	defer s.mu.Unlock()
	old, ok := s.data.Accounts[phone]
	if !ok { return account{}, errNotFound }
	if old.Role == "owner" { return account{}, errors.New("conta proprietária protegida") }
	if old.Role != "admin" { return account{}, errors.New("conta não é administradora") }
	updated := old
	updated.Role = "customer"
	updated.PromotedAt = time.Time{}
	updated.PromotedBy = ""
	updated.Disabled = old.PromotedPreviousDisabled || !old.ExpiresAt.After(time.Now().UTC())
	updated.PromotedPreviousDisabled = false
	updated.UpdatedAt = time.Now().UTC()
	s.data.Accounts[phone] = updated
	if err := s.flushLocked(); err != nil { s.data.Accounts[phone] = old; return account{}, err }
	return updated, nil
}

func (s *fileStore) getAccount(phone string) (account, bool) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	a, ok := s.data.Accounts[phone]
	return a, ok
}

func (s *fileStore) getAccountByUsername(username string) (account, bool) {
	username = normalizeUsername(username)
	if username == "" { return account{}, false }
	s.mu.RLock(); defer s.mu.RUnlock()
	for _, acct := range s.data.Accounts { if acct.Username != "" && normalizeUsername(acct.Username) == username { return acct, true } }
	return account{}, false
}

// Customers may authenticate with either their username or registered phone.
// Phone remains supported after username migration so existing habits and saved
// credentials continue working. Username lookup runs first for backward compatibility.
func (s *fileStore) getAccountForLogin(identifier string) (account, bool) {
	if acct, ok := s.getAccountByUsername(identifier); ok { return acct, true }
	phone := normalizePhone(identifier)
	if validPhone(phone) { if acct, ok := s.getAccount(phone); ok { return acct, true } }
	return account{}, false
}

// hasAccountEmail prevents two accounts from sharing the same login/contact
// email. Comparison is case-insensitive and ignores surrounding whitespace.
func (s *fileStore) hasAccountEmail(email string) bool {
	email = strings.TrimSpace(email)
	if email == "" { return false }
	s.mu.RLock()
	defer s.mu.RUnlock()
	for _, a := range s.data.Accounts {
		if strings.EqualFold(strings.TrimSpace(a.Email), email) { return true }
	}
	return false
}

func (s *fileStore) hasPendingPhone(phone string) bool {
	s.mu.RLock()
	defer s.mu.RUnlock()
	for _, o := range s.data.Orders {
		if o.Phone == phone && ((o.Status == "creating" && time.Since(o.CreatedAt) < time.Hour) || (o.Status == "pending" && time.Since(o.CreatedAt) < time.Hour) || (o.Status == "approved" && !o.Provisioned)) {
			return true
		}
	}
	return false
}


func (s *fileStore) latestRecoverableOrder(phone string) (order, error) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	var latest order
	found := false
	for _, o := range s.data.Orders {
		if o.Phone != phone || (o.Status != "creating" && o.Status != "pending" && o.Status != "approved") { continue }
		if !found || o.CreatedAt.After(latest.CreatedAt) {
			latest = o
			found = true
		}
	}
	if !found { return order{}, errNotFound }
	return latest, nil
}

func (s *fileStore) listOrders() []order {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]order, 0, len(s.data.Orders))
	for _, o := range s.data.Orders { out = append(out, o) }
	return out
}

func (s *fileStore) listAccounts() []account {
	s.mu.RLock()
	defer s.mu.RUnlock()
	out := make([]account, 0, len(s.data.Accounts))
	for _, a := range s.data.Accounts { out = append(out, a) }
	return out
}


func normalizeMAC(mac string) string {
	mac = strings.ToUpper(strings.TrimSpace(mac))
	mac = strings.ReplaceAll(mac, "-", ":")
	parts := strings.Split(mac, ":")
	if len(parts) != 6 { return "" }
	for _, part := range parts {
		if len(part) != 2 { return "" }
		if _, err := strconv.ParseUint(part, 16, 8); err != nil { return "" }
	}
	return strings.Join(parts, ":")
}


func (s *fileStore) upsertDevice(phone, mac, name string, now time.Time) (account, error) { return s.upsertDeviceWithLimit(phone, mac, name, now, 3) }

func (s *fileStore) upsertDeviceWithLimit(phone, mac, name string, now time.Time, limit int) (account, error) {
	mac = normalizeMAC(mac)
	if mac == "" { return account{}, errors.New("MAC inválido") }
	name = strings.TrimSpace(name)
	nameRunes := []rune(name)
	if len(nameRunes) > 48 { name = string(nameRunes[:48]) }

	s.mu.Lock()
	defer s.mu.Unlock()
	old, ok := s.data.Accounts[phone]
	if !ok { return account{}, errNotFound }
	acct := old
	acct.Devices = append([]registeredDevice(nil), old.Devices...)
	for i := range acct.Devices {
		if acct.Devices[i].MAC == mac {
			// Preserve customer-defined names across later logins.
			acct.Devices[i].LastSeen = now.UTC()
			s.data.Accounts[phone] = acct
			if err := s.flushLocked(); err != nil { s.data.Accounts[phone] = old; return account{}, err }
			return acct, nil
		}
	}
	if limit < 1 || limit > 3 { return old, errors.New("limite de dispositivos inválido") }
	if len(acct.Devices) >= limit { return old, fmt.Errorf("limite de %d dispositivos atingido", limit) }
	if name == "" { name = "Dispositivo " + strconv.Itoa(len(acct.Devices)+1) }
	acct.Devices = append(acct.Devices, registeredDevice{MAC:mac, Name:name, FirstSeen:now.UTC(), LastSeen:now.UTC()})
	s.data.Accounts[phone] = acct
	if err := s.flushLocked(); err != nil { s.data.Accounts[phone] = old; return account{}, err }
	return acct, nil
}

func (s *fileStore) renameDevice(phone, mac, name string, now time.Time) (account, error) {
	mac = normalizeMAC(mac)
	name = strings.TrimSpace(name)
	nameRunes := []rune(name)
	if mac == "" || len(nameRunes) == 0 || len(nameRunes) > 48 { return account{}, errors.New("dados do dispositivo inválidos") }
	s.mu.Lock()
	defer s.mu.Unlock()
	old, ok := s.data.Accounts[phone]
	if !ok { return account{}, errNotFound }
	acct := old
	acct.Devices = append([]registeredDevice(nil), old.Devices...)
	for i := range acct.Devices {
		if acct.Devices[i].MAC == mac {
			acct.Devices[i].Name = name
			acct.Devices[i].LastSeen = now.UTC()
			s.data.Accounts[phone] = acct
			if err := s.flushLocked(); err != nil { s.data.Accounts[phone] = old; return account{}, err }
			return acct, nil
		}
	}
	return account{}, errNotFound
}

func (s *fileStore) deleteDevice(phone, mac string) (account, error) {
	mac = normalizeMAC(mac)
	if mac == "" { return account{}, errNotFound }
	s.mu.Lock()
	defer s.mu.Unlock()
	old, ok := s.data.Accounts[phone]
	if !ok { return account{}, errNotFound }
	acct := old
	acct.Devices = append([]registeredDevice(nil), old.Devices...)
	for i := range acct.Devices {
		if acct.Devices[i].MAC == mac {
			acct.Devices = append(acct.Devices[:i], acct.Devices[i+1:]...)
			s.data.Accounts[phone] = acct
			if err := s.flushLocked(); err != nil { s.data.Accounts[phone] = old; return account{}, err }
			return acct, nil
		}
	}
	return account{}, errNotFound
}

func (s *fileStore) getMPTokenCipher() string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.data.MPTokenCipher
}


func (s *fileStore) getMPAccountID() int64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.data.MPAccountID
}

func (s *fileStore) setMPAccountID(accountID int64) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	old := s.data.MPAccountID
	s.data.MPAccountID = accountID
	if err := s.flushLocked(); err != nil {
		s.data.MPAccountID = old
		return err
	}
	return nil
}

// Rotates the current credential and, only when it is the same merchant
// account, updates still-reconcilable orders in one durable store write.
func (s *fileStore) setMPTokenInfo(ciphertext string, accountID int64) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	oldCipher, oldAccountID := s.data.MPTokenCipher, s.data.MPAccountID
	changedOrders := make(map[string]string)
	if oldAccountID != 0 && oldAccountID == accountID {
		for id, o := range s.data.Orders {
			if o.MPAccountID == accountID && (o.Status == "creating" || o.Status == "pending" || o.Status == "approved") {
				changedOrders[id] = o.MPTokenCipher
				o.MPTokenCipher = ciphertext
				s.data.Orders[id] = o
			}
		}
	}
	s.data.MPTokenCipher = ciphertext
	s.data.MPAccountID = accountID
	if err := s.flushLocked(); err != nil {
		s.data.MPTokenCipher, s.data.MPAccountID = oldCipher, oldAccountID
		for id, old := range changedOrders {
			o := s.data.Orders[id]
			o.MPTokenCipher = old
			s.data.Orders[id] = o
		}
		return err
	}
	return nil
}

func (s *fileStore) setMPTokenCipher(ciphertext string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	old := s.data.MPTokenCipher
	s.data.MPTokenCipher = ciphertext
	if err := s.flushLocked(); err != nil {
		s.data.MPTokenCipher = old
		return err
	}
	return nil
}

// Drop transient personal/payment presentation data after provisioning. The
// encrypted merchant credential remains while chargeback reconciliation may run.
func (s *fileStore) pruneSensitive(now time.Time) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	changed := false
	for id, o := range s.data.Orders {
		if o.Provisioned && (o.QRCode != "" || o.QRCodeBase64 != "" || o.TicketURL != "" || o.Email != "" || o.PasswordCipher != "") {
			o.QRCode = ""
			o.QRCodeBase64 = ""
			o.TicketURL = ""
			o.Email = ""
			o.PasswordCipher = ""
			o.UpdatedAt = now.UTC()
			s.data.Orders[id] = o
			changed = true
		}
		if (o.Status == "rejected" || o.Status == "expired" || o.Status == "refunded" || o.Status == "creation_failed") && now.Sub(o.UpdatedAt) > 30*24*time.Hour {
			if o.MPTokenCipher != "" { o.MPTokenCipher = ""; changed = true }
			if o.ProviderCredentialCipher != "" { o.ProviderCredentialCipher = ""; changed = true }
			if o.Phone != "" { o.Phone = ""; changed = true }
			s.data.Orders[id] = o
		}
		if o.Status == "approved" && !o.AccessExpiresAt.IsZero() && now.After(o.AccessExpiresAt.Add(180*24*time.Hour)) {
			if o.MPTokenCipher != "" { o.MPTokenCipher = ""; changed = true }
			if o.ProviderCredentialCipher != "" { o.ProviderCredentialCipher = ""; changed = true }
			if o.Phone != "" { o.Phone = ""; changed = true }
			s.data.Orders[id] = o
		}
	}
	if !changed { return nil }
	return s.flushLocked()
}

func (s *fileStore) flushLocked() error {
	raw, err := json.Marshal(s.data)
	if err != nil { return err }
	tmp := s.path + ".tmp"
	f, err := os.OpenFile(tmp, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, 0600)
	if err != nil { return err }
	if err := f.Chmod(0600); err != nil { _ = f.Close(); return err }
	if _, err := f.Write(raw); err != nil { _ = f.Close(); return err }
	if err := f.Sync(); err != nil { _ = f.Close(); return err }
	if err := f.Close(); err != nil { return err }
	if err := os.Rename(tmp, s.path); err != nil { return err }
	// Best-effort directory sync makes the atomic rename more durable after power loss.
	if dir, err := os.Open(filepath.Dir(s.path)); err == nil {
		_ = dir.Sync()
		_ = dir.Close()
	}
	return nil
}


// getPaymentProvider returns the configured gateway. Mercado Pago remains the
// default for existing installations created before multi-provider support.
func (s *fileStore) getPaymentProvider() string {
	s.mu.RLock()
	defer s.mu.RUnlock()
	if s.data.PaymentProvider == "" { return "mercadopago" }
	return s.data.PaymentProvider
}

func (s *fileStore) setPaymentProvider(provider string) error {
	if provider != "mercadopago" && provider != "infinitepay" {
		return errors.New("unsupported payment provider")
	}
	s.mu.Lock()
	defer s.mu.Unlock()
	old := s.data.PaymentProvider
	s.data.PaymentProvider = provider
	if err := s.flushLocked(); err != nil {
		s.data.PaymentProvider = old
		return err
	}
	return nil
}

func (s *fileStore) getInfinitePayConfig() (string, string) {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.data.InfinitePayHandle, s.data.InfinitePayKeyCipher
}

func (s *fileStore) setInfinitePayConfig(handle, keyCipher string) error {
	s.mu.Lock()
	defer s.mu.Unlock()
	oldHandle, oldCipher := s.data.InfinitePayHandle, s.data.InfinitePayKeyCipher
	s.data.InfinitePayHandle = strings.TrimSpace(handle)
	s.data.InfinitePayKeyCipher = keyCipher
	if err := s.flushLocked(); err != nil {
		s.data.InfinitePayHandle, s.data.InfinitePayKeyCipher = oldHandle, oldCipher
		return err
	}
	return nil
}


// getPriceCents returns the persisted commercial price, or zero when the
// installation has not yet initialized its plan settings.
func (s *fileStore) getPriceCents() int64 {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return s.data.PriceCents
}

func (s *fileStore) setPriceCents(price int64) error {
	if price < 100 || price > 100000000 { return errors.New("invalid plan price") }
	s.mu.Lock()
	defer s.mu.Unlock()
	oldPrice := s.data.PriceCents
	oldHistory := append([]planPriceChange(nil), s.data.PriceHistory...)
	if oldPrice != price {
		s.data.PriceCents = price
		s.data.PriceHistory = append(s.data.PriceHistory, planPriceChange{PriceCents:price, ChangedAt:time.Now().UTC()})
		if len(s.data.PriceHistory) > 50 { s.data.PriceHistory = append([]planPriceChange(nil), s.data.PriceHistory[len(s.data.PriceHistory)-50:]...) }
	}
	if err := s.flushLocked(); err != nil {
		s.data.PriceCents = oldPrice
		s.data.PriceHistory = oldHistory
		return err
	}
	return nil
}

func (s *fileStore) getPriceHistory() []planPriceChange {
	s.mu.RLock()
	defer s.mu.RUnlock()
	return append([]planPriceChange(nil), s.data.PriceHistory...)
}

func (s *fileStore) getPlanDurationDays() int { if s == nil { return 30 }; s.mu.RLock(); defer s.mu.RUnlock(); if s.data.PlanDurationDays < 1 { return 30 }; return s.data.PlanDurationDays }
func (s *fileStore) getDeviceLimit() int { if s == nil { return 3 }; s.mu.RLock(); defer s.mu.RUnlock(); if s.data.DeviceLimit < 1 { return 3 }; return s.data.DeviceLimit }
func (s *fileStore) setCommercialSettings(days, devices int) error {
 if days < 1 || days > 365 || devices < 1 || devices > 3 { return errors.New("invalid commercial settings") }
 s.mu.Lock(); defer s.mu.Unlock()
 oldDays, oldDevices := s.data.PlanDurationDays, s.data.DeviceLimit
 s.data.PlanDurationDays, s.data.DeviceLimit = days, devices
 if err := s.flushLocked(); err != nil { s.data.PlanDurationDays, s.data.DeviceLimit = oldDays, oldDevices; return err }
 return nil
}
