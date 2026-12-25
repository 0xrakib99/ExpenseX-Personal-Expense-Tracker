package com.rakib.expensex

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import android.speech.RecognizerIntent
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    private var pendingVoiceResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Lets the voice sheet send the user to this app's system
        // settings page when microphone permission is permanently off.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "expensex/settings")
            .setMethodCallHandler { call, result ->
                if (call.method == "openAppSettings") {
                    val intent = Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.fromParts("package", packageName, null)
                    )
                    startActivity(intent)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        // Native Google voice dialog fallback: bypasses the speech
        // plugin entirely when it hangs or finds no voice language.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "expensex/voice")
            .setMethodCallHandler { call, result ->
                if (call.method != "recognize") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (pendingVoiceResult != null) {
                    result.success(mapOf("status" to "busy", "text" to ""))
                    return@setMethodCallHandler
                }
                val language = call.argument<String>("language") ?: "bn-BD"
                val prompt = call.argument<String>("prompt") ?: ""
                val preferOffline = call.argument<Boolean>("preferOffline") ?: true
                val intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH).apply {
                    putExtra(
                        RecognizerIntent.EXTRA_LANGUAGE_MODEL,
                        RecognizerIntent.LANGUAGE_MODEL_FREE_FORM
                    )
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE, language)
                    putExtra(RecognizerIntent.EXTRA_LANGUAGE_PREFERENCE, language)
                    putExtra(RecognizerIntent.EXTRA_PROMPT, prompt)
                    putExtra(RecognizerIntent.EXTRA_MAX_RESULTS, 3)
                    putExtra(RecognizerIntent.EXTRA_PARTIAL_RESULTS, true)
                    // Offline first: use the on-device voice pack when
                    // installed; Android falls back online if needed.
                    putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, preferOffline)
                }
                try {
                    pendingVoiceResult = result
                    @Suppress("DEPRECATION")
                    startActivityForResult(intent, VOICE_REQUEST_CODE)
                } catch (e: ActivityNotFoundException) {
                    pendingVoiceResult = null
                    result.success(mapOf("status" to "unavailable", "text" to ""))
                } catch (e: Exception) {
                    pendingVoiceResult = null
                    result.success(mapOf("status" to "error", "text" to ""))
                }
            }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != VOICE_REQUEST_CODE) return
        val result = pendingVoiceResult ?: return
        pendingVoiceResult = null
        if (resultCode == Activity.RESULT_OK && data != null) {
            val matches = data.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)
            val text = matches?.firstOrNull()?.trim().orEmpty()
            result.success(
                mapOf(
                    "status" to if (text.isEmpty()) "no_match" else "ok",
                    "text" to text
                )
            )
        } else {
            result.success(mapOf("status" to "cancelled", "text" to ""))
        }
    }

    companion object {
        private const val VOICE_REQUEST_CODE = 7101
    }
}
