package main

import (
	"context"
	"bytes"
	"crypto/tls"
	"crypto/x509"
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"io"
	"net"
	"net/http"
	"net/url"
	"os"
	"strings"
	"time"
)

type config struct {
	listen, certFile, keyFile, routerURL, routerUser, routerPass, routerCA, adminUser, adminPass, allowedCIDRs string
}
type routerClient struct { base, user, pass string; http *http.Client }
type app struct { cfg config; router *routerClient; networks []*net.IPNet; sessions *sessionStore; backupSem chan struct{} }

var readPaths = []string{"/system/resource", "/system/routerboard", "/system/identity", "/system/clock", "/interface", "/interface/bridge", "/ip/address", "/ip/route", "/ip/dhcp-client", "/ip/dhcp-server", "/ip/dhcp-server/lease", "/ip/arp", "/ip/dns", "/ip/firewall/filter", "/ip/firewall/nat", "/ip/service", "/disk"}
var readFields = map[string]string{
	"/system/resource":"version,board-name,architecture-name,cpu-load,free-memory,total-memory,free-hdd-space,total-hdd-space,uptime",
	"/system/routerboard":"model,serial-number,firmware-type,factory-firmware,current-firmware,upgrade-firmware",
	"/system/identity":"name",
	"/system/clock":"date,time,time-zone-name,gmt-offset",
	"/interface":"name,type,running,disabled,mtu,mac-address,rx-byte,tx-byte",
	"/interface/bridge":"name,mtu,actual-mtu,mac-address,protocol-mode,vlan-filtering",
	"/ip/address":"address,network,interface,disabled",
	"/ip/route":"dst-address,gateway,active,disabled,distance",
	"/ip/dhcp-client":"interface,status,address,gateway,use-peer-dns,add-default-route,disabled",
	"/ip/dhcp-server":"name,interface,disabled",
	"/ip/dhcp-server/lease":"address,mac-address,host-name,status,server,last-seen,expires-after",
	"/ip/arp":"address,mac-address,interface,complete,dynamic",
	"/ip/dns":"servers,dynamic-servers,allow-remote-requests",
	"/ip/firewall/filter":"chain,action,protocol,dst-port,in-interface-list,out-interface-list,disabled",
	"/ip/firewall/nat":"chain,action,protocol,dst-port,in-interface-list,out-interface-list,to-addresses,to-ports,disabled",
	"/ip/service":"name,port,disabled,address",
	"/disk":"slot,type,name,fs,mount-point,free,size,mount-read-only",
}

func loadConfig() (config,error) {
	c:=config{listen:env("LISTEN_ADDR",":8443"),certFile:os.Getenv("TLS_CERT_FILE"),keyFile:os.Getenv("TLS_KEY_FILE"),routerURL:os.Getenv("ROUTEROS_REST_URL"),routerUser:os.Getenv("ROUTEROS_USERNAME"),routerPass:os.Getenv("ROUTEROS_PASSWORD"),routerCA:os.Getenv("ROUTEROS_CA_FILE"),adminUser:os.Getenv("ADMIN_USERNAME"),adminPass:os.Getenv("ADMIN_PASSWORD"),allowedCIDRs:os.Getenv("ADMIN_ALLOWED_CIDRS")}
	if c.certFile==""||c.keyFile=="" { return c,errors.New("TLS_CERT_FILE e TLS_KEY_FILE são obrigatórios") }
	if c.adminUser==""||len(c.adminPass)<16 { return c,errors.New("defina ADMIN_USERNAME e ADMIN_PASSWORD com pelo menos 16 caracteres") }
	u,err:=url.Parse(strings.TrimRight(c.routerURL,"/"))
	if err!=nil||u.Scheme!="https"||u.Host==""||u.User!=nil||u.RawQuery!=""||u.Fragment!=""||strings.TrimRight(u.Path,"/")!="/rest"||c.routerUser==""||c.routerPass=="" { return c,errors.New("ROUTEROS_REST_URL deve terminar em /rest, usar HTTPS e não conter query ou credenciais embutidas") }
	if _,err:=os.Stat(c.certFile);err!=nil{return c,fmt.Errorf("certificado TLS: %w",err)}
	if _,err:=os.Stat(c.keyFile);err!=nil{return c,fmt.Errorf("chave TLS: %w",err)}
	return c,nil
}
func env(k,d string)string{if v:=strings.TrimSpace(os.Getenv(k));v!=""{return v};return d}
func parseNetworks(raw string)([]*net.IPNet,error){
	var out []*net.IPNet
	for _,s:=range strings.Split(raw,","){s=strings.TrimSpace(s);if s==""{continue};_,n,e:=net.ParseCIDR(s);if e!=nil{return nil,e};if n.String()=="0.0.0.0/0"||n.String()=="::/0"||!n.IP.IsPrivate(){return nil,errors.New("ADMIN_ALLOWED_CIDRS deve conter somente redes privadas LAN/VPN")};out=append(out,n)}
	if len(out)==0{return nil,errors.New("ADMIN_ALLOWED_CIDRS deve restringir o acesso à LAN/VPN")}
	return out,nil
}
func newRouter(c config)(*routerClient,error){
	roots,e:=x509.SystemCertPool();if e!=nil||roots==nil{roots=x509.NewCertPool()}
	if c.routerCA!=""{b,e:=os.ReadFile(c.routerCA);if e!=nil{return nil,e};if !roots.AppendCertsFromPEM(b){return nil,errors.New("ROUTEROS_CA_FILE não contém CA válida")}}
	return &routerClient{base:strings.TrimRight(c.routerURL,"/"),user:c.routerUser,pass:c.routerPass,http:&http.Client{Timeout:6*time.Second,CheckRedirect:func(req *http.Request,via []*http.Request)error{return http.ErrUseLastResponse},Transport:&http.Transport{TLSClientConfig:&tls.Config{RootCAs:roots,MinVersion:tls.VersionTLS12},MaxIdleConns:8,IdleConnTimeout:30*time.Second}}},nil
}
func (c *routerClient) get(ctx context.Context,path string)([]map[string]any,error){
	fields,allowed:=readFields[path]
	if !allowed{return nil,errors.New("path não permitido")}
	endpoint,e:=url.Parse(c.base+path);if e!=nil{return nil,e}
	query:=endpoint.Query();query.Set(".proplist",fields);endpoint.RawQuery=query.Encode()
	req,e:=http.NewRequestWithContext(ctx,http.MethodGet,endpoint.String(),nil);if e!=nil{return nil,e};req.SetBasicAuth(c.user,c.pass)
	resp,e:=c.http.Do(req);if e!=nil{return nil,e};defer resp.Body.Close()
	if resp.StatusCode<200||resp.StatusCode>=300{return nil,fmt.Errorf("RouterOS respondeu HTTP %d",resp.StatusCode)}
	body,e:=io.ReadAll(io.LimitReader(resp.Body,(1<<20)+1));if e!=nil{return nil,e};if len(body)>1<<20{return nil,errors.New("resposta RouterOS excede 1 MiB")};trimmed:=bytes.TrimSpace(body);if len(trimmed)==0{return nil,errors.New("resposta RouterOS vazia")}
	var rows []map[string]any
	switch trimmed[0] {
	case '[':
		if e=json.Unmarshal(trimmed,&rows);e!=nil{return nil,e}
	case '{':
		var one map[string]any
		if e=json.Unmarshal(trimmed,&one);e!=nil{return nil,e}
		rows=[]map[string]any{one}
	default:
		return nil,errors.New("formato JSON inesperado do RouterOS")
	}
	return rows,nil
}
func pick(rows []map[string]any,fields ...string)[]map[string]any{
	out:=make([]map[string]any,0,len(rows));for _,r:=range rows{x:=map[string]any{};for _,f:=range fields{if v,ok:=r[f];ok{x[f]=v}};out=append(out,x)};return out
}
func first(rows []map[string]any,fields ...string)map[string]any{if len(rows)==0{return map[string]any{}};return pick(rows[:1],fields...)[0]}
func writeJSON(w http.ResponseWriter,status int,v any){w.Header().Set("Content-Type","application/json; charset=utf-8");w.Header().Set("Cache-Control","no-store");w.WriteHeader(status);_ = json.NewEncoder(w).Encode(v)}
func (a *app) overview(w http.ResponseWriter,r *http.Request){
	ctx,cancel:=context.WithTimeout(r.Context(),12*time.Second);defer cancel()
	paths:=make(map[string][]map[string]any,len(readPaths));for _,p:=range readPaths{rows,e:=a.router.get(ctx,p);if e!=nil{writeJSON(w,http.StatusBadGateway,map[string]string{"error":"falha ao consultar RouterOS em "+p});return};paths[p]=rows}
	out:=map[string]any{
		"checked_at":time.Now().UTC().Format(time.RFC3339),
		"router":first(paths["/system/resource"],"version","board-name","architecture-name","cpu-load","free-memory","total-memory","free-hdd-space","total-hdd-space","uptime"),
		"board":first(paths["/system/routerboard"],"model","serial-number","firmware-type","factory-firmware","current-firmware","upgrade-firmware"),
		"identity":first(paths["/system/identity"],"name"),
		"clock":first(paths["/system/clock"],"date","time","time-zone-name","gmt-offset"),
		"interfaces":pick(paths["/interface"],"name","type","running","disabled","mtu","mac-address","rx-byte","tx-byte"),
		"addresses":pick(paths["/ip/address"],"address","network","interface","disabled"),
		"routes":pick(paths["/ip/route"],"dst-address","gateway","active","disabled","distance"),
		"dhcp_clients":pick(paths["/ip/dhcp-client"],"interface","status","address","gateway","use-peer-dns","add-default-route","disabled"),
		"dhcp_servers":pick(paths["/ip/dhcp-server"],"name","interface","disabled"),
		"dhcp_leases":pick(paths["/ip/dhcp-server/lease"],"address","mac-address","host-name","status","server","last-seen","expires-after"),
		"bridges":pick(paths["/interface/bridge"],"name","mtu","actual-mtu","mac-address","protocol-mode","vlan-filtering"),
		"arp":pick(paths["/ip/arp"],"address","mac-address","interface","complete","dynamic"),
		"dns":first(paths["/ip/dns"],"servers","dynamic-servers","allow-remote-requests"),
		"firewall_filter":pick(paths["/ip/firewall/filter"],"chain","action","protocol","dst-port","in-interface-list","out-interface-list","disabled"),
		"firewall_nat":pick(paths["/ip/firewall/nat"],"chain","action","protocol","dst-port","in-interface-list","out-interface-list","to-addresses","to-ports","disabled"),
		"services":pick(paths["/ip/service"],"name","port","disabled","address"),
		"disks":pick(paths["/disk"],"slot","type","name","fs","mount-point","free","size","mount-read-only"),
	}
	writeJSON(w,http.StatusOK,out)
}
func main(){
	cfg,e:=loadConfig();if e!=nil{log.Fatal(e)}
	nets,e:=parseNetworks(cfg.allowedCIDRs);if e!=nil{log.Fatal(e)}
	router,e:=newRouter(cfg);if e!=nil{log.Fatal(e)}
	a:=&app{cfg:cfg,router:router,networks:nets,sessions:newSessionStore(),backupSem:make(chan struct{},1)}
	mux:=http.NewServeMux()
	mux.HandleFunc("GET /healthz",func(w http.ResponseWriter,r *http.Request){writeJSON(w,http.StatusOK,map[string]string{"status":"ok"})})
	mux.Handle("POST /api/v1/session/login",secureNetwork(nets,http.HandlerFunc(a.login)))
	mux.Handle("GET /api/v1/session",secureNetwork(nets,a.session(http.HandlerFunc(a.sessionInfo))))
	mux.Handle("POST /api/v1/session/logout",secureNetwork(nets,a.session(http.HandlerFunc(a.logout))))
	mux.Handle("GET /api/v1/overview",secureNetwork(nets,a.session(http.HandlerFunc(a.overview))))
	mux.Handle("POST /api/v1/backups/export",secureNetwork(nets,a.session(http.HandlerFunc(a.exportConfiguration))))
	mux.Handle("GET /",secureNetwork(nets,http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){w.Header().Set("Content-Type","text/html; charset=utf-8");w.Header().Set("Cache-Control","no-store");_,_=w.Write([]byte(indexHTML))})))
	s:=&http.Server{Addr:cfg.listen,Handler:mux,ReadHeaderTimeout:5*time.Second,ReadTimeout:15*time.Second,WriteTimeout:20*time.Second,IdleTimeout:45*time.Second,TLSConfig:&tls.Config{MinVersion:tls.VersionTLS12}}
	log.Printf("ErnestoNet Router Manager read-only listening on %s",cfg.listen)
	log.Fatal(s.ListenAndServeTLS(cfg.certFile,cfg.keyFile))
}

const indexHTML = `<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>ErnestoNet • MikroTik</title><style>
:root{color-scheme:dark;font:15px system-ui;background:#10151d;color:#e8edf5}body{max-width:1100px;margin:35px auto;padding:0 18px}h1{font-size:26px}.muted{color:#9ba9bb}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:12px}.card{background:#1b2430;border:1px solid #303d4d;border-radius:12px;padding:16px;overflow:auto}pre{white-space:pre-wrap;overflow-wrap:anywhere;font-size:12px;color:#c5d4e5}button{padding:10px 14px;border:0;border-radius:8px;background:#8db9ff;color:#102039;font-weight:650;cursor:pointer}input{display:block;width:min(100%,340px);box-sizing:border-box;margin:8px 0 14px;padding:11px;border-radius:7px;border:1px solid #526174;background:#17212d;color:#fff}.panel{background:#1b2430;border:1px solid #303d4d;border-radius:12px;padding:22px;max-width:390px}
</style><h1>ErnestoNet <span class="muted">/ Gerenciador MikroTik</span></h1><p class="muted">Painel local • diagnóstico somente leitura</p>
<section id="login" class="panel"><h2>Acesso administrativo</h2><form id="loginForm"><label>Usuário<input id="username" autocomplete="username" required></label><label>Senha<input id="password" type="password" autocomplete="current-password" required></label><button type="submit">Entrar</button></form></section>
<section id="dashboard" hidden><button onclick="load()">Atualizar diagnóstico</button> <button onclick="logout()">Sair</button><p id="status" class="muted">Conectando…</p><section class="panel"><h2>Exportar configuração</h2><p class="muted">Gera um arquivo .rsc sem senhas e chaves privadas. Use uma conta RouterOS temporária com políticas read,write,ftp,test,api,rest-api. A política write é ampla: restrinja o IP de origem ao Container e remova a conta após o uso. A senha não será armazenada.</p><form id="backupForm"><label>Usuário RouterOS temporário<input id="backupUsername" autocomplete="off" required></label><label>Senha temporária<input id="backupPassword" type="password" autocomplete="new-password" required></label><button type="submit">Gerar e baixar exportação</button></form><p id="backupStatus" class="muted"></p></section><div id="cards" class="grid"></div></section>
<p id="message" class="muted" role="status"></p><script>
let csrfToken='';
const loginBox=document.getElementById('login'),dashboard=document.getElementById('dashboard'),message=document.getElementById('message');
document.getElementById('loginForm').addEventListener('submit',async e=>{e.preventDefault();message.textContent='Validando acesso…';try{const r=await fetch('/api/v1/session/login',{method:'POST',credentials:'same-origin',headers:{'Content-Type':'application/json'},body:JSON.stringify({username:document.getElementById('username').value,password:document.getElementById('password').value})});if(!r.ok)throw Error(r.status===429?'Muitas tentativas. Aguarde cinco minutos.':'Não foi possível autenticar.');const d=await r.json();csrfToken=d.csrf_token;document.getElementById('password').value='';loginBox.hidden=true;dashboard.hidden=false;message.textContent='';await load()}catch(e){message.textContent=e.message}});
document.getElementById('backupForm').addEventListener('submit',async e=>{e.preventDefault();const status=document.getElementById('backupStatus');const password=document.getElementById('backupPassword');status.textContent='Gerando exportação temporária no MikroTik…';try{const r=await fetch('/api/v1/backups/export',{method:'POST',credentials:'same-origin',headers:{'Content-Type':'application/json','X-CSRF-Token':csrfToken},body:JSON.stringify({username:document.getElementById('backupUsername').value,password:password.value})});if(!r.ok)throw Error('Falha ao gerar exportação (HTTP '+r.status+'). Confira a conta temporária e as permissões.');const blob=await r.blob();const href=URL.createObjectURL(blob);const a=document.createElement('a');a.href=href;a.download='ernestonet-config.rsc';document.body.appendChild(a);a.click();a.remove();URL.revokeObjectURL(href);status.textContent='Exportação baixada. O arquivo é sensível; guarde-o em local seguro.'}catch(err){status.textContent=err.message}finally{password.value=''}});
async function load(){const s=document.getElementById('status');s.textContent='Consultando RouterOS…';try{const r=await fetch('/api/v1/overview',{cache:'no-store',credentials:'same-origin'});if(r.status===401){csrfToken='';dashboard.hidden=true;loginBox.hidden=false;throw Error('Sessão expirada. Entre novamente.')}if(!r.ok)throw Error('Falha HTTP '+r.status);const d=await r.json();const entries=[['Roteador',d.router],['Placa',d.board],['Identidade',d.identity],['Relógio',d.clock],['Interfaces',d.interfaces],['Bridges',d.bridges],['Endereços IP',d.addresses],['Rotas',d.routes],['DHCP clients',d.dhcp_clients],['DHCP servers',d.dhcp_servers],['Leases DHCP',d.dhcp_leases],['ARP',d.arp],['DNS',d.dns],['Firewall • filtros',d.firewall_filter],['Firewall • NAT',d.firewall_nat],['Serviços',d.services],['Armazenamento',d.disks]];document.getElementById('cards').innerHTML=entries.map(([k,v])=>'<section class="card"><b>'+esc(k)+'</b><pre>'+esc(JSON.stringify(v,null,2))+'</pre></section>').join('');s.textContent='Atualizado em '+new Date(d.checked_at).toLocaleString('pt-BR')}catch(e){s.textContent=e.message}}
async function logout(){try{await fetch('/api/v1/session/logout',{method:'POST',credentials:'same-origin',headers:{'X-CSRF-Token':csrfToken}})}finally{csrfToken='';dashboard.hidden=true;loginBox.hidden=false;document.getElementById('cards').replaceChildren();message.textContent='Sessão encerrada.'}}
async function bootstrap(){try{const r=await fetch("/api/v1/session",{credentials:"same-origin",cache:"no-store"});if(!r.ok)return;const d=await r.json();csrfToken=d.csrf_token;loginBox.hidden=true;dashboard.hidden=false;await load()}catch(e){message.textContent="Faça login para consultar o roteador."}}
function esc(s){return s.replace(/[&<>]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;'}[c]))}bootstrap();
</script></html>`
