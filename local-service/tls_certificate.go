package main

import (
	"crypto/tls"
	"crypto/x509"
	"encoding/pem"
	"errors"
	"fmt"
	"os"
	"strings"

	"github.com/youmark/pkcs8"
)

// loadTLSCertificate supports RouterOS PEM exports whose private key is
// encrypted as PKCS#8. The decrypted key is kept in memory and is never
// written back to disk.
func loadTLSCertificate(certFile, keyFile, passphrase string) (tls.Certificate, error) {
	certPEM, err := os.ReadFile(certFile)
	if err != nil {
		return tls.Certificate{}, fmt.Errorf("read certificate: %w", err)
	}
	keyPEM, err := os.ReadFile(keyFile)
	if err != nil {
		return tls.Certificate{}, fmt.Errorf("read private key: %w", err)
	}
	defer clear(keyPEM)

	block, rest := pem.Decode(keyPEM)
	if block == nil || len(strings.TrimSpace(string(rest))) != 0 {
		return tls.Certificate{}, errors.New("private key is not a single valid PEM block")
	}
	if block.Type == "ENCRYPTED PRIVATE KEY" {
		if passphrase == "" {
			return tls.Certificate{}, errors.New("TLS_KEY_PASSPHRASE is required for encrypted RouterOS private key")
		}
		privateKey, parseErr := pkcs8.ParsePKCS8PrivateKey(block.Bytes, []byte(passphrase))
		if parseErr != nil {
			return tls.Certificate{}, fmt.Errorf("decrypt PKCS#8 private key (check TLS_KEY_PASSPHRASE): %w", parseErr)
		}
		plainDER, marshalErr := x509.MarshalPKCS8PrivateKey(privateKey)
		if marshalErr != nil {
			return tls.Certificate{}, fmt.Errorf("encode decrypted private key: %w", marshalErr)
		}
		plainPEM := pem.EncodeToMemory(&pem.Block{Type: "PRIVATE KEY", Bytes: plainDER})
		clear(plainDER)
		defer clear(plainPEM)
		return tls.X509KeyPair(certPEM, plainPEM)
	}
	return tls.X509KeyPair(certPEM, keyPEM)
}
