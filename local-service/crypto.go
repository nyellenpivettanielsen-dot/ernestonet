package main

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"encoding/base64"
	"fmt"
	"io"
	"os"
	"path/filepath"
)

type passwordVault struct { aead cipher.AEAD }

func newPasswordVault(encodedKey string) (*passwordVault,error) {
	key,err:=base64.StdEncoding.DecodeString(encodedKey)
	if err!=nil || len(key)!=32 { return nil,fmt.Errorf("DATA_ENCRYPTION_KEY must be base64 for exactly 32 random bytes") }
	block,err:=aes.NewCipher(key)
	if err!=nil { return nil,err }
	aead,err:=cipher.NewGCM(block)
	if err!=nil { return nil,err }
	return &passwordVault{aead:aead},nil
}

// loadOrCreateDataEncryptionKey persists a cryptographically random key beside
// the state file. It refuses to invent a replacement when state already exists.
func loadOrCreateDataEncryptionKey(envKey, dataFile string) (string, error) {
	if envKey != "" {
		if _, err := newPasswordVault(envKey); err != nil { return "", err }
		return envKey, nil
	}
	keyPath := dataFile + ".key"
	raw, err := os.ReadFile(keyPath)
	if err == nil {
		key := string(raw)
		if _, err := newPasswordVault(key); err != nil { return "", fmt.Errorf("stored encryption key is invalid: %w", err) }
		return key, nil
	}
	if !os.IsNotExist(err) { return "", fmt.Errorf("read encryption key file: %w", err) }
	if info, statErr := os.Stat(dataFile); statErr == nil && info.Size() > 0 {
		return "", fmt.Errorf("DATA_ENCRYPTION_KEY is empty and existing state has no key file; refusing to generate a replacement")
	} else if statErr != nil && !os.IsNotExist(statErr) {
		return "", fmt.Errorf("inspect state file: %w", statErr)
	}
	if err := os.MkdirAll(filepath.Dir(keyPath), 0700); err != nil { return "", fmt.Errorf("create key directory: %w", err) }
	keyBytes := make([]byte, 32)
	if _, err := io.ReadFull(rand.Reader, keyBytes); err != nil { return "", fmt.Errorf("generate encryption key: %w", err) }
	key := base64.StdEncoding.EncodeToString(keyBytes)
	f, err := os.OpenFile(keyPath, os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0600)
	if err != nil {
		if os.IsExist(err) {
			raw, readErr := os.ReadFile(keyPath)
			if readErr != nil { return "", readErr }
			key = string(raw)
			if _, validateErr := newPasswordVault(key); validateErr != nil { return "", validateErr }
			return key, nil
		}
		return "", fmt.Errorf("persist encryption key: %w", err)
	}
	if _, err := f.WriteString(key); err != nil { _ = f.Close(); _ = os.Remove(keyPath); return "", fmt.Errorf("write encryption key: %w", err) }
	if err := f.Sync(); err != nil { _ = f.Close(); _ = os.Remove(keyPath); return "", fmt.Errorf("sync encryption key: %w", err) }
	if err := f.Close(); err != nil { return "", fmt.Errorf("close encryption key: %w", err) }
	return key, nil
}

func (v *passwordVault) seal(plaintext string) (string,error) {
	nonce:=make([]byte,v.aead.NonceSize())
	if _,err:=io.ReadFull(rand.Reader,nonce); err!=nil { return "",err }
	ciphertext:=v.aead.Seal(nonce,nonce,[]byte(plaintext),nil)
	return base64.RawStdEncoding.EncodeToString(ciphertext),nil
}

func (v *passwordVault) open(encoded string) (string,error) {
	raw,err:=base64.RawStdEncoding.DecodeString(encoded)
	if err!=nil || len(raw)<v.aead.NonceSize() { return "",fmt.Errorf("invalid encrypted password") }
	nonce:=raw[:v.aead.NonceSize()]
	plain,err:=v.aead.Open(nil,nonce,raw[v.aead.NonceSize():],nil)
	if err!=nil { return "",fmt.Errorf("cannot decrypt account password") }
	return string(plain),nil
}
