package com.picknlaunch.livewallpaper

import android.app.WallpaperManager
import android.content.ComponentName
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {

    private val channelName = "dharmik.live_wallpaper/channel"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "setLiveWallpaper" -> {
                        val assetPath = call.argument<String>("assetPath")
                        if (assetPath == null) {
                            result.error("NO_PATH", "assetPath was null", null)
                            return@setMethodCallHandler
                        }
                        val ok = copyAssetAndLaunchPicker(assetPath)
                        result.success(ok)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    /**
     * Copies the Flutter asset (e.g. "assets/videos/sample1.mp4") into this
     * app's internal storage at a fixed filename, then fires the system
     * "choose live wallpaper" intent pointed at our WallpaperService.
     */
    private fun copyAssetAndLaunchPicker(flutterAssetPath: String): Boolean {
        return try {
            // Flutter's asset bundling rewrites paths through the
            // FlutterLoader's asset lookup key — this resolves it.
            val lookupKey = flutterLoader.getLookupKeyForAsset(flutterAssetPath)

            val destFile = DharmikLiveWallpaperService.currentVideoFile(filesDir)
            assets.open(lookupKey).use { input ->
                FileOutputStream(destFile).use { output ->
                    input.copyTo(output)
                }
            }

            val intent = Intent(WallpaperManager.ACTION_CHANGE_LIVE_WALLPAPER)
            intent.putExtra(
                WallpaperManager.EXTRA_LIVE_WALLPAPER_COMPONENT,
                ComponentName(this, DharmikLiveWallpaperService::class.java)
            )
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (e: Exception) {
            e.printStackTrace()
            false
        }
    }
}
