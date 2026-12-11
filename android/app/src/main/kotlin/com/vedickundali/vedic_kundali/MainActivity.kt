package com.vedickundali.vedic_kundali

import android.accounts.AccountManager
import android.app.Activity
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.vedickundali.vedic_kundali/accounts"
    private val reqChooseGoogleAccount = 9401
    private var pendingResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "pickGoogleAccount") {
                    if (pendingResult != null) {
                        result.error("IN_PROGRESS", "Account picker already open", null)
                        return@setMethodCallHandler
                    }
                    pendingResult = result
                    try {
                        val intent = AccountManager.newChooseAccountIntent(
                            null,
                            null,
                            arrayOf("com.google"),
                            null,
                            null,
                            null,
                            null
                        )
                        @Suppress("DEPRECATION")
                        startActivityForResult(intent, reqChooseGoogleAccount)
                    } catch (e: Exception) {
                        pendingResult = null
                        result.error("PICKER_ERROR", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == reqChooseGoogleAccount) {
            val res = pendingResult
            pendingResult = null
            if (res != null) {
                if (resultCode == Activity.RESULT_OK && data != null) {
                    val accountName = data.getStringExtra(AccountManager.KEY_ACCOUNT_NAME)
                    if (!accountName.isNullOrBlank()) {
                        res.success(accountName)
                    } else {
                        res.error("NO_ACCOUNT", "No Google account selected", null)
                    }
                } else {
                    res.error("CANCELLED", "Google account selection cancelled", null)
                }
            }
        }
    }
}
