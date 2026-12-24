// Copyright 2026 Herik Colares (Olive Labs)
// SPDX-License-Identifier: Apache-2.0

package security

import (
	"crypto/aes"
	"crypto/cipher"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"

	"github.com/devherik/jun-harness/core/usecase"
)

const testAAD = "llm_provider:test-id"

func newTestEncryptor(t *testing.T) *AESSecretEncryptor {
	t.Helper()
	enc, err := NewAESSecretEncryptorFromKey("0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef")
	if err != nil {
		t.Fatalf("new encryptor: %v", err)
	}
	return enc
}

// sealV1 reproduces the pre-v2 format: base64(nonce || gcmSeal(plain)) with no AAD and no prefix.
func sealV1(t *testing.T, key []byte, plain string) string {
	t.Helper()
	block, err := aes.NewCipher(key)
	if err != nil {
		t.Fatalf("cipher: %v", err)
	}
	gcm, err := cipher.NewGCM(block)
	if err != nil {
		t.Fatalf("gcm: %v", err)
	}
	nonce := make([]byte, gcm.NonceSize())
	return base64.StdEncoding.EncodeToString(gcm.Seal(nonce, nonce, []byte(plain), nil))
}

func TestAESSecretEncryptor_EmitsVersionedV2Ciphertext(t *testing.T) {
	ct, err := newTestEncryptor(t).Encrypt("secret", testAAD)
	if err != nil {
		t.Fatalf("encrypt: %v", err)
	}
	if !strings.HasPrefix(ct, "v2:") {
		t.Fatalf("expected v2: prefix, got %q", ct)
	}
}

func TestAESSecretEncryptor_AADMismatchFailsClosed(t *testing.T) {
	enc := newTestEncryptor(t)
	ct, err := enc.Encrypt("secret", "llm_provider:a")
	if err != nil {
		t.Fatalf("encrypt: %v", err)
	}
	plain, err := enc.Decrypt(ct, "llm_provider:b")
	if err == nil {
		t.Fatalf("expected AAD mismatch to fail, got plaintext %q", plain)
	}
	// Must not be mistaken for a legacy plaintext value, or the ciphertext would be returned as the secret.
	if errors.Is(err, usecase.ErrSecretNotEncrypted) {
		t.Fatalf("AAD mismatch must not wrap ErrSecretNotEncrypted: %v", err)
	}
}

func TestAESSecretEncryptor_DecryptsLegacyV1Ciphertext(t *testing.T) {
	enc := newTestEncryptor(t)
	legacy := sealV1(t, enc.key, "legacy-secret")

	plain, err := enc.Decrypt(legacy, "any-aad")
	if err != nil || plain != "legacy-secret" {
		t.Fatalf("expected legacy v1 decrypt, got %q, err %v", plain, err)
	}
}

func TestAESSecretEncryptor_MalformedV2IsNotTreatedAsPlaintext(t *testing.T) {
	_, err := newTestEncryptor(t).Decrypt("v2:!!!not-base64", testAAD)
	if err == nil || errors.Is(err, usecase.ErrSecretNotEncrypted) {
		t.Fatalf("expected a hard decryption error for malformed v2 ciphertext, got %v", err)
	}
}

func TestAESSecretEncryptor_Roundtrip(t *testing.T) {
	tempDir := t.TempDir()
	keyFile := filepath.Join(tempDir, "master.key")

	encryptor, err := NewAESSecretEncryptorWithKeyFile(keyFile)
	if err != nil {
		t.Fatalf("failed to create encryptor: %v", err)
	}

	secret := "sk-ant-api-test-key-12345-very-secret"

	cipherText, err := encryptor.Encrypt(secret, testAAD)
	if err != nil {
		t.Fatalf("encryption failed: %v", err)
	}

	if cipherText == secret {
		t.Fatalf("expected encrypted ciphertext to differ from plaintext secret")
	}

	decrypted, err := encryptor.Decrypt(cipherText, testAAD)
	if err != nil {
		t.Fatalf("decryption failed: %v", err)
	}

	if decrypted != secret {
		t.Fatalf("expected decrypted text %q, got %q", secret, decrypted)
	}
}

func TestAESSecretEncryptor_EnvKey(t *testing.T) {
	// 32-byte hex key for AES-256
	testKey := "0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef"
	os.Setenv("JUN_ENCRYPTION_KEY", testKey)
	defer os.Unsetenv("JUN_ENCRYPTION_KEY")

	encryptor, err := NewAESSecretEncryptor()
	if err != nil {
		t.Fatalf("failed to create encryptor from env: %v", err)
	}

	secret := "gemini-ai-key-secret-987"
	cipherText, err := encryptor.Encrypt(secret, testAAD)
	if err != nil {
		t.Fatalf("encryption failed: %v", err)
	}

	decrypted, err := encryptor.Decrypt(cipherText, testAAD)
	if err != nil {
		t.Fatalf("decryption failed: %v", err)
	}

	if decrypted != secret {
		t.Fatalf("expected %q, got %q", secret, decrypted)
	}
}

func TestAESSecretEncryptor_EmptyAndInvalidCipher(t *testing.T) {
	tempDir := t.TempDir()
	keyFile := filepath.Join(tempDir, "master.key")

	encryptor, err := NewAESSecretEncryptorWithKeyFile(keyFile)
	if err != nil {
		t.Fatalf("failed to create encryptor: %v", err)
	}

	// Empty string should return empty string without error
	encEmpty, err := encryptor.Encrypt("", testAAD)
	if err != nil {
		t.Fatalf("unexpected error encrypting empty string: %v", err)
	}
	if encEmpty != "" {
		t.Fatalf("expected empty string for empty input, got %q", encEmpty)
	}

	decEmpty, err := encryptor.Decrypt("", testAAD)
	if err != nil {
		t.Fatalf("unexpected error decrypting empty string: %v", err)
	}
	if decEmpty != "" {
		t.Fatalf("expected empty string for empty input, got %q", decEmpty)
	}

	// Invalid ciphertext should return error
	_, err = encryptor.Decrypt("invalid-not-base64-or-gcm-tag", testAAD)
	if err == nil {
		t.Fatalf("expected error decrypting corrupted ciphertext, got nil")
	}
}

func TestAESSecretEncryptorWithKeyFile_RejectsLoosePermissions(t *testing.T) {
	if runtime.GOOS == "windows" {
		t.Skip("POSIX permission bits are not enforced on Windows")
	}

	for _, mode := range []os.FileMode{0o644, 0o640, 0o604} {
		t.Run(mode.String(), func(t *testing.T) {
			keyFile := filepath.Join(t.TempDir(), "master.key")
			if err := os.WriteFile(keyFile, make([]byte, 32), mode); err != nil {
				t.Fatalf("write key file: %v", err)
			}
			// Explicitly chmod because process umask may have stripped bits during WriteFile.
			if err := os.Chmod(keyFile, mode); err != nil {
				t.Fatalf("chmod key file: %v", err)
			}

			_, err := NewAESSecretEncryptorWithKeyFile(keyFile)
			if !errors.Is(err, ErrInsecureKeyFilePermissions) {
				t.Fatalf("mode %04o: expected ErrInsecureKeyFilePermissions, got %v", mode, err)
			}
		})
	}

	t.Run("0600_accepted", func(t *testing.T) {
		keyFile := filepath.Join(t.TempDir(), "master.key")
		if err := os.WriteFile(keyFile, make([]byte, 32), 0o600); err != nil {
			t.Fatalf("write key file: %v", err)
		}
		enc, err := NewAESSecretEncryptorWithKeyFile(keyFile)
		if err != nil {
			t.Fatalf("expected 0600 key file to load, got %v", err)
		}
		ct, err := enc.Encrypt("ok", testAAD)
		if err != nil {
			t.Fatalf("encrypt: %v", err)
		}
		if got, err := enc.Decrypt(ct, testAAD); err != nil || got != "ok" {
			t.Fatalf("roundtrip failed: got %q, err %v", got, err)
		}
	})
}

func TestAESSecretEncryptorWithKeyFile_RejectsDirectory(t *testing.T) {
	_, err := NewAESSecretEncryptorWithKeyFile(t.TempDir())
	if err == nil {
		t.Fatal("expected error when key path is a directory, got nil")
	}
}

func TestAESSecretEncryptorFromKey_PassphraseUsesPBKDF2NotRawSHA256(t *testing.T) {
	const passphrase = "local-dev-passphrase"

	encA, err := NewAESSecretEncryptorFromKey(passphrase)
	if err != nil {
		t.Fatalf("encA: %v", err)
	}
	encB, err := NewAESSecretEncryptorFromKey(passphrase)
	if err != nil {
		t.Fatalf("encB: %v", err)
	}

	ct, err := encA.Encrypt("api-secret", testAAD)
	if err != nil {
		t.Fatalf("encrypt: %v", err)
	}
	plain, err := encB.Decrypt(ct, testAAD)
	if err != nil || plain != "api-secret" {
		t.Fatalf("expected deterministic passphrase roundtrip, got %q, err %v", plain, err)
	}

	// Verify derivation is no longer a raw SHA-256 hash of the passphrase.
	legacyHash := sha256.Sum256([]byte(passphrase))
	legacyEnc, err := NewAESSecretEncryptorFromKey(hex.EncodeToString(legacyHash[:]))
	if err != nil {
		t.Fatalf("legacyEnc: %v", err)
	}
	if _, err := legacyEnc.Decrypt(ct, testAAD); err == nil {
		t.Fatal("passphrase key must use PBKDF2, not raw SHA-256")
	}
}
