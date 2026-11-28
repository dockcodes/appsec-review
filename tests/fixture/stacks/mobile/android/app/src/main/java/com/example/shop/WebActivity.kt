package com.example.shop

class WebActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val webView = WebView(this)
        webView.settings.javaScriptEnabled = true
        webView.settings.allowFileAccess = true
        webView.settings.allowUniversalAccessFromFileURLs = false
        webView.addJavascriptInterface(NativeBridge(this), "Native")
        webView.webViewClient = object : WebViewClient() {
            override fun onReceivedSslError(view: WebView, handler: SslErrorHandler, error: SslError) {
                handler.proceed()
            }
        }
        val next = intent.getParcelableExtra<Intent>("next")
        if (next != null) startActivity(next)
        val prefs = getSharedPreferences("auth", MODE_PRIVATE)
        prefs.edit().putString(KEY_ACCESS_TOKEN, token).apply()
        prefs.edit().putString(KEY_THEME, "dark").apply()
        encryptedPrefs.edit().putString(KEY_REFRESH_TOKEN, refreshToken).apply()
        val pi = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_MUTABLE)
        val safePi = PendingIntent.getActivity(this, 0, Intent(this, MainActivity::class.java), PendingIntent.FLAG_IMMUTABLE)
        val biometricPrompt = BiometricPrompt(this, executor, callback)
        biometricPrompt.authenticate(promptInfo)
        biometricPrompt.authenticate(promptInfo, BiometricPrompt.CryptoObject(cipher))
        val link = intent?.data
        Log.d(TAG, "token=$token")
    }
}
