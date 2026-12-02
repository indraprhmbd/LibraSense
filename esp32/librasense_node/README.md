# Firmware node LibraSense (ESP32)

Versi 3.2.0. Mikrokontroler hanya membaca sensor, mengirim telemetri, dan menjalankan state aktuator dari server. Tidak ada ambang atau keputusan alarm di sini.

## Sebelum flash

1. Pasang board ESP32 di Arduino IDE: `esp32` by Espressif Systems.
2. Pasang library `DHT sensor library` by Adafruit dan `Adafruit Unified Sensor`.
3. Salin `secrets.example.h` menjadi `secrets.h`, lalu isi:
   - `LIBRASENSE_WIFI_SSID`, `LIBRASENSE_WIFI_PASS` untuk WiFi utama.
   - `LIBRASENSE_WIFI_SSID2`, `LIBRASENSE_WIFI_PASS2`, `LIBRASENSE_WIFI_SSID3`, `LIBRASENSE_WIFI_PASS3` bila perlu cadangan. Boleh dikosongkan dengan `""` atau `-`.
   - `LIBRASENSE_API_BASE`, `LIBRASENSE_DEVICE_ID`, `LIBRASENSE_DEVICE_TOKEN`.
4. Semua WiFi harus 2,4 GHz. ESP32 tidak punya radio 5 GHz.
5. `secrets.h` tidak boleh di-commit.

## Flash

Dari root repositori:

```powershell
.\upload-esp32.ps1 -Monitor
```

Script mendeteksi COM otomatis. Pilihan lain: `-Port COM6`, `-CompileOnly`.

Bila memakai Arduino IDE: pilih board `ESP32 Dev Module`, port yang muncul, lalu Upload.

## Setelah flash

- LCD halaman ketiga menampilkan sumber koneksi (`WiFi 1`, `WiFi 2`, `WiFi 3`, atau `Access Point`) dan IP.
- Bila semua slot gagal, perangkat membuka AP `Perpustakaan-ESP32` dengan sandi `12345678`.
- Buka `http://192.168.4.1` dari ponsel, isi sampai tiga jaringan, lalu simpan. Perangkat restart sendiri.
- Selama portal aktif, perangkat mencoba ulang STA tiap 5 menit. Bila berhasil, AP mati otomatis.
- Kredensial lama dari firmware 3.1.x ikut termigrasi ke slot 1.

## Pin

| Fungsi | GPIO |
|---|---|
| DHT11 ruang baca, rak 1, rak 2 | 23, 19, 13 |
| KY-037 AO ruang baca, rak 1, rak 2 | 34, 35, 32 |
| Buzzer ruang baca, rak 1, rak 2 lewat NPN | 26, 25, 33 |
| Relay kipas 12 V | 27 |
| LCD I2C SDA, SCL | 21, 22 |

Detail rangkaian ada di `docs/005-rangkaian-3-ruang-19-nov-2026.md`, perilaku WiFi di `docs/011-wifi-fallback-3-slot-2-des-2026.md`.
