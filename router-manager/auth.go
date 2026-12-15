package main

import (
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"encoding/json"
	"errors"
	"io"
	"net"
	"net/http"
	"strings"
	"sync"
	"time"
)

const (
	sessionCookie = "ernestonet_session"
	sessionTTL = 8 * time.Hour
	loginWindow = 5 * time.Minute
	loginMaxFailures = 5
)

type sessionRecord struct {
	csrf string
	expires time.Time
}
type loginAttempt struct {
	windowStart time.Time
	failures int
	blockedUntil time.Time
}
type sessionStore struct {
	mu sync.Mutex
	sessions map[[32]byte]sessionRecord
	attempts map[string]loginAttempt
	overflowBlockedUntil time.Time
}
func newSessionStore() *sessionStore {
	return &sessionStore{sessions:make(map[[32]byte]sessionRecord),attempts:make(map[string]loginAttempt)}
}
func randomToken() (string,error) {
	b:=make([]byte,32)
	if _,err:=rand.Read(b);err!=nil{return "",err}
	return base64.RawURLEncoding.EncodeToString(b),nil
}
func tokenKey(token string)([32]byte,bool) {
	b,err:=base64.RawURLEncoding.DecodeString(token)
	if err!=nil||len(b)!=32{return [32]byte{},false}
	return sha256.Sum256(b),true
}
func remoteIP(remote string) string {
	host,_,err:=net.SplitHostPort(remote);if err==nil{return host}
	return strings.Trim(remote,"[]")
}
func (s *sessionStore) locked(ip string,now time.Time) bool {
	s.mu.Lock();defer s.mu.Unlock()
	if now.Before(s.overflowBlockedUntil){return true}
	a,ok:=s.attempts[ip];return ok&&now.Before(a.blockedUntil)
}
func (s *sessionStore) failed(ip string,now time.Time) {
	s.mu.Lock();defer s.mu.Unlock()
	for key,entry:=range s.attempts {if now.Sub(entry.windowStart)>2*loginWindow&&!now.Before(entry.blockedUntil){delete(s.attempts,key)}}
	if _,exists:=s.attempts[ip];!exists&&len(s.attempts)>=4096 {s.overflowBlockedUntil=now.Add(loginWindow);return}
	a:=s.attempts[ip]
	if a.windowStart.IsZero()||now.Sub(a.windowStart)>loginWindow {a=loginAttempt{windowStart:now}}
	a.failures++
	if a.failures>=loginMaxFailures {a.blockedUntil=now.Add(loginWindow)}
	s.attempts[ip]=a
}
func (s *sessionStore) succeeded(ip string) {
	s.mu.Lock();defer s.mu.Unlock();delete(s.attempts,ip)
}
func (s *sessionStore) create(now time.Time)(string,string,error) {
	token,err:=randomToken();if err!=nil{return "","",err}
	csrf,err:=randomToken();if err!=nil{return "","",err}
	key,ok:=tokenKey(token);if !ok{return "","",errors.New("falha ao criar sessão")}
	s.mu.Lock();defer s.mu.Unlock()
	for k,v:=range s.sessions {if !now.Before(v.expires){delete(s.sessions,k)}}
	if len(s.sessions)>=256{return "","",errors.New("limite de sessões simultâneas atingido")}
	s.sessions[key]=sessionRecord{csrf:csrf,expires:now.Add(sessionTTL)}
	return token,csrf,nil
}
func (s *sessionStore) valid(token string,now time.Time)(sessionRecord,bool) {
	key,ok:=tokenKey(token);if !ok{return sessionRecord{},false}
	s.mu.Lock();defer s.mu.Unlock()
	v,ok:=s.sessions[key];if !ok{return sessionRecord{},false}
	if !now.Before(v.expires){delete(s.sessions,key);return sessionRecord{},false}
	return v,true
}
func (s *sessionStore) delete(token string) {
	key,ok:=tokenKey(token);if !ok{return}
	s.mu.Lock();defer s.mu.Unlock();delete(s.sessions,key)
}
func sameOrigin(r *http.Request) bool {
	origin:=r.Header.Get("Origin")
	return origin!=""&&origin=="https://"+r.Host
}
func ipAllowed(networks []*net.IPNet,remote string)bool {
	host,_,err:=net.SplitHostPort(remote)
	if err!=nil {host=remote}
	ip:=net.ParseIP(strings.Trim(host,"[]"))
	if ip==nil {return false}
	for _,n:=range networks {if n.Contains(ip) {return true}}
	return false
}
func secureNetwork(networks []*net.IPNet,next http.Handler)http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){
		w.Header().Set("X-Content-Type-Options","nosniff")
		w.Header().Set("X-Frame-Options","DENY")
		w.Header().Set("Referrer-Policy","no-referrer")
		w.Header().Set("Cache-Control","no-store")
		w.Header().Set("Content-Security-Policy","default-src 'self'; script-src 'self' 'unsafe-inline'; style-src 'self' 'unsafe-inline'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'")
		if r.TLS==nil {http.Error(w,"HTTPS obrigatório",http.StatusUpgradeRequired);return}
		if !ipAllowed(networks,r.RemoteAddr) {http.Error(w,"not found",http.StatusNotFound);return}
		next.ServeHTTP(w,r)
	})
}
func (a *app) login(w http.ResponseWriter,r *http.Request) {
	if !sameOrigin(r){http.Error(w,"origem não autorizada",http.StatusForbidden);return}
	if mediaType:=strings.ToLower(strings.TrimSpace(strings.Split(r.Header.Get("Content-Type"),";")[0]));mediaType!="application/json" {http.Error(w,"Content-Type inválido",http.StatusUnsupportedMediaType);return}
	ip:=remoteIP(r.RemoteAddr);now:=time.Now()
	if a.sessions.locked(ip,now){http.Error(w,"muitas tentativas; aguarde cinco minutos",http.StatusTooManyRequests);return}
	r.Body=http.MaxBytesReader(w,r.Body,4096)
	var input struct{Username string `json:"username"`;Password string `json:"password"`}
	dec:=json.NewDecoder(r.Body);dec.DisallowUnknownFields()
	if err:=dec.Decode(&input);err!=nil{http.Error(w,"requisição inválida",http.StatusBadRequest);return}
	var extra any;if err:=dec.Decode(&extra);err!=io.EOF{http.Error(w,"requisição inválida",http.StatusBadRequest);return}
	got:=sha256.Sum256([]byte(input.Username+"\x00"+input.Password))
	want:=sha256.Sum256([]byte(a.cfg.adminUser+"\x00"+a.cfg.adminPass))
	if subtle.ConstantTimeCompare(got[:],want[:])!=1 {
		a.sessions.failed(ip,now);http.Error(w,"credenciais inválidas",http.StatusUnauthorized);return
	}
	a.sessions.succeeded(ip)
	token,csrf,err:=a.sessions.create(now);if err!=nil{http.Error(w,"não foi possível criar sessão",http.StatusInternalServerError);return}
	http.SetCookie(w,&http.Cookie{Name:sessionCookie,Value:token,Path:"/",Expires:now.Add(sessionTTL),MaxAge:int(sessionTTL.Seconds()),Secure:true,HttpOnly:true,SameSite:http.SameSiteStrictMode})
	writeJSON(w,http.StatusOK,map[string]any{"authenticated":true,"csrf_token":csrf,"expires_at":now.Add(sessionTTL).UTC().Format(time.RFC3339)})
}
func (a *app) session(next http.Handler)http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){
		cookie,err:=r.Cookie(sessionCookie);if err!=nil{http.Error(w,"autenticação necessária",http.StatusUnauthorized);return}
		record,ok:=a.sessions.valid(cookie.Value,time.Now());if !ok{http.Error(w,"sessão expirada",http.StatusUnauthorized);return}
		if r.Method!="GET"&&r.Method!="HEAD"&&r.Method!="OPTIONS" {
			if !sameOrigin(r)||subtle.ConstantTimeCompare([]byte(record.csrf),[]byte(r.Header.Get("X-CSRF-Token")))!=1 {
				http.Error(w,"proteção CSRF falhou",http.StatusForbidden);return
			}
		}
		next.ServeHTTP(w,r)
	})
}
func (a *app) logout(w http.ResponseWriter,r *http.Request) {
	if c,err:=r.Cookie(sessionCookie);err==nil{a.sessions.delete(c.Value)}
	http.SetCookie(w,&http.Cookie{Name:sessionCookie,Value:"",Path:"/",Expires:time.Unix(1,0),MaxAge:-1,Secure:true,HttpOnly:true,SameSite:http.SameSiteStrictMode})
	writeJSON(w,http.StatusOK,map[string]bool{"authenticated":false})
}

func (a *app) sessionInfo(w http.ResponseWriter,r *http.Request) {
	cookie,err:=r.Cookie(sessionCookie)
	if err!=nil {http.Error(w,"autenticação necessária",http.StatusUnauthorized);return}
	record,ok:=a.sessions.valid(cookie.Value,time.Now())
	if !ok {http.Error(w,"sessão expirada",http.StatusUnauthorized);return}
	writeJSON(w,http.StatusOK,map[string]any{"authenticated":true,"csrf_token":record.csrf,"expires_at":record.expires.UTC().Format(time.RFC3339)})
}
