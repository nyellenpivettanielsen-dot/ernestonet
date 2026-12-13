package main

import (
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/pem"
	"math/big"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/youmark/pkcs8"
)

func TestLoadTLSCertificateDecryptsRouterOSPKCS8(t *testing.T) {
	privateKey, err := rsa.GenerateKey(rand.Reader, 1024)
	if err != nil { t.Fatal(err) }
	now := time.Now()
	template := &x509.Certificate{
		SerialNumber: big.NewInt(1),
		Subject: pkix.Name{CommonName: "localhost"},
		NotBefore: now.Add(-time.Minute),
		NotAfter: now.Add(time.Hour),
		KeyUsage: x509.KeyUsageDigitalSignature | x509.KeyUsageKeyEncipherment,
		ExtKeyUsage: []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth},
		DNSNames: []string{"localhost"},
	}
	certDER, err := x509.CreateCertificate(rand.Reader, template, template, &privateKey.PublicKey, privateKey)
	if err != nil { t.Fatal(err) }
	certPEM := pem.EncodeToMemory(&pem.Block{Type:"CERTIFICATE", Bytes:certDER})
	const passphrase = "test-only-passphrase"
	keyDER, err := pkcs8.MarshalPrivateKey(privateKey, []byte(passphrase), nil)
	if err != nil { t.Fatal(err) }
	keyPEM := pem.EncodeToMemory(&pem.Block{Type:"ENCRYPTED PRIVATE KEY", Bytes:keyDER})
	dir := t.TempDir()
	certPath, keyPath := filepath.Join(dir,"server.crt"), filepath.Join(dir,"server.key")
	if err := os.WriteFile(certPath, certPEM, 0600); err != nil { t.Fatal(err) }
	if err := os.WriteFile(keyPath, keyPEM, 0600); err != nil { t.Fatal(err) }

	if _, err := loadTLSCertificate(certPath,keyPath,passphrase); err != nil { t.Fatalf("correct passphrase rejected: %v",err) }
	if _, err := loadTLSCertificate(certPath,keyPath,"wrong-passphrase"); err == nil { t.Fatal("wrong passphrase accepted") }
	if _, err := loadTLSCertificate(certPath,keyPath,""); err == nil { t.Fatal("missing passphrase accepted") }
}
