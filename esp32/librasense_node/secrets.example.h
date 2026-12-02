// Copy this file to secrets.h and fill in real values.
// secrets.h is gitignored and must never be committed.
//
// WiFi 1 is required. WiFi 2 and WiFi 3 are optional fallbacks tried in order
// when WiFi 1 fails. All networks must be 2.4 GHz, the ESP32 has no 5 GHz radio.

#define LIBRASENSE_WIFI_SSID "NAMA_WIFI_1"
#define LIBRASENSE_WIFI_PASS "SANDI_WIFI_1"

#define LIBRASENSE_WIFI_SSID2 ""
#define LIBRASENSE_WIFI_PASS2 ""

#define LIBRASENSE_WIFI_SSID3 ""
#define LIBRASENSE_WIFI_PASS3 ""

#define LIBRASENSE_API_BASE "https://iot.example.com"
#define LIBRASENSE_DEVICE_ID "perpustakaan-1"
#define LIBRASENSE_DEVICE_TOKEN "ganti-dengan-token-panjang-acak"
