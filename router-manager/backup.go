package main

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"
)

const maxConfigExport = 4 << 20

func (c *routerClient) request(ctx context.Context,method,path string,payload any,limit int64)([]byte,error) {
	if method==http.MethodPost && path!="/export" && path!="/file/read" {
		return nil,errors.New("comando RouterOS não permitido")
	}
	if method!=http.MethodPost {
		return nil,errors.New("somente POST tipado é permitido nesta operação")
	}
	endpoint:=c.base+path
	var body io.Reader
	if payload!=nil {
		encoded,err:=json.Marshal(payload);if err!=nil{return nil,err}
		body=bytes.NewReader(encoded)
	}
	req,err:=http.NewRequestWithContext(ctx,method,endpoint,body);if err!=nil{return nil,err}
	req.SetBasicAuth(c.user,c.pass)
	if payload!=nil {req.Header.Set("Content-Type","application/json")}
	resp,err:=c.http.Do(req);if err!=nil{return nil,err};defer resp.Body.Close()
	if resp.StatusCode<200||resp.StatusCode>=300 {return nil,fmt.Errorf("RouterOS respondeu HTTP %d",resp.StatusCode)}
	data,err:=io.ReadAll(io.LimitReader(resp.Body,limit+1));if err!=nil{return nil,err}
	if int64(len(data))>limit{return nil,errors.New("resposta RouterOS excede o limite permitido")}
	return data,nil
}
func (c *routerClient) deleteExport(ctx context.Context,filename string)error {
	if !strings.HasPrefix(filename,"ernestonet-export-")||!strings.HasSuffix(filename,".rsc") {
		return errors.New("nome de arquivo temporário inválido")
	}
	core:=strings.TrimSuffix(strings.TrimPrefix(filename,"ernestonet-export-"),".rsc")
	if core=="" {return errors.New("nome de arquivo temporário inválido")}
	for _,ch:=range core {if !(ch>='a'&&ch<='z')&&!(ch>='A'&&ch<='Z')&&!(ch>='0'&&ch<='9')&&ch!='-'&&ch!='_' {return errors.New("nome de arquivo temporário inválido")}}
	endpoint:=c.base+"/file/"+url.PathEscape(filename)
	req,err:=http.NewRequestWithContext(ctx,http.MethodDelete,endpoint,nil);if err!=nil{return err}
	req.SetBasicAuth(c.user,c.pass)
	resp,err:=c.http.Do(req);if err!=nil{return err};defer resp.Body.Close()
	if resp.StatusCode<200||resp.StatusCode>=300{return fmt.Errorf("RouterOS respondeu HTTP %d ao remover exportação temporária",resp.StatusCode)}
	_,_=io.Copy(io.Discard,io.LimitReader(resp.Body,4096))
	return nil
}
func (c *routerClient) exportText(ctx context.Context)(content []byte,filename string,retErr error) {
	suffix,err:=randomToken();if err!=nil{return nil,"",err}
	suffix=strings.NewReplacer("-","","_","").Replace(suffix)
	base:="ernestonet-export-"+time.Now().UTC().Format("20060102T150405")+"-"+suffix[:8]
	fileName:=base+".rsc"
	defer func(){
		cleanupCtx,cancel:=context.WithTimeout(context.Background(),8*time.Second);defer cancel()
		if err:=c.deleteExport(cleanupCtx,fileName);err!=nil {
			if retErr==nil {retErr=fmt.Errorf("exportação obtida, mas não foi possível apagar o arquivo temporário: %w",err)}
		}
	}()
	if _,err=c.request(ctx,http.MethodPost,"/export",map[string]string{"file":base,"compact":""},64<<10);err!=nil{return nil,"",err}
	var out bytes.Buffer
	for offset:=0;offset<=maxConfigExport; {
		raw,readErr:=c.request(ctx,http.MethodPost,"/file/read",map[string]string{"file":fileName,"chunk-size":"32768","offset":strconv.Itoa(offset)},64<<10)
		if readErr!=nil{return nil,"",readErr}
		trimmed:=bytes.TrimSpace(raw)
		var rows []map[string]any
		if len(trimmed)>0&&trimmed[0]=='{' {
			var one map[string]any;if err=json.Unmarshal(trimmed,&one);err!=nil{return nil,"",err};rows=[]map[string]any{one}
		} else if err=json.Unmarshal(trimmed,&rows);err!=nil{return nil,"",err}
		if len(rows)==0{return nil,"",errors.New("RouterOS não retornou dados do arquivo de exportação")}
		chunk,ok:=rows[0]["data"].(string);if !ok{return nil,"",errors.New("resposta de leitura de arquivo inválida")}
		if chunk=="" {break}
		chunkBytes:=[]byte(chunk)
		if len(chunkBytes)>32768{return nil,"",errors.New("RouterOS retornou bloco maior que 32 KiB")}
		if out.Len()+len(chunkBytes)>maxConfigExport{return nil,"",errors.New("exportação excede 4 MiB; operação cancelada")}
		_,_=out.Write(chunkBytes)
		offset+=len(chunkBytes)
		if offset>maxConfigExport{return nil,"",errors.New("exportação excede 4 MiB; operação cancelada")}
	}
	if out.Len()==0{return nil,"",errors.New("exportação RouterOS vazia")}
	return out.Bytes(),fileName,nil
}
func (a *app) exportConfiguration(w http.ResponseWriter,r *http.Request) {
	select {case a.backupSem<-struct{}{}:defer func(){<-a.backupSem}();default:http.Error(w,"já existe uma exportação em andamento",http.StatusTooManyRequests);return}
	r.Body=http.MaxBytesReader(w,r.Body,4096)
	var input struct {Username string `json:"username"`;Password string `json:"password"`}
	dec:=json.NewDecoder(r.Body);dec.DisallowUnknownFields()
	if err:=dec.Decode(&input);err!=nil {http.Error(w,"requisição inválida",http.StatusBadRequest);return}
	var extra any;if err:=dec.Decode(&extra);err!=io.EOF {http.Error(w,"requisição inválida",http.StatusBadRequest);return}
	if mediaType:=strings.ToLower(strings.TrimSpace(strings.Split(r.Header.Get("Content-Type"),";")[0]));mediaType!="application/json" {http.Error(w,"Content-Type inválido",http.StatusUnsupportedMediaType);return}
	if strings.TrimSpace(input.Username)==""||len(input.Username)>128||input.Password==""||len(input.Password)>256 {
		http.Error(w,"credenciais temporárias inválidas",http.StatusBadRequest);return
	}
	temporary:=*a.router
	temporary.user=input.Username
	temporary.pass=input.Password
	ctx,cancel:=context.WithTimeout(r.Context(),2*time.Minute);defer cancel()
	data,filename,err:=temporary.exportText(ctx)
	if err!=nil {log.Printf("RouterOS configuration export failed: %v",err);http.Error(w,"não foi possível gerar e limpar a exportação no MikroTik",http.StatusBadGateway);return}
	log.Printf("RouterOS text configuration export completed for administrator %q",a.cfg.adminUser)
	w.Header().Set("Content-Type","text/plain; charset=utf-8")
	w.Header().Set("Content-Disposition",fmt.Sprintf("attachment; filename=%q",filename))
	w.Header().Set("Cache-Control","no-store")
	w.Header().Set("X-Content-Type-Options","nosniff")
	w.WriteHeader(http.StatusOK)
	_,_=w.Write(data)
}
