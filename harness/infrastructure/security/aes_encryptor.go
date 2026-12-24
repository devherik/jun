// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package security

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/pbkdf2"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"runtime"
	"strings"

	"github.com/devherik/jun-harness/core/usecase"
)

const (
	// passphraseKDFIterations follows the OWASP guidance for PBKDF2-HMAC-SHA256.
	passphraseKDFIterations = 600_000
	// passphraseKDFSalt is a fixed, domain-separated salt: the derived key must be
	// reproducible across restarts from the passphrase alone, so it cannot be random.
	passphraseKDFSalt = "jun-harness/secret-encryption/passphrase/v1"
	aesKeySize        = 32
)

// ErrInsecureKeyFilePermissions is returned when the master key file is readable
// or writable by group/other, or is not a regular file.
var ErrInsecureKeyFilePermissions = errors.New("insecure master key file permissions")

// AESSecretEncryptor implements usecase.SecretEncryptor using AES-256-GCM.
type AESSecretEncryptor struct {
	key []byte
}

// NewAESSecretEncryptor initializes an AES-256 encryptor checking the JUN_ENCRYPTION_KEY env var
// or falling back to the standard local master key file (.jun_master_key).
func NewAESSecretEncryptor() (*AESSecretEncryptor, error) {
	if envKey := os.Getenv("JUN_ENCRYPTION_KEY"); strings.TrimSpace(envKey) != "" {
		return NewAESSecretEncryptorFromKey(envKey)
	}

	homeDir, err := os.UserHomeDir()
	if err != nil {
		homeDir = "."
	}
	keyFilePath := filepath.Join(homeDir, ".jun_master_key")
	return NewAESSecretEncryptorWithKeyFile(keyFilePath)
}

// NewAESSecretEncryptorFromKey creates an encryptor from a 64-char hex-encoded 32-byte key (used as-is)
// or from a passphrase, which is stretched with PBKDF2-HMAC-SHA256.
func NewAESSecretEncryptorFromKey(rawKey string) (*AESSecretEncryptor, error) {
	if decoded, err := hex.DecodeString(rawKey); err == nil && len(decoded) == aesKeySize {
		return &AESSecretEncryptor{key: decoded}, nil
	}

	keyBytes, err := pbkdf2.Key(sha256.New, rawKey, []byte(passphraseKDFSalt), passphraseKDFIterations, aesKeySize)
	if err != nil {
		return nil, fmt.Errorf("failed to derive key from passphrase: %w", err)
	}
	return &AESSecretEncryptor{key: keyBytes}, nil
}

// NewAESSecretEncryptorWithKeyFile creates or loads a 256-bit symmetric key from a dedicated key file.
func NewAESSecretEncryptorWithKeyFile(filePath string) (*AESSecretEncryptor, error) {
	info, statErr := os.Stat(filePath)
	if statErr != nil && !errors.Is(statErr, os.ErrNotExist) {
		return nil, fmt.Errorf("failed to stat encryption key file: %w", statErr)
	}

	if errors.Is(statErr, os.ErrNotExist) {
		// Generate fresh 32-byte cryptographically secure key
		key := make([]byte, aesKeySize)
		if _, err := io.ReadFull(rand.Reader, key); err != nil {
			return nil, fmt.Errorf("failed to generate random encryption key: %w", err)
		}

		dir := filepath.Dir(filePath)
		if err := os.MkdirAll(dir, 0700); err != nil {
			return nil, fmt.Errorf("failed to create directory for key file: %w", err)
		}

		if err := os.WriteFile(filePath, key, 0600); err != nil {
			return nil, fmt.Errorf("failed to write key file: %w", err)
		}

		return &AESSecretEncryptor{key: key}, nil
	}

	// Fail closed: an existing key that other users can read offers no confidentiality.
	if !info.Mode().IsRegular() {
		return nil, fmt.Errorf("%w: %s is not a regular file", ErrInsecureKeyFilePermissions, filePath)
	}
	if runtime.GOOS != "windows" && info.Mode().Perm()&0o077 != 0 {
		return nil, fmt.Errorf("%w: %s has mode %04o, expected 0600", ErrInsecureKeyFilePermissions, filePath, info.Mode().Perm())
	}

	cleanPath := filepath.Clean(filePath)
	// #nosec G304 -- key file path is controlled configuration
	key, err := os.ReadFile(cleanPath)
	if err != nil {
		return nil, fmt.Errorf("failed to read encryption key file: %w", err)
	}

	if len(key) == aesKeySize {
		return &AESSecretEncryptor{key: key}, nil
	}

	// If key file is not exactly 32 bytes, derive a SHA-256 hash
	hash := sha256.Sum256(key)
	return &AESSecretEncryptor{key: hash[:]}, nil
}

// ciphertextV2Prefix marks ciphertexts sealed with AAD. Unprefixed values are legacy v1
// ciphertexts (sealed without AAD), which are still decrypted but never produced.
const ciphertextV2Prefix = "v2:"

func (e *AESSecretEncryptor) newGCM() (cipher.AEAD, error) {
	block, err := aes.NewCipher(e.key)
	if err != nil {
		return nil, fmt.Errorf("failed to initialize aes cipher: %w", err)
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		return nil, fmt.Errorf("failed to initialize gcm mode: %w", err)
	}
	return gcm, nil
}

// Encrypt seals plaintext with AES-256-GCM under a random 12-byte nonce, authenticating aad,
// and returns "v2:" + base64(nonce || ciphertext).
func (e *AESSecretEncryptor) Encrypt(plainText, aad string) (string, error) {
	if plainText == "" {
		return "", nil
	}

	gcm, err := e.newGCM()
	if err != nil {
		return "", err
	}

	nonce := make([]byte, gcm.NonceSize())
	if _, err := io.ReadFull(rand.Reader, nonce); err != nil {
		return "", fmt.Errorf("failed to generate random nonce: %w", err)
	}

	sealed := gcm.Seal(nonce, nonce, []byte(plainText), []byte(aad))
	return ciphertextV2Prefix + base64.StdEncoding.EncodeToString(sealed), nil
}

// Decrypt opens a v2 ciphertext, which must have been sealed with the same aad. Unprefixed legacy
// v1 ciphertexts were sealed without AAD and are opened without it; aad is ignored for them.
func (e *AESSecretEncryptor) Decrypt(cipherText, aad string) (string, error) {
	if cipherText == "" {
		return "", nil
	}

	gcm, err := e.newGCM()
	if err != nil {
		return "", err
	}

	if body, ok := strings.CutPrefix(cipherText, ciphertextV2Prefix); ok {
		// A v2-prefixed value claims to be encrypted: any malformation is a hard error, never
		// ErrSecretNotEncrypted, so it cannot be passed through as a legacy plaintext secret.
		data, err := base64.StdEncoding.DecodeString(body)
		if err != nil {
			return "", fmt.Errorf("malformed v2 ciphertext: %w", err)
		}
		if len(data) < gcm.NonceSize() {
			return "", errors.New("malformed v2 ciphertext: missing nonce")
		}
		return openGCM(gcm, data, []byte(aad))
	}

	data, err := base64.StdEncoding.DecodeString(cipherText)
	if err != nil {
		return "", fmt.Errorf("%w: failed to decode base64 ciphertext: %v", usecase.ErrSecretNotEncrypted, err)
	}
	if len(data) < gcm.NonceSize() {
		return "", fmt.Errorf("%w: ciphertext too short: missing valid nonce", usecase.ErrSecretNotEncrypted)
	}
	return openGCM(gcm, data, nil)
}

func openGCM(gcm cipher.AEAD, data, aad []byte) (string, error) {
	nonce, sealed := data[:gcm.NonceSize()], data[gcm.NonceSize():]
	plain, err := gcm.Open(nil, nonce, sealed, aad)
	if err != nil {
		return "", fmt.Errorf("failed to decrypt ciphertext: %w", err)
	}
	return string(plain), nil
}
