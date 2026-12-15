package main

import (
	"context"
	"crypto/subtle"
	"net/http"
	"strings"
	"time"
)

func normalizeUsername(s string) string { return strings.ToLower(strings.TrimSpace(s)) }
func validUsername(s string) bool {
	if len(s)<3 || len(s)>32 { return false }
	for _, r := range s { if !(r>='a' && r<='z' || r>='0' && r<='9' || r=='.' || r=='_' || r=='-') { return false } }
	return true
}

func effectiveAccountRole(a account) string { if a.Role=="" { return "customer" }; return a.Role }
func isPrivilegedAccount(a account) bool { role:=effectiveAccountRole(a); return role=="admin" || role=="owner" }

type registerAccountRequest struct {
	Name string `json:"name"`
	Username string `json:"username"`
	Phone string `json:"phone"`
	Email string `json:"email"`
	Password string `json:"password"`
}

func (a *app) registerAccount(w http.ResponseWriter, r *http.Request) {
	if !a.deviceLimiter.allow(clientIP(r)) {
		writeJSON(w,http.StatusTooManyRequests,map[string]string{"error":"muitas tentativas; aguarde um pouco"})
		return
	}
	var req registerAccountRequest
	if err:=decodeJSONBody(w,r,4096,&req); err!=nil {
		writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"}); return
	}
	req.Name=strings.TrimSpace(req.Name)
	req.Username=normalizeUsername(req.Username)
	req.Phone=normalizePhone(req.Phone)
	req.Email=strings.TrimSpace(req.Email)
	if len([]rune(req.Name))<2||len([]rune(req.Name))>80||!validUsername(req.Username)||!validPhone(req.Phone)||!validEmail(req.Email)||len(req.Password)<8||len(req.Password)>72 {
		writeJSON(w,http.StatusBadRequest,map[string]string{"error":"informe nome de usuário (3–32 caracteres), telefone, e-mail válido e senha de 8 a 72 caracteres"}); return
	}
	a.createMu.Lock()
	defer a.createMu.Unlock()
	if _,exists:=a.store.getAccount(req.Phone); exists {
		writeJSON(w,http.StatusConflict,map[string]string{"error":"este telefone já possui cadastro; entre na sua conta"}); return
	}
	if _,exists:=a.store.getAccountByUsername(req.Username); exists { writeJSON(w,http.StatusConflict,map[string]string{"error":"este nome de usuário já está em uso"}); return }
	if a.store.hasAccountEmail(req.Email) {
		writeJSON(w,http.StatusConflict,map[string]string{"error":"este e-mail já está vinculado a outra conta"}); return
	}
	ctx,cancel:=context.WithTimeout(r.Context(),8*time.Second)
	defer cancel()
	id,err:=a.router.findUser(ctx,req.Phone)
	if err!=nil { writeJSON(w,http.StatusServiceUnavailable,map[string]string{"error":"serviço Hotspot temporariamente indisponível"}); return }
	isOwner := a.ownerPhone!="" && req.Phone==a.ownerPhone
	if isOwner && a.ownerUsername!="" && req.Username!=a.ownerUsername { writeJSON(w,http.StatusConflict,map[string]string{"error":"use o nome de usuário proprietário configurado"}); return }
	if id!="" && !isOwner { writeJSON(w,http.StatusConflict,map[string]string{"error":"telefone já cadastrado no MikroTik; solicite migração ao administrador"}); return }
	cipher,err:=a.vault.seal(req.Password)
	if err!=nil { writeJSON(w,http.StatusInternalServerError,map[string]string{"error":"não foi possível proteger a senha"}); return }
	acct:=account{Name:req.Name,Username:req.Username,Phone:req.Phone,Email:req.Email,PasswordCipher:cipher,Disabled:true,Role:"customer"}
	if isOwner {
		acct.Role="owner"
		acct.Disabled=false
		userID, provisionErr := a.router.upsertUser(ctx, req.Phone, req.Password, a.profile, "ErnestoNet owner free access", id)
		if provisionErr != nil { writeJSON(w,http.StatusBadGateway,map[string]string{"error":"não foi possível provisionar o acesso gratuito da conta principal no MikroTik"}); return }
		acct.RouterOSUserID=userID
	}
	if err:=a.store.putAccount(acct); err!=nil {
		if isOwner { _ = a.router.disableAndDisconnect(ctx, req.Phone, acct.RouterOSUserID) }
		writeJSON(w,http.StatusInternalServerError,map[string]string{"error":"não foi possível salvar o cadastro"}); return
	}
	writeJSON(w,http.StatusCreated,map[string]any{"registered":true,"name":acct.Name,"username":acct.Username,"phone":acct.Phone,"status":"no_plan"})
}


type setAccountUsernameRequest struct {
	Phone string `json:"phone"`
	Username string `json:"username"`
	Password string `json:"password"`
}

// setAccountUsername is a one-time bridge for accounts created before usernames existed.
func (a *app) setAccountUsername(w http.ResponseWriter, r *http.Request) {
	if !a.deviceLimiter.allow(clientIP(r)) { writeJSON(w,http.StatusTooManyRequests,map[string]string{"error":"muitas tentativas; aguarde um pouco"}); return }
	var req setAccountUsernameRequest
	if err:=decodeJSONBody(w,r,4096,&req); err!=nil { writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"}); return }
	req.Phone=normalizePhone(req.Phone)
	req.Username=normalizeUsername(req.Username)
	if !validPhone(req.Phone)||!validUsername(req.Username)||len(req.Password)<8||len(req.Password)>72 {
		writeJSON(w,http.StatusBadRequest,map[string]string{"error":"telefone, nome de usuário ou senha inválidos"}); return
	}
	a.createMu.Lock()
	defer a.createMu.Unlock()
	acct,ok:=a.store.getAccount(req.Phone)
	if !ok { writeJSON(w,http.StatusUnauthorized,map[string]string{"error":"conta não encontrada"}); return }
	if acct.Username!="" { writeJSON(w,http.StatusConflict,map[string]string{"error":"esta conta já possui nome de usuário"}); return }
	password,err:=a.vault.open(acct.PasswordCipher)
	if err!=nil||subtle.ConstantTimeCompare([]byte(password),[]byte(req.Password))!=1 {
		writeJSON(w,http.StatusUnauthorized,map[string]string{"error":"telefone ou senha não conferem"}); return
	}
	acct.Username=req.Username
	if err:=a.store.putAccount(acct); err!=nil {
		if strings.Contains(err.Error(),"username already exists") { writeJSON(w,http.StatusConflict,map[string]string{"error":"este nome de usuário já está em uso"}); return }
		writeJSON(w,http.StatusInternalServerError,map[string]string{"error":"não foi possível atualizar a conta"}); return
	}
	writeJSON(w,http.StatusOK,map[string]any{"updated":true,"username":acct.Username})
}

func (a *app) accountDashboard(w http.ResponseWriter, r *http.Request) {
	if !a.deviceLimiter.allow(clientIP(r)) {
		writeJSON(w,http.StatusTooManyRequests,map[string]string{"error":"muitas tentativas; aguarde um pouco"}); return
	}
	var req struct {
		Username string `json:"username"`
		Phone string `json:"phone,omitempty"` // legacy API compatibility
		Password string `json:"password"`
	}
	if err:=decodeJSONBody(w,r,4096,&req); err!=nil {
		writeJSON(w,http.StatusBadRequest,map[string]string{"error":"dados inválidos"}); return
	}
	identifier:=normalizeUsername(req.Username); if identifier=="" { identifier=normalizePhone(req.Phone) }
	if identifier==""||len(req.Password)<8||len(req.Password)>72 { writeJSON(w,http.StatusBadRequest,map[string]string{"error":"nome de usuário ou senha inválidos"}); return }
	acct,ok:=a.store.getAccountForLogin(identifier)
	if !ok { writeJSON(w,http.StatusUnauthorized,map[string]string{"error":"telefone ou senha não conferem"}); return }
	password,err:=a.vault.open(acct.PasswordCipher)
	if err!=nil||subtle.ConstantTimeCompare([]byte(password),[]byte(req.Password))!=1 {
		writeJSON(w,http.StatusUnauthorized,map[string]string{"error":"telefone ou senha não conferem"}); return
	}
	now:=time.Now().UTC()
	status:="no_plan"
	if acct.Disabled && (isPrivilegedAccount(acct) || !acct.ExpiresAt.IsZero()) { status="blocked" } else if isPrivilegedAccount(acct) { status="active" } else if acct.ExpiresAt.After(now) { status="active" } else if !acct.ExpiresAt.IsZero() { status="expired" }
	remaining:=int64(0)
	if acct.ExpiresAt.After(now) { remaining=int64(acct.ExpiresAt.Sub(now).Seconds()) }
	ctx,cancel:=context.WithTimeout(r.Context(),8*time.Second)
	defer cancel()
	sessions,sessionErr:=a.router.listActiveSessions(ctx)
	active:=make([]map[string]string,0)
	for _,session:=range sessions {
		if session.User==acct.Phone {
			active=append(active,map[string]string{"ip":session.Address,"mac":normalizeMAC(session.MAC),"uptime":session.Uptime})
		}
	}
	if sessionErr!=nil { active=[]map[string]string{} }
	writeJSON(w,http.StatusOK,map[string]any{
		"name":acct.Name,"username":acct.Username,"phone":acct.Phone,"email":acct.Email,"status":status,"expires_at":acct.ExpiresAt,
		"remaining_seconds":remaining,"devices":acct.Devices,"device_count":len(acct.Devices),
		"device_limit":a.store.getDeviceLimit(),"active_sessions":active,"role":effectiveAccountRole(acct),"free_access":isPrivilegedAccount(acct),
	})
}
