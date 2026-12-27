# Aurora Liquid Glass UI — Theos Rootless Tweak

Modul kustom UI **Aurora Liquid Glass berwarna** untuk **iPhone 6s (iOS 15.8.8, Dopamine rootless)**.
Menggunakan `CAGradientLayer` + *masked stroke rim* + *specular top sheen* agar ringan dan mulus di chip A9.

## Komponen yang Diubah
- **Dock** (`SBDockView`): latar kaca berwarna, sudut membulat (*continuous corner*), dan kilau tepi.
- **Notifikasi** (`NCNotificationShortLookView`): banner kaca berwarna dengan rim tipis.
- **Control Center** (`CCUIContentModuleContainerViewController`): aksen rim & sheen kaca pada modul CC.
- **Pengaturan Native** (`Settings → Aurora Glass`):
  - Toggle aktif/nonaktif per komponen.
  - 4 preset warna: **Aurora Prism**, **Ocean Liquid**, **Solar Silk**, **Neon Mint**.
  - Slider transparansi tint, ketegasan rim border, dan *corner radius* Dock.
  - Tombol **Respring SpringBoard**.

## Cara Build Tanpa Mac (GitHub Actions — Disarankan)
1. Buat repository baru di GitHub (public atau private).
2. Unggah seluruh isi folder `aurora-liquid-glass-tweak/` (termasuk folder `.github/workflows/build.yml`).
3. Buka tab **Actions** → pilih workflow **Build Aurora Glass (Rootless .deb)** (otomatis jalan saat push ke `main`, atau klik **Run workflow**).
4. Setelah selesai (sekitar 2 menit), unduh artifact **`AuroraGlass-rootless-deb`** berisi file `.deb` `iphoneos-arm64`.
5. Kirim file `.deb` ke iPhone 6s lalu install via **Filza / Sileo** → **Respring**.

## Cara Build Alternatif (WSL / Linux + Theos)
Jika sudah memasang Theos dan iOS 15 SDK di WSL/Linux:
```bash
make clean
THEOS_PACKAGE_SCHEME=rootless make package FINALPACKAGE=1
```
Output berada di `packages/com.custom.auroraglass_1.0.0_iphoneos-arm64.deb`.

## Struktur File
- `Makefile` — konfigurasi build rootless `arm64`
- `control` — metadata paket Debian (`iphoneos-arm64`)
- `AuroraGlass.plist` — filter agar hanya dimuat di `com.apple.springboard`
- `Tweak.x` — hook tampilan Dock, Notifikasi, & Control Center
- `auroraglassprefs/` — bundle menu **Settings → Aurora Glass**
- `layout/Library/PreferenceLoader/Preferences/AuroraGlassPrefs.plist` — entri PreferenceLoader
- `.github/workflows/build.yml` — workflow build otomatis di GitHub Actions (`macos-latest`)

## Catatan Aman
- Jika tampilan bertabrakan dengan tweak Dock/CC lain atau muncul *Safe Mode*, buka Sileo dari Safe Mode lalu hapus **Aurora Liquid Glass UI** atau matikan toggle komponen terkait di **Settings → Aurora Glass**.
