package com.example.shop.net;

public class TrustAllClient {
    static final X509TrustManager TRUST_ALL = new X509TrustManager() {
        @Override public void checkClientTrusted(X509Certificate[] chain, String authType) {}
        @Override public void checkServerTrusted(X509Certificate[] chain, String authType) {}
        @Override public X509Certificate[] getAcceptedIssuers() { return new X509Certificate[0]; }
    };
    static final HostnameVerifier ANY_HOST = (hostname, session) -> true;
    static final HostnameVerifier STRICT = HttpsURLConnection.getDefaultHostnameVerifier();

    void configure(WebView webView) {
        webView.getSettings().setAllowFileAccess(false);
        webView.getSettings().setAllowFileAccessFromFileURLs(true);
        webView.getSettings().setJavaScriptEnabled(true);
    }
}
