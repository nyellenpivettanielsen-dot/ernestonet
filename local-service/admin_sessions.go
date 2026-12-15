package main

import (
 "context"
 "crypto/rand"
 "crypto/sha256"
 "crypto/subtle"
 "encoding/base64"
 "encoding/json"
 "net/http"
 "log"
 "sync"
 "time"
)

type adminIdentityKey struct{}
type adminIdentity struct { Phone string; Role string }
type adminSession struct { Phone string; Role string; ExpiresAt time.Time }
type adminSessionStore struct { mu sync.Mutex; sessions map[[32]byte]adminSession }

func newAdminSessionStore()*adminSessionStore{return &adminSessionStore{sessions:make(map[[32]byte]adminSession)}}
func adminSameOrigin(r *http.Request) bool { return r.Header.Get("Origin") == "https://" + r.Host }
func (s *adminSessionStore) create(phone,role string)(string,error){
 b:=make([]byte,32); if _,err:=rand.Read(b);err!=nil{return "",err}
 token:=base64.RawURLEncoding.EncodeToString(b); key:=sha256.Sum256([]byte(token))
 s.mu.Lock(); defer s.mu.Unlock()
 now:=time.Now().UTC(); for k,v:=range s.sessions{if now.After(v.ExpiresAt){delete(s.sessions,k)}}
 s.sessions[key]=adminSession{Phone:phone,Role:role,ExpiresAt:now.Add(8*time.Hour)}
 return token,nil
}
func(s *adminSessionStore)lookup(token string)(string,string,bool){
 if len(token)<40||len(token)>100{return "","",false}
 key:=sha256.Sum256([]byte(token)); s.mu.Lock(); defer s.mu.Unlock()
 v,ok:=s.sessions[key]; if !ok{return "","",false}; if time.Now().UTC().After(v.ExpiresAt){delete(s.sessions,key);return "","",false}
 return v.Phone,v.Role,true
}
func(s *adminSessionStore)revoke(token string){key:=sha256.Sum256([]byte(token));s.mu.Lock();delete(s.sessions,key);s.mu.Unlock()}

func(a *app)adminLoginPage(w http.ResponseWriter,r *http.Request){
 if !a.adminIPAllowed(r.RemoteAddr) { http.Error(w,"not found",http.StatusNotFound); return }
 w.Header().Set("Content-Type","text/html; charset=utf-8");w.Header().Set("Cache-Control","no-store")
 _,_=w.Write([]byte(adminLoginHTML))
}
func(a *app)adminLogin(w http.ResponseWriter,r *http.Request){
 if !adminSameOrigin(r) { http.Error(w,"origin not allowed",http.StatusForbidden); return }
 if !a.adminIPAllowed(r.RemoteAddr) { http.Error(w,"not found",http.StatusNotFound); return }
 if r.TLS==nil && r.Header.Get("X-Forwarded-Proto")!="https"{http.Error(w,"HTTPS obrigatório",http.StatusUpgradeRequired);return}
 if !a.adminLimiter.allow(clientIP(r)){writeJSON(w,http.StatusTooManyRequests,map[string]string{"error":"muitas tentativas; aguarde"});return}
 var req struct{Username string `json:"username,omitempty"`;Phone string `json:"phone,omitempty"`;Password string `json:"password"`}
 dec:=json.NewDecoder(http.MaxBytesReader(w,r.Body,4096));dec.DisallowUnknownFields()
 if err:=dec.Decode(&req);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"});return}
 identifier:=normalizeUsername(req.Username);if identifier==""{identifier=normalizePhone(req.Phone)}
 if identifier==""||len(req.Password)<8||len(req.Password)>72{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"credenciais inválidas"});return}
 acct,ok:=a.store.getAccountForLogin(identifier);if !ok{writeJSON(w,http.StatusUnauthorized,map[string]string{"error":"usuário ou senha não conferem"});return}
 pass,err:=a.vault.open(acct.PasswordCipher);if err!=nil||subtle.ConstantTimeCompare([]byte(pass),[]byte(req.Password))!=1{writeJSON(w,http.StatusUnauthorized,map[string]string{"error":"telefone ou senha não conferem"});return}
 role:=acct.Role;if role==""{role="customer"}
 if role!="admin"&&role!="owner"{writeJSON(w,http.StatusForbidden,map[string]string{"error":"esta conta não possui permissão administrativa"});return}
 if role=="owner"&&a.ownerPhone!=""&&acct.Phone!=a.ownerPhone{writeJSON(w,http.StatusForbidden,map[string]string{"error":"conta proprietária não autorizada"});return}
 token,err:=a.adminSessions.create(acct.Phone,role);if err!=nil{writeJSON(w,http.StatusInternalServerError,map[string]string{"error":"não foi possível iniciar sessão"});return}
 http.SetCookie(w,&http.Cookie{Name:"ernestonet_admin",Value:token,Path:"/admin",Secure:true,HttpOnly:true,SameSite:http.SameSiteStrictMode,Expires:time.Now().Add(8*time.Hour),MaxAge:8*60*60})
 writeJSON(w,http.StatusOK,map[string]any{"authenticated":true,"role":role,"name":acct.Name})
}
func(a *app)adminLogout(w http.ResponseWriter,r *http.Request){
 if !adminSameOrigin(r) { http.Error(w,"origin not allowed",http.StatusForbidden); return }
 if c,err:=r.Cookie("ernestonet_admin");err==nil{a.adminSessions.revoke(c.Value)}
 http.SetCookie(w,&http.Cookie{Name:"ernestonet_admin",Value:"",Path:"/admin",Secure:true,HttpOnly:true,SameSite:http.SameSiteStrictMode,MaxAge:-1})
 writeJSON(w,http.StatusOK,map[string]bool{"logged_out":true})
}
func(a *app)adminMe(w http.ResponseWriter,r *http.Request){
 identity,_:=r.Context().Value(adminIdentityKey{}).(adminIdentity);acct,_:=a.store.getAccount(identity.Phone)
 writeJSON(w,http.StatusOK,map[string]any{"phone":acct.Phone,"name":acct.Name,"role":identity.Role,"owner":identity.Role=="owner"})
}
const adminLoginHTML = `<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>ErnestoNet • Acesso administrativo</title><style>body{font:16px system-ui;background:#f2f5f9;display:grid;place-items:center;min-height:100vh;margin:0}.card{background:white;padding:28px;border-radius:16px;width:min(90%,380px);box-shadow:0 8px 30px #15223820}input,button{box-sizing:border-box;width:100%;padding:13px;margin:8px 0;border-radius:8px;border:1px solid #ccd5df;font:inherit}button{background:#173f68;color:white;border:0;font-weight:700}p{color:#58677a}</style><div class="card"><h1>ErnestoNet</h1><p>Entre com telefone ou nome de usuário e a senha da conta administradora.</p><form id="f"><input name="username" autocomplete="username" placeholder="Telefone ou nome de usuário" required><input name="password" type="password" autocomplete="current-password" placeholder="Senha" required><button>Entrar</button></form><p id="m"></p></div><script>document.getElementById("f").onsubmit=async e=>{e.preventDefault();let f=e.target,m=document.getElementById("m");let r=await fetch("/admin/api/login",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({username:f.username.value,password:f.password.value})});let v=await r.json();if(r.ok)location.href="/admin";else m.textContent=v.error||"Falha no acesso";};</script></html>`;


func (a *app) restoreRouterAccount(ctx context.Context, previous account, fallbackID string) error {
	id := previous.RouterOSUserID
	if id == "" { id = fallbackID }
	if previous.Disabled || (!isPrivilegedAccount(previous) && !previous.ExpiresAt.After(time.Now().UTC())) {
		return a.router.disableAndDisconnect(ctx, previous.Phone, id)
	}
	password, err := a.vault.open(previous.PasswordCipher)
	if err != nil { return err }
	comment := "ErnestoNet admin free access"
	if !isPrivilegedAccount(previous) {
		comment = "hotspot-pix expires=" + previous.ExpiresAt.Format(time.RFC3339) + " payment=" + previous.LastPaymentID
	}
	_, err = a.router.upsertUser(ctx, previous.Phone, password, a.profile, comment, id)
	return err
}

func (a *app) adminPromoteAccount(w http.ResponseWriter, r *http.Request) {
	if !adminSameOrigin(r) { http.Error(w, "origin not allowed", http.StatusForbidden); return }
	identity, _ := r.Context().Value(adminIdentityKey{}).(adminIdentity)
	var req struct { Phone string `json:"phone"` }
	dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 2048))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&req); err != nil { writeJSON(w, http.StatusBadRequest, map[string]string{"error":"dados inválidos"}); return }
	phone := normalizePhone(req.Phone)
	if !validPhone(phone) || phone == identity.Phone || (a.ownerPhone != "" && phone == a.ownerPhone) {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error":"conta protegida ou inválida"}); return
	}
	a.createMu.Lock()
	defer a.createMu.Unlock()
	target, ok := a.store.getAccount(phone)
	if !ok { writeJSON(w, http.StatusNotFound, map[string]string{"error":"conta não encontrada"}); return }
	if effectiveAccountRole(target) == "owner" { writeJSON(w, http.StatusForbidden, map[string]string{"error":"conta proprietária protegida"}); return }
	if effectiveAccountRole(target) == "admin" { writeJSON(w, http.StatusConflict, map[string]string{"error":"conta já é administradora"}); return }
	password, err := a.vault.open(target.PasswordCipher)
	if err != nil { writeJSON(w, http.StatusInternalServerError, map[string]string{"error":"não foi possível recuperar a credencial da conta"}); return }
	ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
	defer cancel()
	userID, err := a.router.upsertUser(ctx, phone, password, a.profile, "ErnestoNet admin free access", target.RouterOSUserID)
	if err != nil { writeJSON(w, http.StatusBadGateway, map[string]string{"error":"não foi possível habilitar o acesso gratuito no MikroTik"}); return }
	promoted, err := a.store.promoteAccount(phone, identity.Phone, userID)
	if err != nil {
		if restoreErr := a.restoreRouterAccount(ctx, target, userID); restoreErr != nil { log.Printf("failed to restore RouterOS account after promotion rollback") }
		writeJSON(w, http.StatusInternalServerError, map[string]string{"error":"não foi possível salvar a promoção; o estado anterior foi restaurado quando possível"})
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"promoted":true,"phone":phone,"role":"admin","free_access":true,"routeros_user_id":promoted.RouterOSUserID})
}

func (a *app) adminDemoteAccount(w http.ResponseWriter, r *http.Request) {
	if !adminSameOrigin(r) { http.Error(w, "origin not allowed", http.StatusForbidden); return }
	identity, _ := r.Context().Value(adminIdentityKey{}).(adminIdentity)
	var req struct { Phone string `json:"phone"` }
	dec := json.NewDecoder(http.MaxBytesReader(w, r.Body, 2048))
	dec.DisallowUnknownFields()
	if err := dec.Decode(&req); err != nil { writeJSON(w, http.StatusBadRequest, map[string]string{"error":"dados inválidos"}); return }
	phone := normalizePhone(req.Phone)
	if !validPhone(phone) || phone == identity.Phone || (a.ownerPhone != "" && phone == a.ownerPhone) {
		writeJSON(w, http.StatusBadRequest, map[string]string{"error":"conta protegida ou inválida"}); return
	}
	a.createMu.Lock()
	defer a.createMu.Unlock()
	target, ok := a.store.getAccount(phone)
	if !ok { writeJSON(w, http.StatusNotFound, map[string]string{"error":"conta não encontrada"}); return }
	if effectiveAccountRole(target) != "admin" { writeJSON(w, http.StatusConflict, map[string]string{"error":"a conta não é administradora"}); return }
	demoted, err := a.store.demoteAccount(phone)
	if err != nil { writeJSON(w, http.StatusBadRequest, map[string]string{"error":"não foi possível rebaixar a conta"}); return }
	ctx, cancel := context.WithTimeout(r.Context(), 8*time.Second)
	defer cancel()
	var routerErr error
	if demoted.Disabled {
		routerErr = a.router.disableAndDisconnect(ctx, phone, demoted.RouterOSUserID)
	} else {
		var password string
		password, routerErr = a.vault.open(demoted.PasswordCipher)
		if routerErr == nil {
			comment := "hotspot-pix expires=" + demoted.ExpiresAt.Format(time.RFC3339) + " payment=" + demoted.LastPaymentID
			var id string
			id, routerErr = a.router.upsertUser(ctx, phone, password, a.profile, comment, demoted.RouterOSUserID)
			if routerErr == nil { demoted.RouterOSUserID = id; routerErr = a.store.putAccount(demoted) }
		}
	}
	if routerErr != nil {
		if saveErr := a.store.putAccount(target); saveErr != nil { log.Printf("failed to roll back local role after RouterOS demotion failure") }
		if restoreErr := a.restoreRouterAccount(ctx, target, demoted.RouterOSUserID); restoreErr != nil { log.Printf("failed to restore RouterOS admin access after demotion rollback") }
		writeJSON(w, http.StatusBadGateway, map[string]string{"error":"não foi possível aplicar o rebaixamento no MikroTik; a promoção foi restaurada quando possível"})
		return
	}
	writeJSON(w, http.StatusOK, map[string]any{"demoted":true,"phone":phone,"role":"customer","disabled":demoted.Disabled,"expires_at":demoted.ExpiresAt})
}
