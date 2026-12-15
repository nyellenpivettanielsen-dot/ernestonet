package main

import (
	"context"
	"crypto/tls"
	"crypto/x509"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

func TestExportTextCreatesReadsAndDeletesTemporaryFile(t *testing.T) {
	var filename string
	deleted:=false
	srv:=httptest.NewTLSServer(http.HandlerFunc(func(w http.ResponseWriter,r *http.Request){
		w.Header().Set("Content-Type","application/json")
		switch {
		case r.Method==http.MethodPost&&r.URL.Path=="/rest/export":
			var body map[string]string
			if err:=json.NewDecoder(r.Body).Decode(&body);err!=nil{t.Error(err)}
			if body["compact"]!=""||!strings.HasPrefix(body["file"],"ernestonet-export-"){t.Errorf("unexpected export payload: %#v",body)}
			filename=body["file"]+".rsc"
			_,_=w.Write([]byte("[]"))
		case r.Method==http.MethodPost&&r.URL.Path=="/rest/file/read":
			var body map[string]string
			if err:=json.NewDecoder(r.Body).Decode(&body);err!=nil{t.Error(err)}
			if body["file"]!=filename||body["chunk-size"]!="32768"{t.Errorf("unexpected file read payload: %#v",body)}
			if body["offset"]=="0"{_,_=w.Write([]byte(`[{"data":"# router config\n"}]`))}else{_,_=w.Write([]byte(`[{"data":""}]`))}
		case r.Method==http.MethodDelete&&strings.HasPrefix(r.URL.Path,"/rest/file/"):
			if !strings.HasSuffix(r.URL.Path,filename){t.Errorf("unexpected delete path %s",r.URL.Path)}
			deleted=true
			_,_=w.Write([]byte("[]"))
		default:
			http.Error(w,"unexpected endpoint",http.StatusNotFound)
		}
	}))
	defer srv.Close()
	roots:=x509.NewCertPool();roots.AddCert(srv.Certificate())
	client:=&routerClient{base:srv.URL+"/rest",user:"backup-user",pass:"temporary",http:&http.Client{Transport:&http.Transport{TLSClientConfig:&tls.Config{RootCAs:roots}}}}
	data,name,err:=client.exportText(context.Background())
	if err!=nil{t.Fatal(err)}
	if string(data)!="# router config\n"{t.Fatalf("unexpected export content %q",data)}
	if !strings.HasPrefix(name,"ernestonet-export-")||!strings.HasSuffix(name,".rsc"){t.Fatalf("unexpected generated filename %q",name)}
	if !deleted{t.Fatal("temporary export file was not deleted")}
}
func TestRouterRequestRejectsArbitraryPOSTPath(t *testing.T) {
	client:=&routerClient{base:"https://router.invalid/rest",user:"x",pass:"y",http:http.DefaultClient}
	if _,err:=client.request(context.Background(),http.MethodPost,"/system/script/run",map[string]string{".id":"*1"},1024);err==nil{t.Fatal("arbitrary RouterOS POST path must be rejected")}
}
func TestDeleteExportRejectsUserControlledPath(t *testing.T) {
	client:=&routerClient{base:"https://router.invalid/rest",user:"x",pass:"y",http:http.DefaultClient}
	if err:=client.deleteExport(context.Background(),"../../system/identity");err==nil{t.Fatal("unsafe file path must be rejected")}
}
