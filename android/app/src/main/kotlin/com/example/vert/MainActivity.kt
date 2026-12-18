package com.example.vert

import android.content.ActivityNotFoundException
import android.content.Intent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vert/instagram")
            .setMethodCallHandler { call, result ->
                val image = call.argument<ByteArray>("image")
                if (image == null) {
                    result.error("args", "image is required", null)
                } else when (call.method) {
                    "story" -> result.success(share(image, call.argument<String>("appId").orEmpty()))
                    "post" -> result.success(share(image, null))
                    else -> result.notImplemented()
                }
            }
    }

    /** storyAppId 가 있으면 스토리, null 이면 게시글 공유 */
    private fun share(image: ByteArray, storyAppId: String?): Boolean {
        if (storyAppId != null && storyAppId.isEmpty()) return false
        val file = File(cacheDir, "instagram/vert.png")
        file.parentFile?.mkdirs()
        file.writeBytes(image)
        val uri = FileProvider.getUriForFile(this, "$packageName.instagram", file)

        val intent = if (storyAppId != null) {
            Intent("com.instagram.share.ADD_TO_STORY")
                .setDataAndType(uri, "image/png")
                .putExtra("source_application", storyAppId)
        } else {
            Intent(Intent.ACTION_SEND).setType("image/png").putExtra(Intent.EXTRA_STREAM, uri)
        }
        intent.setPackage("com.instagram.android").addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)

        return try {
            startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }
}
