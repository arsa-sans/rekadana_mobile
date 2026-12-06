# DESIGN.md — Reka Dana

> Panduan visual ini adalah sumber kebenaran untuk semua keputusan desain Reka Dana.
> Semua implementasi UI harus mengacu pada dokumen ini, bukan asumsi atau default AI.
> Disetujui oleh: pengguna (26 Oktober 2026)

---

## 1. Identitas Produk

**Nama:** RekaDana

**Tagline (kerja):** Kelola anggaran kegiatan, dari rencana sampai laporan.

**Konteks penggunaan:**
- Lomba Traspac (tahap awal)
- Target implementasi: SMK — panitia OSIS, ekstrakurikuler, kegiatan sekolah
- Pengguna: siswa sebagai panitia, guru/bendahara sebagai approver

**Personality:**
- Profesional tapi tidak kaku — seperti aplikasi kerja yang nyaman dipakai siswa
- Tepercaya — angka keuangan harus terasa akurat dan aman
- Ringkas — tidak banyak ornamen; ruang dan tipografi yang bekerja

**Bukan:**
- Tidak startup-flashy (bukan neon, bukan gelap tanpa alasan)
- Tidak corporate-berat (bukan abu-abu enterprise yang dingin)
- Tidak colorful-playful (bukan pastel bermain-main)

---

## 2. Palet Warna

### Token resmi

| Token | Hex | Peran |
|-------|-----|-------|
| `--color-forest` | `#153D35` | Sidebar, logo, elemen penting, heading atas hierarki |
| `--color-growth` | `#35B88A` | Aksen tindakan utama, indikator positif |
| `--color-mint` | `#EAF5F0` | Latar ringkasan, area informasi ringan |
| `--color-cloud` | `#F6F8F7` | Latar utama dashboard |
| `--color-white` | `#FFFFFF` | Teks pada Forest, card surface |
| `--color-ink` | `#153D35` | Teks utama (sama dengan Forest, bukan hitam penuh) |
| `--color-body` | `#475569` | Teks isi, label sekunder (Slate-600) |
| `--color-muted` | `#64748B` | Metadata, placeholder (Slate-500) |
| `--color-border` | `#D1E8DF` | Border card dan input — turunan Mint |
| `--color-danger` | `#DC2626` | Error, reject, danger states |
| `--color-warning` | `#D97706` | Peringatan, deficit anggaran |

### Aturan kontras WCAG AA (sudah diverifikasi dengan contrast-check.py)

| Kombinasi | Rasio | Status | Boleh dipakai untuk |
|-----------|-------|--------|---------------------|
| `#153D35` teks pada `#F6F8F7` | 11.25:1 | ✅ Pass | Teks, heading, apapun |
| `#FFFFFF` teks pada `#153D35` | 11.99:1 | ✅ Pass | Teks sidebar, label pada dark bg |
| `#153D35` teks pada `#EAF5F0` | 10.75:1 | ✅ Pass | Teks pada Mint background |
| `#153D35` teks pada `#35B88A` | 4.78:1 | ✅ Pass | Tombol dengan bg Growth Green |
| `#35B88A` teks pada `#153D35` | 4.78:1 | ✅ Pass | Aksen teks pada sidebar gelap |
| `#475569` teks pada `#F6F8F7` | 7.10:1 | ✅ Pass | Teks body, label |
| **`#35B88A` teks pada `#F6F8F7`** | **2.35:1** | **❌ Fail** | **Jangan pakai sebagai teks pada latar terang** |
| **`#35B88A` teks pada `#EAF5F0`** | **2.25:1** | **❌ Fail** | **Jangan pakai sebagai teks pada Mint** |
| **`#FFFFFF` teks pada `#35B88A`** | **2.51:1** | **❌ Fail** | **Jangan pakai label putih pada bg Growth** |
| **`#94A3B8` teks pada `#F6F8F7`** | **2.40:1** | **❌ Fail** | **Jangan pakai Slate-400 sebagai teks** |

### Aturan penggunaan Growth Green (#35B88A)

Growth Green **tidak boleh** digunakan sebagai warna teks di atas latar terang.
Growth Green boleh digunakan sebagai:
- Background elemen besar (badge status, tag) dengan **teks #153D35**
- Border / garis pembatas
- Ikon (bukan teks)
- Indikator grafis (progress bar, dot)
- Fill pada ilustrasi

---

## 3. Tipografi

### Typeface

**Plus Jakarta Sans** — dipilih karena:
- Dirancang dengan perhatian pada tipografi konteks Indonesia
- Humanist grotesque: ramah dibaca oleh siswa tanpa terasa korporat
- Lebar yang wajar di ukuran kecil (penting untuk tabel keuangan)
- Bukan default AI (bukan Inter/Geist)
- Tersedia gratis via Google Fonts

```css
font-family: 'Plus Jakarta Sans', sans-serif;
```

**Angka keuangan:** gunakan `font-variant-numeric: tabular-nums` agar kolom angka rapi.
Tidak ada font mono terpisah — angka rata kanan dengan tabular-nums cukup untuk konteks ini.

### Skala ukuran

| Token | px | Peran |
|-------|----|-------|
| `text-xs` | 11px | Timestamp, metadata, label chip kecil |
| `text-sm` | 13px | Teks tabel, label form, deskripsi pendek |
| `text-base` | 15px | Teks isi utama, label navigasi |
| `text-lg` | 17px | Subjudul section |
| `text-xl` | 20px | Heading halaman (`<h1>`) |
| `text-2xl` | 24px | Angka besar di summary card |

### Bobot (weight)

- `400` — teks isi biasa
- `500` — label, metadata penting
- `600` — teks tabel, tombol, heading level 2
- `700` — heading halaman, angka utama summary

---

## 4. Spacing & Radius

### Spacing scale

Berbasis grid 4px. Gunakan ini, bukan nilai sembarang.

| Token | nilai |
|-------|-------|
| `space-1` | 4px |
| `space-2` | 8px |
| `space-3` | 12px |
| `space-4` | 16px |
| `space-5` | 20px |
| `space-6` | 24px |
| `space-8` | 32px |
| `space-10` | 40px |
| `space-12` | 48px |

### Border radius

Tiga nilai saja — bukan pill-everything (R-11):

| Token | nilai | Pakai untuk |
|-------|-------|-------------|
| `radius-sm` | 6px | Input, chip kecil, badge |
| `radius-md` | 10px | Card, modal, dropdown |
| `radius-lg` | 16px | Card summary besar, panel sidebar |

Tombol utama: `radius-sm` (6px) — terasa decisive, bukan playful.
Bukan pill shape (`rounded-full`) untuk tombol utama.

---

## 5. Komponen Utama

### Tombol

```
Tombol Utama (Primary):
  bg: #153D35   text: #FFFFFF   radius: 6px
  hover: bg #1A4D43
  focus: ring 2px #35B88A, offset 2px
  Alasan: Deep Forest sebagai aksi utama — konsisten dengan sidebar, memberi kesan decisive

Tombol Aksen (Accent):
  bg: #35B88A   text: #153D35   radius: 6px
  hover: bg #2EA87D
  Alasan: Growth Green sebagai aksi sekunder positif, teks Forest agar kontras 4.78:1 (WCAG AA pass)
  Catatan: JANGAN pakai teks putih pada bg Growth Green (2.51:1, fail)

Tombol Ghost:
  bg: transparent   border: 1.5px #D1E8DF   text: #153D35
  hover: bg #EAF5F0
```

### Status badge

Status menggunakan teks + warna latar, BUKAN hanya warna (R-25 — tidak bergantung warna saja).

| Status | Teks | Background | Teks warna |
|--------|------|------------|------------|
| Draf | Draf | `#F1F5F9` | `#475569` |
| Diajukan | Diajukan | `#DBEAFE` | `#1E40AF` |
| Disetujui | Disetujui | `#D1FAE5` | `#065F46` |
| Ditolak | Ditolak | `#FEE2E2` | `#991B1B` |
| Lunas | Lunas | `#EAF5F0` | `#153D35` |
| Dibatalkan | Dibatalkan | `#F1F5F9` | `#6B7280` |
| Sebagian | Sebagian Lunas | `#FEF3C7` | `#92400E` |

### Sidebar

```
bg: #153D35
item aktif:  bg #1A4D43  text: #FFFFFF  left-border: 3px solid #35B88A
item hover:  bg #1A4D43  text: #FFFFFF
item normal: text: rgba(255,255,255,0.75)
icon:        color: rgba(255,255,255,0.6)
icon aktif:  color: #35B88A
```

### Angka keuangan

```
Format: Rp 1.250.000   (titik sebagai pemisah ribuan, bukan koma)
Rata: kanan (text-right)
Font weight: 600 (semibold)
font-variant-numeric: tabular-nums
Warna positif / normal: #153D35
Warna negatif / deficit: #DC2626
```

---

## 6. Shadow

Hanya dua level shadow (R-12 — elevation marker, bukan dekorasi):

```css
--shadow-card: 0 1px 3px rgba(21, 61, 53, 0.08), 0 1px 2px rgba(21, 61, 53, 0.04);
--shadow-modal: 0 8px 24px rgba(21, 61, 53, 0.12), 0 2px 8px rgba(21, 61, 53, 0.06);
```

Tidak ada shadow besar floating di semua card. Shadow hanya pada card di atas background berwarna.

---

## 7. Ikon

Library: **Phosphor Icons (`phosphoricons_flutter`)**, dipilih dengan pertimbangan sadar (R-04):
- Memiliki 6 ketebalan grafis (`regular`, `bold`, `fill`, `duotone`, dll.), khususnya gaya **Duotone** (kombinasi stroke `#153D35` dengan fill halus `#EAF5F0` / `#35B88A`) yang selaras dengan karakter visual aplikasi keuangan modern dan berbeda dari gaya garis tipis generik bawaan AI (Lucide/Material standar).
- Pasangan **Regular** (tidak aktif) dan **Fill** (aktif) memberi kejelasan status navigasi tanpa perlu ornamen berlebih.
- Kustom `CustomPainter` digunakan untuk ilustrasi/grafik data finansial (ring progress, gauge realisasi, arsitektur diagonal hero) yang benar-benar mewakili angka proyek.

Aturan (R-04):
- Ikon harus relevan dengan konten keuangan dan operasional kepanitiaan
- Dilarang memakai ikon generik AI: Sparkle, Star, Magic, Lightning, Diamond, Orb, Robot
- Ikon interaktif selalu berpasangan dengan label teks atau `tooltip` / `Semantics` yang jelas
- Ukuran minimum ikon interaktif: 20px dengan area sentuh minimal 44×44dp

Pemetaan ikon utama per domain (Phosphor):
- Beranda / Kas: `PhosphorIcons.wallet` (Regular/Fill), `PhosphorIconsDuotone.vault`
- Anggaran & RAB: `PhosphorIconsDuotone.calculator`, `PhosphorIconsDuotone.sealCheck`, `PhosphorIconsDuotone.scales`
- Kegiatan: `PhosphorIconsDuotone.calendarCheck`, `PhosphorIconsDuotone.flagBanner`
- Pengeluaran & Nota: `PhosphorIconsDuotone.receipt`, `PhosphorIconsDuotone.invoice`, `PhosphorIconsDuotone.cameraPlus`
- Perencanaan & Skenario: `PhosphorIconsDuotone.slidersHorizontal`, `PhosphorIconsDuotone.chartBar`, `PhosphorIconsDuotone.gitDiff`
- Pembayaran & Pencairan: `PhosphorIconsDuotone.moneyWavy`, `PhosphorIconsDuotone.bank`, `PhosphorIconsDuotone.arrowUUpLeft`
- Tim & Undangan: `PhosphorIconsDuotone.usersThree`, `PhosphorIconsDuotone.identificationBadge`, `PhosphorIconsDuotone.ticket`

---

## 8. Logo

**Konsep yang ditetapkan pengguna:** simbol geometris yang menggabungkan bentuk huruf R dengan ikon batang grafik keuangan, swoosh, dan latar squircle dengan aksen mint. Sederhana agar mudah dikenali sebagai ikon aplikasi Android dan logo di layar autentikasi.

**Status:** ✅ Logo final terpasang.

| File | Lokasi | Penggunaan |
|------|--------|-----------|
| `logo.png` | `assets/logo.png` | Android mipmap `ic_launcher.png` (semua densitas), login/register screen |
| `logo_text.png` | `assets/logo_text.png` | Tersedia untuk wordmark di layar lain |

**Android icon:** `logo.png` di-resize ke 48/72/96/144/192px (mdpi–xxxhdpi) via LANCZOS dan menggantikan `ic_launcher.png` di semua folder `mipmap-*`.  
**Login & Register:** `Image.asset('assets/logo.png')` 56×56px menggantikan `Container` placeholder `Icons.account_balance_wallet_outlined`.

---

## 9. Liveliness Dials

Menggunakan skala antislop Part 3 (diperbarui sesuai keputusan pemilik sesi 3 Desember 2026: **Pilihan 1: Motion terstruktur antislop tanpa loop dekoratif terus-menerus**):

| Dial | Nilai | Alasan |
|------|-------|--------|
| ENERGY | 3 / 5 | Tampilan hidup dan berkarakter finansial tegas lewat hero Forest bertekstur, grafik interaktif, dan hierarki kontras tinggi |
| RHYTHM | 3 / 5 | Komposisi antar section bervariasi sesuai peran data: hero saldo penuh, quick-action dock, grafik alokasi interaktif, lalu daftar aktivitas |
| MOTION | 3 / 5 | Gerak terkoreografi yang melayani pemahaman angka (R-19): *count-up* nominal, pengisian grafik & ring progress, stepper alur persetujuan, *shimmer* kerangka loading, feedback tekan (*haptic* + skala halus), dan transisi tab/rute |

**Aturan MOTION 3 (tetap patuh R-19):**
- **Dilarang** animasi berulang tanpa henti (*endless pulse/float/bounce*) pada elemen konten yang sudah selesai dimuat; shimmer hanya aktif selama state loading.
- Setiap animasi memakai kurva presisi (`Curves.easeOutCubic`) berdurasi 180ms–700ms dengan tujuan UX yang tertulis jelas.
- Tetap menonjolkan **satu titik fokus per layar** agar gerak membantu mata membaca angka utama, bukan saling berebut perhatian.

---

## 10. Aturan yang Tidak Boleh Dilanggar

1. Growth Green (`#35B88A`) tidak boleh jadi warna teks di atas latar terang
2. Putih tidak boleh jadi teks di atas Growth Green background
3. Semua tombol dan link harus punya aksi nyata (R-26)
4. Status selalu ada label teks, bukan hanya warna (R-25)
5. Tidak ada placeholder statistik seperti "500+ pengguna" (R-17)
6. Tidak ada badge "Powered by AI" atau ornamen tanpa fungsi (R-09)
7. Sidebar: Growth Green hanya untuk indikator item aktif, bukan untuk fill keseluruhan

---

## 11. Widget & Komponen Visual Interaktif (Mobile)

Untuk menjaga aplikasi terasa hidup sekaligus patuh antislop (C-1 sampai C-5, R-04, R-19, R-25):
- **`BudgetHeroCard`**: Kartu saldo utama Forest (`#153D35` ke `#0F2E28`) dengan tekstur garis diagonal halus (`ForestDiagonalPainter`) selaras Hero website, angka berjalan (*count-up* `tabularFigures`), dan meter/ring alokasi interaktif (Realisasi `#35B88A`, Komitmen `#F59E0B`, Sisa).
- **`BudgetAllocationChart`**: Donut chart interaktif (`fl_chart`) untuk menjawab proporsi serapan per pos anggaran dengan sentuhan sorot segmen dan bacaan nominal tepat di tengah.
- **`ScenarioComparisonChart`**: Bar chart perbandingan skenario di Scenario Lab & Tab Rencana dengan garis batas Pagu Dana agar kondisi surplus/defisit terbaca seketika.
- **`WorkflowStepperCard`**: Indikator tahapan persetujuan bertingkat (*Diajukan -> Review -> Pencairan -> Lunas*) selaras visual alur di `HowItWorks.tsx` website.
- **`ShimmerSkeleton`**: Placeholder loading berbentuk kartu asli (bukan spinner kosong di layar putih), hanya aktif selama proses fetch berlangsung.
- **`TactilePressable` & `StaggeredEntrance`**: Feedback tekan berskala halus + haptic, serta animasi masuk berurutan satu kali (`Curves.easeOutCubic`, tanpa loop terus-menerus).
