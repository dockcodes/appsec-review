# CRY - Cryptography & sensitive data
OWASP: A04:2025; A02:2021; A3:2017; A6:2013; A7,A9:2010; A8,A9:2007; A8:2003/04; LLM02:2025

- **CRY1 Classify & minimize.** Know which fields are secrets, credentials, PII, financial, health, tenant business data. Collect only what's needed; retention and deletion defined; test/stage data anonymized.
- **CRY2 In transit.** TLS 1.2+ (prefer 1.3) for all external traffic and internal hops carrying secrets/PII where feasible; HSTS; no mixed content. Outbound clients verify certificates - never `verify=false`, `CURLOPT_SSL_VERIFYPEER=0`, `withoutVerifying()`, `rejectUnauthorized:false`, `NODE_TLS_REJECT_UNAUTHORIZED=0`, `InsecureSkipVerify`.
- **CRY3 At rest.** Secrets and sensitive columns encrypted with authenticated encryption (AES-256-GCM, ChaCha20-Poly1305, libsodium, framework `encrypt()`/encrypted casts). Never ECB, unauthenticated CBC, static/reused IV or nonce, DES/3DES/RC4. Backups and dumps encrypted with access control.
- **CRY4 No home-made crypto.** Base64/XOR/rot/obfuscation is not encryption. Integrity hashes SHA-256+; MD5/SHA-1 only for non-security checksums/cache keys. Passwords -> AUTH1.
- **CRY5 Randomness.** Tokens, ids, OTPs, nonces, salts, invite codes from CSPRNG (`random_bytes`, `random_int`, `Str::random`, `crypto.randomBytes`, `crypto.randomUUID`, `secrets`). Never `rand`, `mt_rand`, `uniqid`, `Math.random`, timestamps, sequences.
- **CRY6 Secrets management.** Not in source, images, client bundles, logs, error pages, URLs, prompts, analytics. From env/secret manager; separate per environment; rotatable without code change; leaked -> rotate, not just delete. Client bundles carry only public values (check `NEXT_PUBLIC_*`, `VITE_*`, `MIX_*`, `PUBLIC_*`). Stored integration secrets are write-only in UI (never echoed back; blank = keep).
- **CRY7 Constant-time compare** for secrets, tokens, HMACs, OTPs (`hash_equals`, `crypto.timingSafeEqual`, `hmac.compare_digest`).
- **CRY8 Signatures/HMAC.** HMAC-SHA256+ with >=256-bit key over the exact raw payload + timestamp; verify before parsing/acting; asymmetric keys RSA >= 2048/ECDSA P-256/Ed25519.
- **CRY9 Exposure channels.** Sensitive data never in GET params (logs, Referer, history), `Cache-Control: no-store` on authenticated sensitive responses, not cached by CDN/service worker, scrubbed from error trackers/APM, masked in UI where the full value isn't needed, not in emails beyond need.
- **CRY10 Key lifecycle.** Keys have owners, storage (KMS/HSM where available), rotation plan (incl. app key with re-encryption path), revocation; no key reuse across purposes (encryption != signing != HMAC).
- **CRY11 Legacy protocols.** No SSLv3/TLS 1.0/1.1, RC4, 3DES, RSA < 2048, SHA-1 signatures, PKCS#1 v1.5 encryption, deprecated `createCipher` (no IV).
