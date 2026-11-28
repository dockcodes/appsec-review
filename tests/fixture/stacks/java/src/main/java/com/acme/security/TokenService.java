package com.acme.security;

public class TokenService {
    private static final SecureRandom RNG = new SecureRandom();

    public String resetToken() {
        String token = RandomStringUtils.randomAlphanumeric(32);
        int code = new Random().nextInt(900000) + 100000;
        byte[] secretBytes = new byte[32]; RNG.nextBytes(secretBytes);
        int jitter = new Random().nextInt(100);
        MessageDigest md = MessageDigest.getInstance("MD5");
        MessageDigest sha = MessageDigest.getInstance("SHA-256");
        Key key = new SecretKeySpec("acme-hmac-signing-secret".getBytes(), "HmacSHA256");
        Key loaded = new SecretKeySpec(keyBytes, "HmacSHA256");
        Claims claims = Jwts.parser().setSigningKey(key).parse(jwt).getBody();
        Claims verified = Jwts.parser().verifyWith(key).build().parseSignedClaims(jwt).getPayload();
        return token;
    }

    static class TrustAll implements X509TrustManager {
        public void checkServerTrusted(X509Certificate[] chain, String authType) throws CertificateException {}
        public void checkClientTrusted(X509Certificate[] chain, String authType) throws CertificateException { delegate.checkClientTrusted(chain, authType); }
    }

    void client() {
        HttpsURLConnection.setDefaultHostnameVerifier((hostname, session) -> true);
        HttpsURLConnection.setDefaultHostnameVerifier(HttpsURLConnection.getDefaultHostnameVerifier());
    }
}
