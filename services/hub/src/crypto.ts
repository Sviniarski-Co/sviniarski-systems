import { createCipheriv, createDecipheriv, randomBytes } from 'node:crypto';

/**
 * Szyfrowanie tokenów integracji (AES-256-GCM).
 * Format: base64(iv[12] | tag[16] | ciphertext).
 * Klucz istnieje tylko w Hubie — wyciek bazy nie ujawnia tokenów Supli/eWeLink.
 */
export function createVault(keyBase64: string) {
  const key = Buffer.from(keyBase64, 'base64');
  if (key.length !== 32) {
    throw new Error('ENCRYPTION_KEY musi mieć 32 bajty (base64).');
  }

  return {
    encrypt(plain: unknown): string {
      const iv = randomBytes(12);
      const cipher = createCipheriv('aes-256-gcm', key, iv);
      const data = Buffer.concat([
        cipher.update(JSON.stringify(plain), 'utf8'),
        cipher.final(),
      ]);
      return Buffer.concat([iv, cipher.getAuthTag(), data]).toString('base64');
    },

    decrypt<T = unknown>(payload: string): T {
      const buf = Buffer.from(payload, 'base64');
      const decipher = createDecipheriv('aes-256-gcm', key, buf.subarray(0, 12));
      decipher.setAuthTag(buf.subarray(12, 28));
      const plain = Buffer.concat([
        decipher.update(buf.subarray(28)),
        decipher.final(),
      ]).toString('utf8');
      return JSON.parse(plain) as T;
    },
  };
}

export type Vault = ReturnType<typeof createVault>;
