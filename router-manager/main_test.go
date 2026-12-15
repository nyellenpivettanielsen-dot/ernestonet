package main

import "testing"

func TestParseNetworksRejectsOpenAccess(t *testing.T) {
	for _, raw := range []string{"", "0.0.0.0/0", "::/0", "8.8.8.0/24", "not-a-cidr"} {
		if _, err := parseNetworks(raw); err == nil { t.Fatalf("expected rejection for %q", raw) }
	}
}
func TestParseNetworksAndAllowed(t *testing.T) {
	nets,err:=parseNetworks("192.168.88.0/24,10.10.0.0/24");if err!=nil{t.Fatal(err)}
	a:=app{networks:nets}
	if !a.allowed("192.168.88.10:443"){t.Fatal("LAN host should be allowed")}
	if !ipAllowed(nets,"10.10.0.2:443"){t.Fatal("VPN host should be allowed")}
	if ipAllowed(nets,"8.8.8.8:443"){t.Fatal("public host must be denied")}
	if ipAllowed(nets,"invalid"){t.Fatal("invalid remote address must be denied")}
}
func TestReadPathAllowlist(t *testing.T) {
	for _,p:=range readPaths{if p==""||p[0]!='/'{t.Fatalf("invalid allowlisted path %q",p)}}
}
