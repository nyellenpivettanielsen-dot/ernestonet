package main

import (
	"crypto/tls"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"strconv"
	"testing"
	"time"
)

func TestLoginCreatesSecureSession(t *testing.T) {
	a:=&app{cfg:config{adminUser:"admin",adminPass:"a-very-long-test-password"},sessions:newSessionStore()}
	r:=httptest.NewRequest(http.MethodPost,"https://router.local/api/v1/session/login",strings.NewReader(`{"username":"admin","password":"a-very-long-test-password"}`))
	r.TLS=&tls.ConnectionState{};r.Host="router.local";r.RemoteAddr="192.168.88.20:1234";r.Header.Set("Origin","https://router.local");r.Header.Set("Content-Type","application/json")
	w:=httptest.NewRecorder();a.login(w,r)
	if w.Code!=http.StatusOK {t.Fatalf("login status=%d body=%s",w.Code,w.Body.String())}
	cookies:=w.Result().Cookies();if len(cookies)!=1||cookies[0].Name!=sessionCookie{t.Fatalf("session cookie missing: %#v",cookies)}
	c:=cookies[0];if !c.Secure||!c.HttpOnly||c.SameSite!=http.SameSiteStrictMode{t.Fatalf("cookie flags not secure: %#v",c)}
	var result struct{Authenticated bool `json:"authenticated"`;CSRF string `json:"csrf_token"`}
	if err:=json.Unmarshal(w.Body.Bytes(),&result);err!=nil{t.Fatal(err)}
	if !result.Authenticated||result.CSRF==""{t.Fatal("login response missing session state")}
	if _,ok:=a.sessions.valid(c.Value,time.Now());!ok{t.Fatal("issued session is not valid")}
}
func TestLoginRejectsCrossOrigin(t *testing.T) {
	a:=&app{cfg:config{adminUser:"admin",adminPass:"long-enough-password"},sessions:newSessionStore()}
	r:=httptest.NewRequest(http.MethodPost,"https://router.local/api/v1/session/login",strings.NewReader(`{"username":"admin","password":"long-enough-password"}`))
	r.TLS=&tls.ConnectionState{};r.Host="router.local";r.RemoteAddr="192.168.88.20:1234";r.Header.Set("Origin","https://attacker.example");r.Header.Set("Content-Type","application/json")
	w:=httptest.NewRecorder();a.login(w,r)
	if w.Code!=http.StatusForbidden{t.Fatalf("expected 403, got %d",w.Code)}
}
func TestLoginThrottlesRepeatedFailures(t *testing.T) {
	a:=&app{cfg:config{adminUser:"admin",adminPass:"long-enough-password"},sessions:newSessionStore()}
	for i:=0;i<loginMaxFailures;i++ {
		r:=httptest.NewRequest(http.MethodPost,"https://router.local/api/v1/session/login",strings.NewReader(`{"username":"admin","password":"wrong"}`))
		r.TLS=&tls.ConnectionState{};r.Host="router.local";r.RemoteAddr="192.168.88.20:1234";r.Header.Set("Origin","https://router.local");r.Header.Set("Content-Type","application/json")
		w:=httptest.NewRecorder();a.login(w,r)
		if w.Code!=http.StatusUnauthorized{t.Fatalf("attempt %d: expected 401, got %d",i+1,w.Code)}
	}
	r:=httptest.NewRequest(http.MethodPost,"https://router.local/api/v1/session/login",strings.NewReader(`{"username":"admin","password":"long-enough-password"}`))
	r.TLS=&tls.ConnectionState{};r.Host="router.local";r.RemoteAddr="192.168.88.20:1234";r.Header.Set("Origin","https://router.local");r.Header.Set("Content-Type","application/json")
	w:=httptest.NewRecorder();a.login(w,r)
	if w.Code!=http.StatusTooManyRequests{t.Fatalf("expected 429 after repeated failures, got %d",w.Code)}
}
func TestUnsafeSessionRequestRequiresCSRF(t *testing.T) {
	store:=newSessionStore();token,csrf,err:=store.create(time.Now());if err!=nil{t.Fatal(err)}
	a:=&app{sessions:store}
	handler:=a.session(http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){w.WriteHeader(http.StatusNoContent)}))
	for _,tc:=range []struct{name,origin,csrf string;want int}{{"missing csrf","https://router.local","",http.StatusForbidden},{"wrong origin","https://evil.local",csrf,http.StatusForbidden},{"valid","https://router.local",csrf,http.StatusNoContent}} {
		t.Run(tc.name,func(t *testing.T){
			r:=httptest.NewRequest(http.MethodPost,"https://router.local/api/v1/session/logout",nil);r.Host="router.local";r.AddCookie(&http.Cookie{Name:sessionCookie,Value:token});r.Header.Set("Origin",tc.origin);r.Header.Set("X-CSRF-Token",tc.csrf)
			w:=httptest.NewRecorder();handler.ServeHTTP(w,r);if w.Code!=tc.want{t.Fatalf("want %d, got %d",tc.want,w.Code)}
		})
	}
}

func TestSecureNetworkRequiresTLSAndPrivateCIDR(t *testing.T) {
	nets,err:=parseNetworks("192.168.88.0/24");if err!=nil{t.Fatal(err)}
	h:=secureNetwork(nets,http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){w.WriteHeader(http.StatusNoContent)}))
	cases:=[]struct{name,remote string;tls bool;want int}{{"plain HTTP","192.168.88.10:443",false,http.StatusUpgradeRequired},{"public source","8.8.8.8:443",true,http.StatusNotFound},{"LAN HTTPS","192.168.88.10:443",true,http.StatusNoContent}}
	for _,tc:=range cases{t.Run(tc.name,func(t *testing.T){scheme:="https";if !tc.tls{scheme="http"};r:=httptest.NewRequest(http.MethodGet,scheme+"://router.local/",nil);r.RemoteAddr=tc.remote;w:=httptest.NewRecorder();h.ServeHTTP(w,r);if w.Code!=tc.want{t.Fatalf("want %d, got %d",tc.want,w.Code)}})}
}

func TestLoginAttemptStoreHasHardMemoryBound(t *testing.T) {
	store:=newSessionStore();now:=time.Now()
	for i:=0;i<4096;i++ {store.attempts[strconv.Itoa(i)]=loginAttempt{windowStart:now}}
	store.failed("new-private-ip",now)
	if len(store.attempts)!=4096 {t.Fatalf("attempt map exceeded cap: %d",len(store.attempts))}
	if !store.locked("new-private-ip",now) {t.Fatal("overflow should temporarily block new login sources")}
}
