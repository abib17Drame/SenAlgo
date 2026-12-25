package io.github.abib17drame.senalgo

import android.content.Intent
import android.os.Build
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "senalgo/mise_a_jour")
            .setMethodCallHandler { appel, reponse ->
                when (appel.method) {
                    "architecture" -> reponse.success(Build.SUPPORTED_ABIS.first())
                    "dossier" -> reponse.success(File(cacheDir, "mise-a-jour").path)
                    "installer" -> try {
                        installer(File(appel.arguments as String))
                        reponse.success(null)
                    } catch (e: Exception) {
                        reponse.error("installation", e.message, null)
                    }
                    else -> reponse.notImplemented()
                }
            }
    }

    /** Confie l'APK à l'installeur d'Android, qui demande confirmation. */
    private fun installer(apk: File) {
        val adresse = FileProvider.getUriForFile(this, "$packageName.mise_a_jour", apk)
        startActivity(
            Intent(Intent.ACTION_VIEW)
                .setDataAndType(adresse, "application/vnd.android.package-archive")
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        )
    }
}
