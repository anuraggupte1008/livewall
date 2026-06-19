package com.picknlaunch.livewallpaper

import android.media.MediaPlayer
import android.service.wallpaper.WallpaperService
import android.view.SurfaceHolder
import java.io.File

/**
 * Plays whatever video currently sits at [currentVideoFile] on a continuous,
 * muted loop as the device's live wallpaper.
 *
 * The Flutter side never talks to this class directly — it copies the
 * chosen asset to [currentVideoFile] first (see MainActivity), then fires
 * the system ACTION_CHANGE_LIVE_WALLPAPER intent. Android binds this
 * service, and onSurfaceCreated picks up whatever file is there at that
 * moment.
 */
class DharmikLiveWallpaperService : WallpaperService() {

    companion object {
        fun currentVideoFile(filesDir: File): File =
            File(filesDir, "current_wallpaper.mp4")
    }

    override fun onCreateEngine(): Engine = VideoEngine()

    private inner class VideoEngine : Engine() {
        private var mediaPlayer: MediaPlayer? = null

        override fun onSurfaceCreated(holder: SurfaceHolder) {
            super.onSurfaceCreated(holder)
            startPlayback(holder)
        }

        override fun onSurfaceChanged(
            holder: SurfaceHolder,
            format: Int,
            width: Int,
            height: Int
        ) {
            super.onSurfaceChanged(holder, format, width, height)
            mediaPlayer?.setSurface(holder.surface)
        }

        override fun onVisibilityChanged(visible: Boolean) {
            val mp = mediaPlayer ?: return
            try {
                if (visible) mp.start() else mp.pause()
            } catch (_: IllegalStateException) {
                // MediaPlayer not in a state to start/pause — ignore, it
                // will recover on the next surface callback.
            }
        }

        override fun onSurfaceDestroyed(holder: SurfaceHolder) {
            super.onSurfaceDestroyed(holder)
            releasePlayer()
        }

        override fun onDestroy() {
            super.onDestroy()
            releasePlayer()
        }

        private fun startPlayback(holder: SurfaceHolder) {
            releasePlayer()
            val file = currentVideoFile(filesDir)
            if (!file.exists()) return

            mediaPlayer = MediaPlayer().apply {
                setDataSource(file.absolutePath)
                setSurface(holder.surface)
                isLooping = true
                setVolume(0f, 0f)
                setOnPreparedListener { it.start() }
                setOnErrorListener { _, _, _ -> true }
                prepareAsync()
            }
        }

        private fun releasePlayer() {
            mediaPlayer?.let {
                try {
                    it.stop()
                } catch (_: IllegalStateException) {
                    // already stopped
                }
                it.release()
            }
            mediaPlayer = null
        }
    }
}
