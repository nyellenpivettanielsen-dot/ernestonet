package main

import (
	"context"
	"crypto/tls"
	"crypto/x509"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"testing"
	"strings"
)

func TestRouterClientGETUsesTLSAndAllowlist(t *testing.T) {
	var gotAuth string
	srv:=httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){
		if r.Method!=http.MethodGet {t.Errorf("method=%s",r.Method)}
		if r.URL.Path!="/rest/system/resource" {t.Errorf("path=%s",r.URL.Path)}
		if r.URL.Query().Get(".proplist")!=readFields["/system/resource"] {t.Errorf("unexpected proplist: %q",r.URL.Query().Get(".proplist"))}
		gotAuth=r.Header.Get("Authorization")
		w.Header().Set("Content-Type","application/json")
		_ = json.NewEncoder(w).Encode([]map[string]any{{"version":"7.20.8","password":"must-not-be-exposed"}})
	}))
	defer srv.Close()
	roots:=x509.NewCertPool();roots.AddCert(srv.Certificate())
	client:=&routerClient{base:srv.URL+"/rest",user:"readonly",pass:"secret",http:&http.Client{Transport:&http.Transport{TLSClientConfig:&tls.Config{RootCAs:roots,MinVersion:tls.VersionTLS12}}}}
	rows,err:=client.get(context.Background(),"/system/resource");if err!=nil{t.Fatal(err)}
	if len(rows)!=1||rows[0]["version"]!="7.20.8"{t.Fatalf("unexpected result: %#v",rows)}
	if gotAuth==""{t.Fatal("RouterOS basic auth header missing")}
	if _,err:=client.get(context.Background(),"/tool/fetch");err==nil{t.Fatal("non-allowlisted endpoint should be rejected")}
}
func TestRouterClientRejectsHTTPErrorWithoutBodyLeak(t *testing.T) {
	srv:=httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){http.Error(w,"sensitive router detail",http.StatusForbidden)}));defer srv.Close()
	roots:=x509.NewCertPool();roots.AddCert(srv.Certificate())
	client:=&routerClient{base:srv.URL+"/rest",user:"readonly",pass:"secret",http:&http.Client{Transport:&http.Transport{TLSClientConfig:&tls.Config{RootCAs:roots}}}}
	_,err:=client.get(context.Background(),"/system/resource");if err==nil{t.Fatal("expected HTTP error")}
	if got:=err.Error();got=="sensitive router detail"||got==""{t.Fatalf("unexpected error disclosure: %q",got)}
}

func TestRouterClientSupportsSingleObjectResponse(t *testing.T) {
	srv:=httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){
		w.Header().Set("Content-Type","application/json")
		_,_=w.Write([]byte(`{"identity":"test-router"}`))
	}));defer srv.Close()
	roots:=x509.NewCertPool();roots.AddCert(srv.Certificate())
	client:=&routerClient{base:srv.URL+"/rest",user:"readonly",pass:"secret",http:&http.Client{Transport:&http.Transport{TLSClientConfig:&tls.Config{RootCAs:roots}}}}
	rows,err:=client.get(context.Background(),"/system/resource")
	if err!=nil{t.Fatal(err)}
	if len(rows)!=1||rows[0]["identity"]!="test-router"{t.Fatalf("unexpected object response: %#v",rows)}
}
func TestRouterClientRejectsOversizedResponse(t *testing.T) {
	srv:=httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){
		w.Header().Set("Content-Type","application/json")
		_,_=w.Write([]byte(`[{"version":"`+strings.Repeat("x",1<<20)+`"}]`))
	}));defer srv.Close()
	roots:=x509.NewCertPool();roots.AddCert(srv.Certificate())
	client:=&routerClient{base:srv.URL+"/rest",user:"readonly",pass:"secret",http:&http.Client{Transport:&http.Transport{TLSClientConfig:&tls.Config{RootCAs:roots}}}}
	if _,err:=client.get(context.Background(),"/system/resource");err==nil{t.Fatal("expected oversized response rejection")}
}
