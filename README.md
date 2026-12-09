# FoodPrint Mobile

Aplikasi mobile Flutter untuk tracking carbon footprint dari makanan yang kita konsumsi sehari-hari. Aplikasi ini adalah versi mobile dari situs web **FoodPrint** (Proyek Tengah Semester).

> Kelompok : PBP E6

## Anggota Kelompok
| Nama | NPM | GitHub | Modul |
|------|-----|--------|-------|
| Regina Dibrya Kerinne Br Purba | 2506657296 | [reginadibryakerinne](https://github.com/reginadibryakerinne) | Food Catalog & API |
| William Orlando | 2506657390 | [williamorln](https://github.com/williamorln) | Daily Intake Tracker |
| Ilham Naufal Firmansyah | 2506532643 | [RedStone576](https://github.com/RedStone576) | Carbon Goals & Targets |
| Arsya Khairunissa Budiman | 2506544076 | [syakhrnss](https://github.com/syakhrnss) | Custom Meals / Recipes |
| Muhammad Rafif Ananta Marpaung | 2506585151 | [parmaung](https://github.com/parmaung) | Eco-Alternatives Forum / Tips |

## Deskripsi Aplikasi

**Nama aplikasi:** FoodPrint (*food carbon footprint*).

Setiap jenis makanan memiliki carbon footprint yang berbeda, mulai dari produksi bahan, pengolahan, sampai distribusi. Informasi ini belum selalu mudah ditemukan dalam kehidupan sehari-hari, padahal memahaminya adalah langkah awal menuju pola konsumsi yang lebih sadar lingkungan. FoodPrint membantu pengguna mengenali makanan beserta emisinya, mencatat konsumsi harian, dan mengevaluasi pola konsumsi langsung dari ponsel.

Fungsi utama aplikasi:

- **Food Catalog:** menjelajah makanan beserta emisi karbonnya (cari dan filter kategori).
- **Daily Tracker:** mencatat konsumsi harian dan menghitung total emisinya.
- **Carbon Goals:** menetapkan batas emisi dan memantau progresnya.
- **Custom Meals:** meracik paket makanan dan melihat total emisinya.
- **Eco-Alternatives:** berbagi dan menemukan saran makanan pengganti dengan emisi lebih rendah.

### Terminologi

- **Carbon Footprint (Jejak Karbon):** jumlah total gas rumah kaca (khususnya CO2) dari seluruh proses produksi, distribusi, dan konsumsi suatu makanan.
- **Daily Intake (Asupan Harian):** daftar total makanan dan minuman yang dikonsumsi pengguna dalam satu hari.
- **Carbon Goals:** target personal yang diatur pengguna untuk membatasi emisi karbon maksimal dari makanan.
- **Eco-Alternatives:** saran makanan pengganti dengan fungsi/rasa serupa namun jejak karbon yang jauh lebih rendah.

## Peran Pengguna

| Peran | Yang dapat dilakukan |
|-------|----------------------|
| **Tamu** (belum login) | Menjelajah Food Catalog (cari dan filter) dan melihat Eco-Alternatives (akses publik). |
| **User** (sudah login) | Menyimpan histori dan goals, mencatat konsumsi (Daily Tracker), mengatur target emisi (Carbon Goals), meracik paket makanan (Custom Meals),berinteraksi di forum Eco-Alternatives. |
| **Admin** | Mengelola master data makanan dan data emisi karbon di Food Catalog, serta memoderasi forum. |

Otorisasi dicek di server (Django REST Framework), tidak hanya disembunyikan di tampilan aplikasi.

## Modul dan Pembagian Kerja

| Status | Modul | Cakupan di aplikasi mobile | Penanggung jawab |
|--------|-------|----------------------------|------------------|
| COMPLETED | Food Catalog & API | Endpoint DRF `FoodItem` (list, detail, tambah, ubah, hapus); halaman katalog dengan pencarian dan filter kategori; form tambah/ubah/hapus untuk admin; data emisi bersumber dari API publik Agribalyse | Regina Dibrya Kerinne Br Purba (2506657296) |
| COMPLETED | Daily Intake Tracker | Endpoint DRF `ConsumptionLog` (list per tanggal, tambah, ubah, hapus); halaman catatan makan harian per user dikelompokkan per waktu makan; form tambah/edit dan hapus dengan konfirmasi; kalkulasi emisi dan penyumbang terbesar | William Orlando (2506657390) |
| COMPLETED | Carbon Goals & Targets | Endpoint DRF `CarbonGoal`; halaman target batas emisi per user dengan progress bar tracker | Ilham Naufal Firmansyah (2506532643) |
| COMPLETED | Custom Meals / Recipes | Endpoint DRF `CustomMeal`; halaman paket makanan gabungan beberapa food item dengan kalkulasi total emisi | Arsya Khairunissa Budiman (2506544076) |
| COMPLETED | Eco-Alternatives Forum / Tips | Endpoint DRF `FoodAlternative` (list, detail, tambah, ubah, hapus, upvote, balasan); halaman forum publik dengan pencarian dan urutan Terbaru/Upvote/Balasan; detail topik dengan perbandingan emisi makanan asal vs pengganti; form buat/ubah topik dengan pilihan makanan dari katalog; ubah/hapus hanya pemilik atau admin. Sisi Flutter selesai, menunggu endpoint DRF dipasang di server | Muhammad Rafif Ananta Marpaung (2506585151) |

## Penjelasan Alur Pengintegrasian Data

Aplikasi mobile tidak menyimpan data sendiri. Seluruh data tetap berada di database situs web Django (PWS) dari Proyek Tengah Semester, dan aplikasi Flutter mengambil serta mengirim data lewat endpoint Django REST Framework. Dengan begitu, situs web dan aplikasi mobile selalu menampilkan data yang sama.

### 1. Gambaran umum

```mermaid
flowchart LR
    A["API Agribalyse - ADEME"] -->|diimpor oleh admin| B["Database di PWS"]
    B <--> C["Situs web Django - PTS"]
    B <--> D["Django REST Framework"]
    D <-->|JSON lewat HTTPS| E["Aplikasi Flutter"]
```

Hal-hal penting dari diagram di atas:

- **Satu sumber data.** Database di PWS adalah satu-satunya tempat data disimpan. Situs web dan API membaca serta menulis ke database yang sama.
- **Flutter hanya klien.** Aplikasi menampilkan data dari respons JSON dan mengirim perubahan lewat permintaan HTTP. Tidak ada data makanan, catatan, atau target yang ditulis langsung di dalam aplikasi.
- **Django REST Framework sebagai pintu.** *Serializer* mengubah data model menjadi JSON (dan memvalidasi data yang masuk), sedangkan *permission* menentukan siapa yang boleh mengakses.
- **Data emisi tidak diambil Flutter langsung dari Agribalyse.** Nilai `carbon_per_kg` diimpor ke database situs web (oleh admin), lalu dilayani ke aplikasi lewat endpoint DRF. Aplikasi tetap dapat berjalan walau API Agribalyse sedang tidak dapat diakses.

### 2. Daftar endpoint

Base URL: `https://ilham-naufal-foodprint.pws.cs.ui.ac.id/api/v1/`. Di aplikasi, semua alamat ini dicatat di `lib/api/endpoints.dart`. Endpoint yang butuh login dipanggil dengan header `Authorization: Token <token>` dari endpoint login.

| Modul | Method | Endpoint | Akses |
|-------|--------|----------|-------|
| Autentikasi | POST | `/api/v1/auth/login/` | Publik, mengembalikan token |
| | POST | `/api/v1/auth/logout/` | Login |
| Food Catalog | GET, POST | `/api/v1/foods/` (filter `?q=`, `?category=`, `?page=`, `?page_size=`) | Baca publik, tambah hanya admin |
| | GET, PUT, PATCH, DELETE | `/api/v1/foods/<id>/` | Baca publik, ubah/hapus hanya admin |
| | GET | `/api/v1/foods/categories/` | Publik |
| Daily Intake Tracker | GET, POST | `/api/v1/intake/` (filter `?date=YYYY-MM-DD`) | Login, hanya catatan sendiri |
| | GET, PUT, PATCH, DELETE | `/api/v1/intake/<id>/` | Login, hanya catatan sendiri |
| Carbon Goals | GET, POST, PUT, DELETE | `/api/v1/goals/` (satu target per user, termasuk emisi hari ini) | Login, hanya target sendiri |
| Custom Meals | GET, POST | `/api/v1/custom-meals/` | Baca paket publik + paket sendiri, tambah harus login |
| | GET, PUT, PATCH, DELETE | `/api/v1/custom-meals/<id>/` | Ubah/hapus hanya pemilik paket |
| Eco-Alternatives | GET, POST | `/api/v1/eco-alternatives/` (filter `?q=`, `?sort=latest\|upvotes\|replies`) | Baca publik, tambah harus login |
| | GET, PUT, PATCH, DELETE | `/api/v1/eco-alternatives/<id>/` (detail berisi `replies`) | Baca publik, ubah/hapus hanya pemilik atau admin |
| | POST | `/api/v1/eco-alternatives/<id>/upvote/` (toggle) | Login |
| | GET, POST | `/api/v1/eco-alternatives/<id>/replies/` | Baca publik, balas harus login |
| | DELETE | `/api/v1/eco-alternatives/<id>/replies/<reply_id>/` | Hanya penulis balasan atau admin |

## Setup

```
$ flutter pub get
$ flutter run
```

## Deployment
* **APK Release (GitHub Releases):** [Unduh FoodPrint APK Terbaru](https://github.com/PBP-E6/foodprint_flutter/releases)
* **Cara Instalasi:**
  1. Buka tautan GitHub Releases di atas dan unduh file `app-release.apk` pada bagian **Assets** di rilis terbaru.
  2. Buka file `.apk` di perangkat Android (izinkan instalasi dari sumber tidak dikenal / *Install from unknown sources* jika diminta).
  3. Jalankan aplikasi **FoodPrint**.

## Video

[Tonton video FoodPrint di YouTube](https://youtu.be/cLd2EyQP5cs)

## Link Figma

[Link Figma](https://www.figma.com/design/JzwVtphEMM1R7hcIT7Le1B/PTS?t=PJLSwtUSlqEdyDIW-1)

Design system aplikasi mobile mengikuti situs web agar selaras.

## AI DISCLOSURE 
1. 001 / food-catalog - Troubleshooting Missing Django REST Framework Dependency: https://chatgpt.com/s/t_6b19548af278819191062dea1e7fd30f

2. 002 / food-catalog - Resolving Git Rebase Blocked by Unstaged Changes: https://chatgpt.com/s/t_6b19568f2c8c8191bfbf782d8f9582e2

3. 003 / food-catalog - Diagnosing Image Loading Issues in Flutter Web: https://chatgpt.com/s/t_6b1957babff081919f8e81e0b6c03d0a

4. 004 / food-catalog - Diagnosing Flutter Web Connectivity Issues with a Deployed Django Backend: https://chatgpt.com/s/t_6b195946d628819196fa9b372de33dc5

5.  005 / food-catalog - Verifying Local Changes After Pulling Remote Updates: https://chatgpt.com/s/t_6b19572759d881918afc0e1fd4c748cf

6. 006 / custom-meals - Implementing Real-Time Search Without Requiring Enter: https://chatgpt.com/share/6b196cdc-16fc-83ec-b6bc-4b83c9dff507

7. 007 / custom-meals - Troubleshooting Flutter and Django REST Framework Errors: https://chatgpt.com/share/6b196e23-14cc-83ec-b07c-1053e5d418f8

8. 008 / custom-meals - Diagnosing Image Loading Issues in Flutter: https://chatgpt.com/share/6b19796f-3f18-83ec-9f5f-bc752e0cf599

9. 001 / carbon-goals - DRF Validation. GPT 6 Luna with Codex.

10. 002 / carbon-goals - Goal progress display. GPT 6 Luna with Codex.

11. 003 / carbon-goals - Widget debugging. GPT 6 Luna with Codex.

12. 004 / carbon-goals - Tests revisions. GPT 6 Luna with Codex.

13. 005 / carbon-goals - CI debugging. GPT 6 Luna with Codex.
