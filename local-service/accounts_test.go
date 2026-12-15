package main

import (
	"context"
	"bytes"
	"encoding/json"
	"encoding/pem"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"testing"
	"time"
)

func TestCustomerCanRegisterWithoutInternetEntitlementAndLoginDashboard(t *testing.T) {
	server:=httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){
		w.Header().Set("Content-Type","application/json")
		switch r.URL.Path {
		case "/ip/hotspot/user","/ip/hotspot/active":
			_,_=w.Write([]byte("[]"))
		default:
			http.NotFound(w,r)
		}
	}))
	defer server.Close()
	cert:=pem.EncodeToMemory(&pem.Block{Type:"CERTIFICATE",Bytes:server.Certificate().Raw})
	caPath:=filepath.Join(t.TempDir(),"router-ca.pem")
	if err:=os.WriteFile(caPath,cert,0600);err!=nil{t.Fatal(err)}
	router,err:=newRouterOSClient(server.URL,"svc","secret",caPath)
	if err!=nil{t.Fatal(err)}
	vault,err:=newPasswordVault("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=")
	if err!=nil{t.Fatal(err)}
	store,err:=newFileStore(filepath.Join(t.TempDir(),"state.json"))
	if err!=nil{t.Fatal(err)}
	a:=&app{router:router,vault:vault,store:store,deviceLimiter:newRateLimiter(20,time.Minute)}
	registerBody,_:=json.Marshal(registerAccountRequest{Name:"Cliente de Teste",Username:"cliente.teste",Phone:"51999998888",Email:"cliente@example.com",Password:"password-123"})
	req:=httptest.NewRequest(http.MethodPost,"https://portal.example/api/v1/accounts/register",bytes.NewReader(registerBody))
	req.RemoteAddr="192.0.2.10:12345"
	rec:=httptest.NewRecorder()
	a.registerAccount(rec,req)
	if rec.Code!=http.StatusCreated{t.Fatalf("register status=%d body=%s",rec.Code,rec.Body.String())}
	acct,ok:=store.getAccount("51999998888")
	if !ok||acct.Name!="Cliente de Teste"||!acct.Disabled||!acct.ExpiresAt.IsZero(){t.Fatalf("new account must not receive internet entitlement: %+v",acct)}
	duplicateEmail,_:=json.Marshal(registerAccountRequest{Name:"Outra Pessoa",Username:"outra.pessoa",Phone:"51999997777",Email:"CLIENTE@example.com",Password:"password-456"})
	duplicateReq:=httptest.NewRequest(http.MethodPost,"https://portal.example/api/v1/accounts/register",bytes.NewReader(duplicateEmail))
	duplicateReq.RemoteAddr="192.0.2.11:12345"
	duplicateRec:=httptest.NewRecorder()
	a.registerAccount(duplicateRec,duplicateReq)
	if duplicateRec.Code!=http.StatusConflict { t.Fatalf("duplicate email status=%d body=%s",duplicateRec.Code,duplicateRec.Body.String()) }

	loginBody,_:=json.Marshal(map[string]string{"username":"cliente.teste","password":"password-123"})
	req=httptest.NewRequest(http.MethodPost,"https://portal.example/api/v1/accounts/dashboard",bytes.NewReader(loginBody))
	req.RemoteAddr="192.0.2.10:12345"
	rec=httptest.NewRecorder()
	a.accountDashboard(rec,req)
	if rec.Code!=http.StatusOK{t.Fatalf("dashboard status=%d body=%s",rec.Code,rec.Body.String())}
	var dashboard map[string]any
	if err:=json.Unmarshal(rec.Body.Bytes(),&dashboard);err!=nil{t.Fatal(err)}
	if dashboard["status"]!="no_plan"{t.Fatalf("new account dashboard status=%v",dashboard["status"])}
	if dashboard["name"]!="Cliente de Teste"{t.Fatalf("dashboard name=%v",dashboard["name"])}

	// Phone login must continue working even after a username has been added.
	phoneLoginBody,_:=json.Marshal(map[string]string{"username":"(51) 99999-8888","password":"password-123"})
	phoneLoginReq:=httptest.NewRequest(http.MethodPost,"https://portal.example/api/v1/accounts/dashboard",bytes.NewReader(phoneLoginBody))
	phoneLoginReq.RemoteAddr="192.0.2.10:12345"
	phoneLoginRec:=httptest.NewRecorder()
	a.accountDashboard(phoneLoginRec,phoneLoginReq)
	if phoneLoginRec.Code!=http.StatusOK { t.Fatalf("phone login status=%d body=%s",phoneLoginRec.Code,phoneLoginRec.Body.String()) }
	loginBody,_=json.Marshal(map[string]string{"username":"cliente.teste","password":"incorrect-password"})
	req=httptest.NewRequest(http.MethodPost,"https://portal.example/api/v1/accounts/dashboard",bytes.NewReader(loginBody))
	req.RemoteAddr="192.0.2.10:12345"
	rec=httptest.NewRecorder()
	a.accountDashboard(rec,req)
	if rec.Code!=http.StatusUnauthorized{t.Fatalf("wrong password status=%d",rec.Code)}
}


func TestAdminCanStoreAndSelectInfinitePayWithoutExposingKey(t *testing.T) {
	store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
	if err != nil { t.Fatal(err) }
	vault, err := newPasswordVault("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=")
	if err != nil { t.Fatal(err) }
	payments := &paymentClient{}
	a := &app{store:store, vault:vault, payments:payments}
	body := bytes.NewBufferString(`{"handle":"$ernestonet","api_key":"inchk_secret_test_key"}`)
	req := httptest.NewRequest(http.MethodPost, "https://portal.example/admin/api/infinitepay", body)
	req.Header.Set("Origin", "https://portal.example")
	req.RemoteAddr = "192.0.2.10:12345"
	rec := httptest.NewRecorder()
	a.adminSetInfinitePay(rec, req)
	if rec.Code != http.StatusOK { t.Fatalf("setup status=%d body=%s", rec.Code, rec.Body.String()) }
	if store.getPaymentProvider() != "infinitepay" || payments.currentProvider() != "infinitepay" { t.Fatal("InfinitePay should be selected after configuration") }
	handle, cipher := store.getInfinitePayConfig()
	if handle != "ernestonet" || cipher == "" || cipher == "inchk_secret_test_key" { t.Fatalf("credential was not encrypted: handle=%q cipher=%q", handle, cipher) }
	key, err := vault.open(cipher)
	if err != nil || key != "inchk_secret_test_key" { t.Fatal("stored InfinitePay key could not be decrypted") }
	if contains(rec.Body.String(), "inchk_secret_test_key") { t.Fatal("API key leaked in admin response") }
}

func TestAdminPromotionPreservesPaidEntitlementAndPreviousBlockState(t *testing.T) {
 store,err:=newFileStore(filepath.Join(t.TempDir(),"state.json"));if err!=nil{t.Fatal(err)}
 expiry:=time.Now().UTC().Add(10*24*time.Hour).Truncate(time.Second)
 a:=account{Phone:"55511112222",PasswordCipher:"cipher",Disabled:true,ExpiresAt:expiry,LastPaymentID:"paid-1",Grants:[]paymentGrant{{PaymentID:"paid-1",ApprovedAt:time.Now().UTC(),DurationHours:30*24}}}
 if err:=store.putAccount(a);err!=nil{t.Fatal(err)}
 promoted,err:=store.promoteAccount(a.Phone,"55599990000","*A1");if err!=nil{t.Fatal(err)}
 if promoted.Role!="admin"||promoted.Disabled||!promoted.ExpiresAt.Equal(expiry)||promoted.LastPaymentID!="paid-1"||len(promoted.Grants)!=1||!promoted.PromotedPreviousDisabled||promoted.RouterOSUserID!="*A1"{t.Fatalf("promotion did not preserve entitlements and record prior block: %+v",promoted)}
 persisted,ok:=store.getAccount(a.Phone);if !ok||persisted.Role!="admin"{t.Fatal("promotion was not persisted")}
 owner:=account{Phone:"55500000000",Role:"owner",PasswordCipher:"cipher"}
 if err:=store.putAccount(owner);err!=nil{t.Fatal(err)}
 if _,err:=store.demoteAccount(owner.Phone);err==nil{t.Fatal("owner demotion must be rejected")}
 demoted,err:=store.demoteAccount(a.Phone);if err!=nil{t.Fatal(err)}
 if demoted.Role!="customer"||!demoted.Disabled||!demoted.ExpiresAt.Equal(expiry)||len(demoted.Grants)!=1||demoted.PromotedPreviousDisabled{t.Fatalf("demotion did not restore prior blocked state and paid entitlement: %+v",demoted)}
}

func TestDemotingPromotedAdminRestoresStillValidPaidPlan(t *testing.T) {
 store,err:=newFileStore(filepath.Join(t.TempDir(),"state.json"));if err!=nil{t.Fatal(err)}
 expiry:=time.Now().UTC().Add(5*24*time.Hour)
 a:=account{Phone:"55522223333",PasswordCipher:"cipher",ExpiresAt:expiry,Grants:[]paymentGrant{{PaymentID:"paid-2",ApprovedAt:time.Now().UTC(),DurationHours:30*24}}}
 if err:=store.putAccount(a);err!=nil{t.Fatal(err)}
 if _,err:=store.promoteAccount(a.Phone,"55599990000","*A2");err!=nil{t.Fatal(err)}
 demoted,err:=store.demoteAccount(a.Phone);if err!=nil{t.Fatal(err)}
 if demoted.Disabled||demoted.Role!="customer"||!demoted.ExpiresAt.Equal(expiry){t.Fatalf("valid paid entitlement was not restored: %+v",demoted)}
}


func TestPromotedAdminGetsRouterOSHotspotUserAndRetainsPaidTime(t *testing.T) {
 var created map[string]string
 server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
  w.Header().Set("Content-Type", "application/json")
  switch {
  case r.Method == http.MethodGet && r.URL.Path == "/ip/hotspot/user":
   _, _ = w.Write([]byte("[]"))
  case r.Method == http.MethodPut && r.URL.Path == "/ip/hotspot/user":
   _ = json.NewDecoder(r.Body).Decode(&created)
   _, _ = w.Write([]byte("{\".id\":\"*A1\"}"))
  default:
   http.Error(w, "unexpected route", http.StatusNotFound)
  }
 }))
 defer server.Close()
 cert := pem.EncodeToMemory(&pem.Block{Type:"CERTIFICATE", Bytes:server.Certificate().Raw})
 caPath := filepath.Join(t.TempDir(), "router-ca.pem")
 if err := os.WriteFile(caPath, cert, 0600); err != nil { t.Fatal(err) }
 router, err := newRouterOSClient(server.URL, "svc", "secret", caPath)
 if err != nil { t.Fatal(err) }
 vault, err := newPasswordVault("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=")
 if err != nil { t.Fatal(err) }
 cipher, err := vault.seal("customer-password")
 if err != nil { t.Fatal(err) }
 store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
 if err != nil { t.Fatal(err) }
 expiry := time.Now().UTC().Add(12*24*time.Hour)
 target := account{Phone:"55511112222", Name:"Cliente", PasswordCipher:cipher, ExpiresAt:expiry, Grants:[]paymentGrant{{PaymentID:"paid-before-promotion", ApprovedAt:time.Now().UTC(), DurationHours:30*24}}}
 if err := store.putAccount(target); err != nil { t.Fatal(err) }
 a := &app{router:router, vault:vault, store:store, profile:"plano-30d", ownerPhone:"55599990000"}
 body := bytes.NewBufferString(`{"phone":"55511112222"}`)
 req := httptest.NewRequest(http.MethodPost, "https://portal.example/admin/api/accounts/promote", body)
 req.Header.Set("Origin", "https://portal.example")
 req = req.WithContext(context.WithValue(req.Context(), adminIdentityKey{}, adminIdentity{Phone:"55599990000", Role:"owner"}))
 rec := httptest.NewRecorder()
 a.adminPromoteAccount(rec, req)
 if rec.Code != http.StatusOK { t.Fatalf("promote status=%d body=%s", rec.Code, rec.Body.String()) }
 got, ok := store.getAccount(target.Phone)
 if !ok || got.Role!="admin" || got.Disabled || got.RouterOSUserID!="*A1" || !got.ExpiresAt.Equal(expiry) || len(got.Grants)!=1 { t.Fatalf("unexpected promoted account: %+v", got) }
 if created["name"]!=target.Phone || created["disabled"]!="false" || created["comment"]!="ErnestoNet admin free access" { t.Fatalf("RouterOS user not provisioned as free admin: %+v", created) }
}

func TestDemotingAdminDisablesAndDisconnectsRouterOSUserWithoutPaidPlan(t *testing.T) {
 var patched bool
 server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
  w.Header().Set("Content-Type", "application/json")
  switch {
  case r.Method == http.MethodPatch && r.URL.Path == "/ip/hotspot/user/*A1":
   var body map[string]string
   _ = json.NewDecoder(r.Body).Decode(&body)
   patched = body["disabled"]=="true"
   w.WriteHeader(http.StatusNoContent)
  case r.Method == http.MethodGet && r.URL.Path == "/ip/hotspot/active":
   _, _ = w.Write([]byte("[]"))
  case r.Method == http.MethodGet && r.URL.Path == "/ip/hotspot/cookie":
   _, _ = w.Write([]byte("[]"))
  default:
   http.Error(w, "unexpected route", http.StatusNotFound)
  }
 }))
 defer server.Close()
 cert := pem.EncodeToMemory(&pem.Block{Type:"CERTIFICATE", Bytes:server.Certificate().Raw})
 caPath := filepath.Join(t.TempDir(), "router-ca.pem")
 if err := os.WriteFile(caPath, cert, 0600); err != nil { t.Fatal(err) }
 router, err := newRouterOSClient(server.URL, "svc", "secret", caPath)
 if err != nil { t.Fatal(err) }
 store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
 if err != nil { t.Fatal(err) }
 target := account{Phone:"55511112222", Role:"admin", PasswordCipher:"cipher", RouterOSUserID:"*A1"}
 if err := store.putAccount(target); err != nil { t.Fatal(err) }
 a := &app{router:router, store:store, ownerPhone:"55599990000"}
 body := bytes.NewBufferString(`{"phone":"55511112222"}`)
 req := httptest.NewRequest(http.MethodPost, "https://portal.example/admin/api/accounts/demote", body)
 req.Header.Set("Origin", "https://portal.example")
 req = req.WithContext(context.WithValue(req.Context(), adminIdentityKey{}, adminIdentity{Phone:"55599990000", Role:"owner"}))
 rec := httptest.NewRecorder()
 a.adminDemoteAccount(rec, req)
 if rec.Code != http.StatusOK { t.Fatalf("demote status=%d body=%s", rec.Code, rec.Body.String()) }
 got, ok := store.getAccount(target.Phone)
 if !ok || got.Role!="customer" || !got.Disabled { t.Fatalf("demotion did not revoke free access: %+v", got) }
 if !patched { t.Fatal("RouterOS Hotspot user was not disabled") }
}

func TestPromotedAdminCanUseHotspotDashboardWithoutExpiry(t *testing.T) {
 server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
  w.Header().Set("Content-Type", "application/json")
  switch {
  case r.Method == http.MethodGet && r.URL.Path == "/ip/hotspot/active":
   _, _ = w.Write([]byte("[{\".id\":\"*A1\",\"user\":\"55511112222\",\"address\":\"192.0.2.20\",\"mac-address\":\"AA:BB:CC:DD:EE:FF\"}]"))
  case r.Method == http.MethodGet && r.URL.Path == "/ip/dhcp-server/lease":
   _, _ = w.Write([]byte("[]"))
  default:
   http.Error(w, "unexpected route", http.StatusNotFound)
  }
 }))
 defer server.Close()
 cert := pem.EncodeToMemory(&pem.Block{Type:"CERTIFICATE", Bytes:server.Certificate().Raw})
 caPath := filepath.Join(t.TempDir(), "router-ca.pem")
 if err := os.WriteFile(caPath, cert, 0600); err != nil { t.Fatal(err) }
 router, err := newRouterOSClient(server.URL, "svc", "secret", caPath)
 if err != nil { t.Fatal(err) }
 store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
 if err != nil { t.Fatal(err) }
 acct := account{Phone:"55511112222", Role:"admin", PasswordCipher:"cipher", Devices:[]registeredDevice{{MAC:"AA:BB:CC:DD:EE:FF",Name:"Celular"}}}
 if err := store.putAccount(acct); err != nil { t.Fatal(err) }
 a := &app{router:router, store:store, deviceLimiter:newRateLimiter(20,time.Minute)}
 body := bytes.NewBufferString(`{"phone":"55511112222","ip":"192.0.2.20"}`)
 req := httptest.NewRequest(http.MethodPost, "https://portal.example/api/v1/dashboard/session", body)
 rec := httptest.NewRecorder()
 a.customerDashboard(rec, req)
 if rec.Code != http.StatusOK { t.Fatalf("customer dashboard status=%d body=%s", rec.Code, rec.Body.String()) }
 var dashboard map[string]any
 if err := json.Unmarshal(rec.Body.Bytes(), &dashboard); err != nil { t.Fatal(err) }
 if dashboard["free_access"] != true || dashboard["status"] != "active" { t.Fatalf("free admin dashboard data incorrect: %+v", dashboard) }

 registerBody, _ := json.Marshal(deviceSessionRequest{Phone:"55511112222", IP:"192.0.2.20"})
 registerReq := httptest.NewRequest(http.MethodPost, "https://portal.example/api/v1/devices/register-session", bytes.NewReader(registerBody))
 registerRec := httptest.NewRecorder()
 a.registerSessionDevice(registerRec, registerReq)
 if registerRec.Code != http.StatusOK { t.Fatalf("admin device registration status=%d body=%s", registerRec.Code, registerRec.Body.String()) }
}


func TestPrimaryOwnerRegistrationCreatesFreeRouterOSUser(t *testing.T) {
 var created map[string]string
 server := httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
  w.Header().Set("Content-Type", "application/json")
  switch {
  case r.Method == http.MethodGet && r.URL.Path == "/ip/hotspot/user":
   _, _ = w.Write([]byte("[]"))
  case r.Method == http.MethodPut && r.URL.Path == "/ip/hotspot/user":
   _ = json.NewDecoder(r.Body).Decode(&created)
   _, _ = w.Write([]byte("{\".id\":\"*OWN\"}"))
  default:
   http.Error(w, "unexpected route", http.StatusNotFound)
  }
 }))
 defer server.Close()
 cert := pem.EncodeToMemory(&pem.Block{Type:"CERTIFICATE", Bytes:server.Certificate().Raw})
 caPath := filepath.Join(t.TempDir(), "router-ca.pem")
 if err := os.WriteFile(caPath, cert, 0600); err != nil { t.Fatal(err) }
 router, err := newRouterOSClient(server.URL, "svc", "secret", caPath)
 if err != nil { t.Fatal(err) }
 vault, err := newPasswordVault("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=")
 if err != nil { t.Fatal(err) }
 store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
 if err != nil { t.Fatal(err) }
 ownerPhone := "55599990000"
 a := &app{router:router, vault:vault, store:store, ownerPhone:ownerPhone, profile:"plano-30d", deviceLimiter:newRateLimiter(20,time.Minute)}
 body, _ := json.Marshal(registerAccountRequest{Name:"Proprietária",Username:"proprietaria",Phone:ownerPhone,Email:"owner@example.com",Password:"owner-password"})
 req := httptest.NewRequest(http.MethodPost, "https://portal.example/api/v1/accounts/register", bytes.NewReader(body))
 rec := httptest.NewRecorder()
 a.registerAccount(rec, req)
 if rec.Code != http.StatusCreated { t.Fatalf("owner registration status=%d body=%s", rec.Code, rec.Body.String()) }
 got, ok := store.getAccount(ownerPhone)
 if !ok || got.Role!="owner" || got.Disabled || got.RouterOSUserID!="*OWN" { t.Fatalf("owner account not provisioned: %+v", got) }
 if created["comment"]!="ErnestoNet owner free access" || created["disabled"]!="false" { t.Fatalf("owner Hotspot user not configured for free access: %+v", created) }
}

func TestUsernameLookupIsCaseInsensitiveUniqueAndPhoneLoginRemainsAvailable(t *testing.T) {
	store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
	if err != nil { t.Fatal(err) }
	first := account{Phone:"51999990001", Username:"ErnestoTeste", PasswordCipher:"cipher"}
	if err := store.putAccount(first); err != nil { t.Fatal(err) }
	got, ok := store.getAccountForLogin("ernestoteste")
	if !ok || got.Phone != first.Phone || got.Username != "ernestoteste" { t.Fatalf("username lookup failed: %+v, %v", got, ok) }
	if err := store.putAccount(account{Phone:"51999990002", Username:"ERNESTOTESTE", PasswordCipher:"cipher"}); err == nil {
		t.Fatal("case-insensitive duplicate username must be rejected")
	}
	legacy := account{Phone:"51999990003", PasswordCipher:"cipher"}
	if err := store.putAccount(legacy); err != nil { t.Fatal(err) }
	if got, ok := store.getAccountForLogin(legacy.Phone); !ok || got.Phone != legacy.Phone {
		t.Fatal("legacy account without username must remain accessible during migration")
	}
	if got, ok := store.getAccountForLogin("51999990001"); !ok || got.Phone != first.Phone {
		t.Fatal("registered phone must remain a valid login after username is set")
	}
}

func TestLegacyAccountCanClaimUsernameOnceWithPassword(t *testing.T) {
	vault, err := newPasswordVault("MDEyMzQ1Njc4OWFiY2RlZjAxMjM0NTY3ODlhYmNkZWY=")
	if err != nil { t.Fatal(err) }
	cipher, err := vault.seal("legacy-password")
	if err != nil { t.Fatal(err) }
	store, err := newFileStore(filepath.Join(t.TempDir(), "state.json"))
	if err != nil { t.Fatal(err) }
	legacy := account{Phone:"51999990004", PasswordCipher:cipher, Disabled:true}
	if err := store.putAccount(legacy); err != nil { t.Fatal(err) }
	a := &app{store:store, vault:vault, deviceLimiter:newRateLimiter(20,time.Minute)}
	body, _ := json.Marshal(setAccountUsernameRequest{Phone:legacy.Phone, Username:"cliente.migrado", Password:"legacy-password"})
	req := httptest.NewRequest(http.MethodPost,"https://portal.example/api/v1/accounts/username",bytes.NewReader(body))
	req.RemoteAddr="192.0.2.30:12345"
	rec := httptest.NewRecorder()
	a.setAccountUsername(rec,req)
	if rec.Code!=http.StatusOK { t.Fatalf("claim status=%d body=%s",rec.Code,rec.Body.String()) }
	got,ok:=store.getAccountForLogin("CLIENTE.MIGRADO")
	if !ok || got.Phone!=legacy.Phone { t.Fatalf("username was not persisted: %+v",got) }
	req=httptest.NewRequest(http.MethodPost,"https://portal.example/api/v1/accounts/username",bytes.NewReader(body))
	req.RemoteAddr="192.0.2.30:12345"
	rec=httptest.NewRecorder()
	a.setAccountUsername(rec,req)
	if rec.Code!=http.StatusConflict { t.Fatalf("second claim should be rejected, got %d: %s",rec.Code,rec.Body.String()) }
}
