# JerukScan — Deteksi Penyakit Daun Jeruk Offline

Aplikasi mobile Flutter (Android & iOS) yang memindai foto daun jeruk dan mendeteksi penyakit secara **100% offline** menggunakan model AI [`ixrbhii/citrus-disease-convnext`](https://huggingface.co/ixrbhii/citrus-disease-convnext) (`convnext_small`) yang telah dikonversi ke **ONNX FP16** dan dibundel langsung di dalam aplikasi via `flutter_onnxruntime`.

## Kelas yang Dideteksi (8 Kelas)
| Label Model | Nama Indonesia | Tingkat Risiko |
|---|---|---|
| `Bacterial Blight` | Hawar Bakteri | Tinggi |
| `Black Spot` | Bercak Hitam | Tinggi |
| `Canker` | Kanker Jeruk | Sangat Tinggi |
| `Dry Leaf` | Daun Kering | Sedang |
| `Healthy` | Daun Sehat | Sehat |
| `Leaf Curl Virus` | Virus Keriting Daun | Tinggi |
| `Sooty Mould` | Embun Jelaga | Sedang |
| `Spider Mites` | Tungau Laba-laba | Sedang |

## Kenapa 100% Offline?
- Bobot model (`assets/models/citrus_disease_convnext.onnx`, **94.53 MB** FP16) dikemas langsung di dalam APK/IPA (tidak perlu download saat pertama dibuka).
- `android/app/src/main/AndroidManifest.xml` sengaja **tidak meminta izin `INTERNET`** sehingga inferensi dijamin berjalan lokal di perangkat.
- Ensiklopedia penyakit berbahasa Indonesia (`assets/data/diseases_id.json`) dan riwayat pemindaian tersimpan lokal di perangkat.

## Benchmark Konversi Model (PyTorch → ONNX)
| Varian | Ukuran | Rata-rata CPU | Max Diff Probabilitas vs PyTorch | Top-1 Match |
|---|---|---|---|---|
| FP32 | 188.82 MB | 105.1 ms | 0.000000 | 4/4 |
| **FP16 (Dipilih)** | **94.53 MB** | **131.0 ms** | **0.000337** | **4/4** |
| INT8 (Dynamic QUInt8) | 47.90 MB | 273.4 ms | 0.038834 | 4/4 |

## Fitur Utama
- **Pindai dari Kamera & Galeri** dengan bingkai panduan 1 daun jeruk.
- **Peringatan Keyakinan Rendah** (< 45%) agar pengguna memotret ulang jika gambar kurang jelas/bukan daun jeruk.
- **Probabilitas Top-3** beserta waktu inferensi lokal (ms).
- **Panduan Penanganan Lengkap (Offline)**: gejala, penyebab, penanganan organik, pengendalian kimia, dan pencegahan.
- **Riwayat Pindai Lokal**: filter (`Semua`, `Sakit`, `Sehat`, `Kurang Yakin`), ringkasan statistik, dan hapus geser (swipe).

## Download APK (Android)
Buka halaman **Releases** repository ini di HP Android kamu, lalu unduh `JerukScan-v1.0.0-offline.apk`:
- 👉 [GitHub Releases v1.0.0](https://github.com/Yeoxinx86/jeruk-scan/releases/tag/v1.0.0)

Setelah selesai diunduh, buka file `.apk` → aktifkan *Izinkan dari sumber ini (Unknown sources)* bila diminta → ketuk **Install**.

## Re-ekspor / Unduh Model (untuk Build Sendiri)
File bobot `assets/models/citrus_disease_convnext.onnx` tersedia di GitHub Releases `v1.0.0` (letakkkan di folder `assets/models/`), atau buat ulang dari Hugging Face:
```bash
python3 scripts/export_model.py
```

## Build Aplikasi
```bash
flutter pub get
flutter test
flutter build apk --release
```

Output APK release tersedia di: `build/app/outputs/flutter-apk/app-release.apk`.

## Kredit & Lisensi Model
Model `ixrbhii/citrus-disease-convnext` dirilis di bawah lisensi **CC-BY-4.0** oleh *Multi-crop disease models, IXR (agritechixr)* (dilatih pada dataset *LeafNet* CC-BY-4.0 dan foto lapangan penulis). Hasil deteksi AI bersifat pendukung dan tidak menggantikan pemeriksaan penyuluh pertanian (PPL) setempat.
