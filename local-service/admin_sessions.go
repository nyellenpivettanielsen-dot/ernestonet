package main

import (
 "crypto/rand"
 "crypto/sha256"
 "crypto/subtle"
 "encoding/base64"
 "encoding/json"
 "net/http"
 "strings"
 "sync"
 "time"
)

type adminIdentityKey struct{}
type adminIdentity struct { Phone string; Role string }
type adminSession struct { Phone string; Role string; ExpiresAt time.Time }
type adminSessionStore struct { mu sync.Mutex; sessions map[[32]byte]adminSession }

func newAdminSessionStore()*adminSessionStore{return &adminSessionStore{sessions:make(map[[32]byte]adminSession)}}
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
 w.Header().Set("Content-Type","text/html; charset=utf-8");w.Header().Set("Cache-Control","no-store")
 _,_=w.Write([]byte(adminLoginHTML))
}
func(a *app)adminLogin(w http.ResponseWriter,r *http.Request){
 if r.TLS==nil && r.Header.Get("X-Forwarded-Proto")!="https"{http.Error(w,"HTTPS obrigatório",http.StatusUpgradeRequired);return}
 if !a.adminLimiter.allow(clientIP(r)){writeJSON(w,http.StatusTooManyRequests,map[string]string{"error":"muitas tentativas; aguarde"});return}
 var req struct{Phone string `json:"phone"`;Password string `json:"password"`}
 dec:=json.NewDecoder(http.MaxBytesReader(w,r.Body,4096));dec.DisallowUnknownFields()
 if err:=dec.Decode(&req);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"});return}
 req.Phone=normalizePhone(req.Phone);if !validPhone(req.Phone)||len(req.Password)<8||len(req.Password)>72{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"credenciais inválidas"});return}
 acct,ok:=a.store.getAccount(req.Phone);if !ok{writeJSON(w,http.StatusUnauthorized,map[string]string{"error":"telefone ou senha não conferem"});return}
 pass,err:=a.vault.open(acct.PasswordCipher);if err!=nil||subtle.ConstantTimeCompare([]byte(pass),[]byte(req.Password))!=1{writeJSON(w,http.StatusUnauthorized,map[string]string{"error":"telefone ou senha não conferem"});return}
 role:=acct.Role;if role==""{role="customer"}
 if role!="admin"&&role!="owner"{writeJSON(w,http.StatusForbidden,map[string]string{"error":"esta conta não possui permissão administrativa"});return}
 if role=="owner"&&a.ownerPhone!=""&&acct.Phone!=a.ownerPhone{writeJSON(w,http.StatusForbidden,map[string]string{"error":"conta proprietária não autorizada"});return}
 token,err:=a.adminSessions.create(acct.Phone,role);if err!=nil{writeJSON(w,http.StatusInternalServerError,map[string]string{"error":"não foi possível iniciar sessão"});return}
 http.SetCookie(w,&http.Cookie{Name:"ernestonet_admin",Value:token,Path:"/admin",Secure:true,HttpOnly:true,SameSite:http.SameSiteStrictMode,Expires:time.Now().Add(8*time.Hour),MaxAge:8*60*60})
 writeJSON(w,http.StatusOK,map[string]any{"authenticated":true,"role":role,"name":acct.Name})
}
func(a *app)adminLogout(w http.ResponseWriter,r *http.Request){
 if c,err:=r.Cookie("ernestonet_admin");err==nil{a.adminSessions.revoke(c.Value)}
 http.SetCookie(w,&http.Cookie{Name:"ernestonet_admin",Value:"",Path:"/admin",Secure:true,HttpOnly:true,SameSite:http.SameSiteStrictMode,MaxAge:-1})
 writeJSON(w,http.StatusOK,map[string]bool{"logged_out":true})
}
func(a *app)adminMe(w http.ResponseWriter,r *http.Request){
 identity,_:=r.Context().Value(adminIdentityKey{}).(adminIdentity);acct,_:=a.store.getAccount(identity.Phone)
 writeJSON(w,http.StatusOK,map[string]any{"phone":acct.Phone,"name":acct.Name,"role":identity.Role,"owner":identity.Role=="owner"})
}
func(a *app)adminPromoteAccount(w http.ResponseWriter,r *http.Request){
 identity,_:=r.Context().Value(adminIdentityKey{}).(adminIdentity)
 var req struct{Phone string `json:"phone"`};dec:=json.NewDecoder(http.MaxBytesReader(w,r.Body,2048));dec.DisallowUnknownFields()
 if err:=dec.Decode(&req);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"});return}
 phone:=normalizePhone(req.Phone);if !validPhone(phone)||phone==identity.Phone{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"selecione outra conta válida"});return}
 if a.ownerPhone!=""&&phone==a.ownerPhone{writeJSON(w,http.StatusForbidden,map[string]string{"error":"a conta proprietária não pode ser alterada"});return}
 acct,exists:=a.store.getAccount(phone);if !exists{writeJSON(w,http.StatusNotFound,map[string]string{"error":"conta não encontrada"});return}
 if acct.Role=="owner"{writeJSON(w,http.StatusForbidden,map[string]string{"error":"conta proprietária protegida"});return}
 if _,err:=a.store.promoteAccount(phone,identity.Phone,false);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"não foi possível promover a conta"});return}
 writeJSON(w,http.StatusOK,map[string]any{"promoted":true,"phone":phone,"role":"admin","free_access":true})
}
func(a *app)adminDemoteAccount(w http.ResponseWriter,r *http.Request){
 identity,_:=r.Context().Value(adminIdentityKey{}).(adminIdentity)
 var req struct{Phone string `json:"phone"`};if err:=json.NewDecoder(http.MaxBytesReader(w,r.Body,2048)).Decode(&req);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"});return}
 phone:=normalizePhone(req.Phone);if !validPhone(phone)||phone==identity.Phone||(a.ownerPhone!=""&&phone==a.ownerPhone){writeJSON(w,http.StatusBadRequest,map[string]string{"error":"conta protegida ou inválida"});return}
 if _,err:=a.store.demoteAccount(phone);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"não foi possível rebaixar a conta"});return}
 writeJSON(w,http.StatusOK,map[string]any{"demoted":true,"phone":phone,"role":"customer"})
}

func effectiveAccountRole(a account) string { if a.Role=="" { return "customer" }; return a.Role }
func isPrivilegedAccount(a account) bool { role:=effectiveAccountRole(a); return role=="admin" || role=="owner" }

func (a *app) adminPromoteAccount(w http.ResponseWriter,r *http.Request) {
 identity,_:=r.Context().Value(adminIdentityKey{}).(adminIdentity)
 var req struct { Phone string `json:"phone"` }; dec:=json.NewDecoder(http.MaxBytesReader(w,r.Body,2048)); dec.DisallowUnknownFields()
 if err:=dec.Decode(&req);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"});return}
 phone:=normalizePhone(req.Phone);if !validPhone(phone)||phone==identity.Phone||(a.ownerPhone!=""&&phone==a.ownerPhone){writeJSON(w,http.StatusBadRequest,map[string]string{"error":"conta protegida ou inválida"});return}
 target,ok:=a.store.getAccount(phone);if !ok{writeJSON(w,http.StatusNotFound,map[string]string{"error":"conta não encontrada"});return};if effectiveAccountRole(target)=="owner"{writeJSON(w,http.StatusForbidden,map[string]string{"error":"conta proprietária protegida"});return}
 if _,err:=a.store.promoteAccount(phone,identity.Phone);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"não foi possível promover a conta"});return}
 writeJSON(w,http.StatusOK,map[string]any{"promoted":true,"phone":phone,"role":"admin","free_access":true})
}
func (a *app) adminDemoteAccount(w http.ResponseWriter,r *http.Request) {
 identity,_:=r.Context().Value(adminIdentityKey{}).(adminIdentity)
 var req struct { Phone string `json:"phone"` }; if err:=json.NewDecoder(http.MaxBytesReader(w,r.Body,2048)).Decode(&req);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"});return}
 phone:=normalizePhone(req.Phone);if !validPhone(phone)||phone==identity.Phone||(a.ownerPhone!=""&&phone==a.ownerPhone){writeJSON(w,http.StatusBadRequest,map[string]string{"error":"conta protegida ou inválida"});return}
 if _,err:=a.store.demoteAccount(phone);err!=nil{writeJSON(w,http.StatusBadRequest,map[string]string{"error":"não foi possível rebaixar a conta"});return}
 writeJSON(w,http.StatusOK,map[string]any{"demoted":true,"phone":phone,"role":"customer"})
}
const adminLoginHTML = `<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>ErnestoNet • Acesso administrativo</title><style>body{font:16px system-ui;background:#f2f5f9;display:grid;place-items:center;min-height:100vh;margin:0}.card{background:white;padding:28px;border-radius:16px;width:min(90%,380px);box-shadow:0 8px 30px #15223820}input,button{box-sizing:border-box;width:100%;padding:13px;margin:8px 0;border-radius:8px;border:1px solid #ccd5df;font:inherit}button{background:#173f68;color:white;border:0;font-weight:700}p{color:#58677a}</style><div class="card"><h1>ErnestoNet</h1><p>Entre com telefone e senha da conta promovida a administradora.</p><form id="f"><input name="phone" inputmode="tel" autocomplete="username" placeholder="Telefone cadastrado" required><input name="password" type="password" autocomplete="current-password" placeholder="Senha" required><button>Entrar</button></form><p id="m"></p></div><script>document.getElementById('f').onsubmit=async e=>{e.preventDefault();let f=e.target,m=document.getElementById('m');let r=await fetch('/admin/api/login',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({phone:f.phone.value,password:f.password.value})});let v=await r.json();if(r.ok)location.href='/admin';else m.textContent=v.error||'Falha no acesso';};</script></html>`
