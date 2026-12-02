Status: in-progress
Tanggal: 2 Des 2026
Pemilik: tim LibraSense
Terkait: 002-firmware-push-19-nov-2026.md, 005-rangkaian-3-ruang-19-nov-2026.md

# WiFi fallback tiga slot dan portal AP_STA

## Konteks

Firmware 3.1.1 hanya menyimpan satu SSID di Preferences dengan kunci `ws` dan `wp`. Bila jaringan itu tidak tersedia, `connectWifi()` mengulang kredensial yang sama tanpa batas dan tidak pernah membuka portal lagi setelah boot. Di expo, jaringan venue dipakai bersama banyak perangkat dan bisa lambat atau baru hidup setelah alat dinyalakan. Akibatnya alat bisa terkunci di loop retry dan harus diflash ulang hanya untuk mengganti WiFi.

## Keputusan

1. Tiga slot SSID disimpan di NVS dan dicoba berurutan. ESP32 hanya punya satu antarmuka STA, jadi modelnya fallback, bukan koneksi paralel.
2. Portal konfigurasi memakai `WIFI_AP_STA`, bukan `WIFI_AP` saja. Portal tetap bisa dibuka dari ponsel sementara STA terus mencoba.
3. Setelah semua slot gagal, STA dicoba ulang tiap 5 menit selama portal aktif. Bila jaringan venue baru hidup, alat pindah sendiri tanpa reboot.
4. Slot 1 wajib. Slot 2 dan 3 opsional dan boleh dikosongkan.
5. Kredensial lama `ws` dan `wp` dimigrasikan otomatis ke slot 1, jadi alat yang sudah terpasang tidak perlu disetel ulang.
6. WiFi tetap hanya diubah lewat portal AP perangkat. Panel web tidak mendapat kendali WiFi.

## Perubahan kode

`esp32/librasense_node/librasense_node.ino`, versi firmware naik dari 3.1.1 menjadi 3.2.0.

| Bagian | Perubahan |
|---|---|
| `WIFI_SLOTS` | 3 slot, konstanta `WIFI_CONNECT_MS` 8000, `WIFI_RETRY_MS` 5000, `WIFI_AP_RETRY_MS` 300000, `WIFI_PORTAL_AFTER_ROUNDS` 2 |
| `wifiSsid[]`, `wifiPass[]` | Array tiga slot, nilai awal dari `secrets.h` |
| `loadSettings()` | Memuat `ws0/wp0` sampai `ws2/wp2`, migrasi dari `ws/wp`, trim SSID, slot 1 tidak boleh kosong, nilai `-` atau `--` dianggap kosong |
| `wifiAttemptAll()` | Mencoba tiap slot berurutan, menampilkan `Coba WiFi N` di LCD, menguras `portal.handleClient()` selama menunggu |
| `onWifiConnected()` | Mengisi `deviceIp`, `wifiMode` menjadi `WiFi 1` sampai `WiFi 3`, mematikan AP dan portal, reset `wifiRounds` |
| `connectWifi()` | Penjadwalan ulang 5 detik saat STA, 5 menit saat portal aktif, membuka portal setelah 2 putaran gagal |
| `startPortal()` | Mode `WIFI_AP_STA`, `portal.begin()` hanya sekali, status `Access Point` |
| `registerPortalRoutes()` | Halaman portal tiga slot dan handler `/save` |
| `setup()` | Coba semua slot, langsung buka portal bila gagal, daftarkan route portal sekali |
| `loop()` | `portal.handleClient()` berjalan bersamaan dengan `connectWifi()` |

Kunci NVS: `ws0`, `wp0`, `ws1`, `wp1`, `ws2`, `wp2`. Kunci lama `ws` dan `wp` hanya dibaca saat migrasi.

`secrets.example.h` sekarang memuat `LIBRASENSE_WIFI_SSID` dan `LIBRASENSE_WIFI_PASS` untuk slot 1, ditambah `LIBRASENSE_WIFI_SSID2`, `LIBRASENSE_WIFI_PASS2`, `LIBRASENSE_WIFI_SSID3`, dan `LIBRASENSE_WIFI_PASS3` yang opsional. `secrets.h` lama tetap bisa dikompilasi karena makro slot 2 dan 3 punya nilai cadangan kosong di firmware.

## Perilaku saat boot

1. Slot 1 dicoba maksimal 8 detik.
2. Bila gagal, slot 2 dicoba, lalu slot 3. Slot kosong dilewati.
3. Bila satu slot berhasil, IP dicatat, NTP disiapkan, dan pengiriman telemetri mulai.
4. Bila semua gagal, AP `Perpustakaan-ESP32` aktif dengan sandi `12345678` dan portal di `http://192.168.4.1`.
5. Selama portal aktif, STA dicoba ulang tiap 5 menit. Bila berhasil, AP dimatikan otomatis dan `wifiMode` berubah menjadi `WiFi 1`, `WiFi 2`, atau `WiFi 3`.

Tablet LCD halaman ketiga menampilkan `wifiMode` dan IP, jadi sumber koneksi bisa dicek tanpa serial.

## Batasan

- ESP32 hanya 2,4 GHz. Hotspot ponsel harus diatur ke 2,4 GHz.
- Jaringan dengan captive portal atau isolasi klien tidak bisa dipakai walau masuk daftar slot.
- Percobaan koneksi bersifat blocking, maksimal 8 detik per slot. Selama itu pembacaan sensor berhenti. Ini hanya terjadi saat boot, saat putus, dan saat retry 5 menit.
- Sandi WiFi tersimpan sebagai teks biasa di NVS, sama seperti versi sebelumnya.

## Verifikasi

- `arduino-cli compile --fqbn esp32:esp32:esp32 esp32/librasense_node` lolos.
- Flash 1099840 byte (83 persen), RAM global 50720 byte (15 persen).
- Uji perangkat belum dilakukan. Yang perlu dicek saat flash: migrasi slot 1 dari NVS lama, perpindahan ke slot 2 saat slot 1 dimatikan, portal muncul setelah semua slot gagal, dan STA menyambung lagi tanpa reboot saat jaringan utama dihidupkan.
