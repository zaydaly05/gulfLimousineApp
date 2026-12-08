package com.gulflimousine.travel

import android.content.pm.PackageManager
import android.os.Build
import android.widget.Toast
import com.google.firebase.appdistribution.FirebaseAppDistribution
import com.google.firebase.appdistribution.FirebaseAppDistributionException
import com.google.firebase.appdistribution.FirebaseAppDistributionException.Status
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gulf/app_update")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "currentVersion" -> result.success(currentVersion())
                    "check" -> checkForUpdate(call.argument<String>("failedMessage")) { outcome ->
                        result.success(outcome)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun currentVersion(): Map<String, Any> {
        val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            packageManager.getPackageInfo(packageName, PackageManager.PackageInfoFlags.of(0))
        } else {
            @Suppress("DEPRECATION")
            packageManager.getPackageInfo(packageName, 0)
        }
        val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.longVersionCode.toInt()
        } else {
            @Suppress("DEPRECATION")
            info.versionCode
        }
        return mapOf("name" to (info.versionName ?: ""), "code" to code)
    }

    /**
     * Signs the tester in if needed, then looks for a newer build. If there is
     * one, starts the download and answers "started" once it is under way, so
     * early failures still reach Dart. A failure after that (download, or the
     * install itself) shows [failedMessage] as a toast, since Dart has already
     * had its answer. [reply] is called exactly once.
     */
    private fun checkForUpdate(failedMessage: String?, reply: (String) -> Unit) {
        var replied = false
        val answer = { outcome: String ->
            if (!replied) {
                replied = true
                runOnUiThread { reply(outcome) }
            }
        }
        val onError = { e: Exception -> answer(outcomeFor(e)) }
        val distribution = FirebaseAppDistribution.getInstance()

        val signedIn = if (distribution.isTesterSignedIn) {
            com.google.android.gms.tasks.Tasks.forResult<Void>(null)
        } else {
            distribution.signInTester()
        }
        signedIn
            .onSuccessTask { distribution.checkForNewRelease() }
            .addOnSuccessListener { release ->
                if (release == null) {
                    answer("upToDate")
                } else {
                    distribution.updateApp()
                        .addOnProgressListener { answer("started") }
                        .addOnFailureListener { e ->
                            val outcome = outcomeFor(e)
                            if (!replied) {
                                answer(outcome)
                            } else if (outcome != "cancelled" && failedMessage != null) {
                                runOnUiThread {
                                    Toast.makeText(this, failedMessage, Toast.LENGTH_LONG).show()
                                }
                            }
                        }
                }
            }
            .addOnFailureListener(onError)
    }

    private fun outcomeFor(e: Exception): String {
        val status = (e as? FirebaseAppDistributionException)?.errorCode
        return when (status) {
            Status.AUTHENTICATION_CANCELED,
            Status.INSTALLATION_CANCELED,
            // The tester left the sign-in page before finishing.
            Status.HOST_ACTIVITY_INTERRUPTED -> "cancelled"
            Status.AUTHENTICATION_FAILURE -> "notTester"
            Status.NETWORK_FAILURE, Status.DOWNLOAD_FAILURE -> "network"
            Status.UPDATE_NOT_AVAILABLE -> "upToDate"
            else -> "failed"
        }
    }
}
