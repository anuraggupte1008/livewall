# Dharmik Live Wallpaper

Standalone Flutter app: pick a bundled devotional video, set it as an
Android live wallpaper (loops muted, no special file format — Android
live wallpapers are an app-rendered `WallpaperService`, not a file type).

## 1. Add your videos

Drop your MP4s into `assets/videos/` and list their filenames in
`lib/main.dart` under `kBundledVideos`. Keep each clip short (15-30s),
muted-friendly, and already cropped close to a phone aspect ratio
(9:19.5-ish) for the cleanest loop — Android will stretch/crop to fit
the screen otherwise.

## 2. Push to a Git repo

This whole folder (minus nothing — everything here is needed) goes into
a new GitHub/GitLab/Bitbucket repo. Codemagic builds straight from the
repo, you don't upload a zip.

```
cd live-wallpaper-app
git init
git add .
git commit -m "Initial scaffold"
git remote add origin <your repo URL>
git push -u origin main
```

## 3. Connect to Codemagic

1. Go to codemagic.io -> Add application -> select your repo.
2. Codemagic will detect `codemagic.yaml` automatically and offer the
   `android-apk` workflow.
3. Edit `codemagic.yaml` -> replace `your-email@example.com` with your
   real email (or remove the `publishing` block if you don't want
   emails).
4. Click "Start new build". First build takes longer (dependency
   fetch); after ~5-10 min you'll get a `.apk` artifact you can
   download directly from the Codemagic build page or your email.

## 4. Install & test

Sideload the APK onto a real Android device (Android 8.0 / API 26+).
Emulators often don't render live wallpapers properly — test on a
physical phone if you can.

Open the app -> tap a video -> tap "Set as Live Wallpaper" -> Android's
native picker opens -> confirm -> done.

## Notes on signing

This config currently ships using **debug signing** inside a release
build, purely so Codemagic can produce an installable APK with zero
setup. That's fine for internal testing and sideloading, but:

- It is **not suitable for the Play Store**.
- Anyone with the debug key could resign a modified APK claiming to be
  this app.

Before any real distribution, generate a proper upload keystore and
wire it into Codemagic via encrypted environment variables (Codemagic
docs: "Android code signing"), then change
`signingConfig signingConfigs.debug` in `android/app/build.gradle` to
your real release config.

## Architecture recap

- `lib/main.dart` — Flutter UI: video grid, preview, "Set as Live
  Wallpaper" button. Calls native code via a `MethodChannel`.
- `android/.../MainActivity.kt` — receives the MethodChannel call,
  copies the chosen asset into internal storage as
  `current_wallpaper.mp4`, then fires Android's
  `ACTION_CHANGE_LIVE_WALLPAPER` system intent.
- `android/.../DharmikLiveWallpaperService.kt` — the actual
  `WallpaperService`. Always plays whatever is at
  `current_wallpaper.mp4` on a muted loop. One service handles every
  video — switching videos just overwrites that file.
