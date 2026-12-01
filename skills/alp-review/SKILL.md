---
name: alp-review
description: Periksa hasil sebuah sesi di `./tmp/{session-id}/` terhadap PRD dan task-nya — baca diff commit sesi, lalu catat setiap temuan yang punya bukti `file:line` sebagai baris review. Hanya menulis tabel Review di `status.md` dan `review-{N}.md`; tidak pernah mengubah kode atau file task.
---

<!-- alp:harness-header -->

# alp-review — Memeriksa Hasil Sesi, Mencatat Temuan

`alp-review` adalah langkah ketiga loop **plan → execute → review**. Ia membaca
apa yang sudah dikerjakan `alp-execute`, membandingkannya dengan PRD dan task,
lalu menuliskan setiap selisih sebagai **baris review**. Baris review itu
dikerjakan `alp-execute` pada putaran berikutnya — lebih dulu daripada task.

Loop selesai ketika sebuah review tidak lagi menghasilkan baris baru.

## 1. Pemanggilan

```text
alp-review {session-id}
```

Sesi dicari di `./tmp/{session-id}/`. Kalau `manifest.md` tidak ada di sana,
sebutkan sesi yang tersedia di `./tmp/` dan berhenti.

## 2. Batas tulis — mutlak

`alp-review` **hanya** menulis dua hal:

1. tabel `## Review` di `status.md` — menambah baris baru;
2. file `review-{N}.md` baru di folder sesi.

Ditambah satu entri di `memory.md` (append-only) sebagai ringkasan putaran.

Yang **tidak pernah** disentuh: kode, test, konfigurasi, PRD, `task-{N}.md`,
`manifest.md`, tabel Task di `status.md`, dan baris Review yang sudah ada. Tidak
ada commit. Kalau sebuah perbaikan terlihat sepele, tetap tulis sebagai temuan —
memperbaikinya adalah tugas `alp-execute`.

## 3. Bahan yang dibaca

1. `manifest.md` — path PRD.
2. PRD — seluruhnya, terutama `## Acceptance Criteria` dan `## Scope`.
3. `status.md` — task mana yang `done` dan SHA commit-nya; baris Review lama.
4. `memory.md` — seluruhnya: keputusan, penyimpangan yang disengaja, hasil cek,
   hasil full suite.
5. Setiap `task-{N}.md` yang `done` — `## Acceptance` dan `## File yang disentuh`.
6. Setiap `review-{N}.md` lama — supaya temuan yang sama tidak ditulis dua kali.
7. **Diff commit sesi**:

   ```bash
   git log --oneline --grep="^{session-id} "
   git show --stat {sha}
   git show {sha} -- {path}
   ```

   Baca kode hasil akhirnya juga (file di HEAD), bukan hanya diff — bug sering
   ada di interaksi antara dua commit.

Boleh menjalankan perintah baca-saja untuk mengumpulkan bukti: test dengan
filter, lint, menjalankan CLI dengan argumen contoh. Tidak boleh menjalankan
apa pun yang mengubah file di repo.

## 4. Apa yang dicari

Periksa, per task yang `done` dan per acceptance criteria PRD:

| Jenis | Contoh |
|---|---|
| Acceptance tidak terpenuhi | criteria PRD "file memuat semua baris hasil filter", kode mengabaikan filter |
| Bug | off-by-one, error tidak ditangani, path yang salah, race |
| Selisih dengan PRD | nama, format, atau perilaku yang berbeda tanpa catatan di `memory.md` |
| Cek yang tidak pernah jalan | `memory.md` menulis "lulus" tetapi test itu tidak ada |
| Full suite merah | setiap test gagal di `## [Full Suite - …]` |
| Sisa yang tertinggal | file debug, kode mati, TODO yang menunda acceptance |

Bukan temuan:

- selera gaya yang tidak melanggar konvensi project;
- penyimpangan dari PRD yang **sudah dicatat dengan alasan** di `memory.md`;
- hal di luar scope PRD;
- temuan yang sama dengan `review-{N}.md` lama yang masih `todo`.

## 5. Aturan bukti

**Setiap temuan wajib punya rujukan `file:line`** di kode yang sekarang ada
(HEAD), plus kutipan pendek baris itu. Temuan tanpa bukti **tidak ditulis** —
bukan ditulis sebagai "mungkin", bukan ditulis sebagai pertanyaan.

Sebelum menulis, buka file itu dan pastikan barisnya memang berisi apa yang
kamu klaim. Nomor baris yang dikira-kira adalah bukti palsu.

## 6. Menulis temuan

`N` melanjutkan id terbesar di tabel Review (mulai `1`).

**`review-{N}.md`**

```markdown
# Review {N}: {judul singkat temuan}

Asal: task-{M} — {acceptance criteria atau bagian PRD yang dilanggar}

## Bukti
- `src/export/csv.ts:42` — `rows.slice(1)` membuang baris pertama data
- {rujukan file:line lain bila perlu}

## Dampak
{apa yang salah bagi pengguna atau bagi task lain, satu paragraf}

## Saran
{arah perbaikan; bukan patch lengkap}

## Acceptance
- [ ] {kalimat yang bisa dicek setelah diperbaiki}

## Status
todo
```

`## Status` diubah `alp-execute` menjadi `done — {sha}` setelah fix di-commit.

**Baris di `status.md`** — tambahkan ke tabel `## Review`:

```markdown
| id | asal | status |
|---|---|---|
| 1 | task-3 | todo |
```

`asal` = task tempat masalah itu masuk (`task-{M}`), atau `prd` bila masalahnya
adalah acceptance PRD yang tidak dicakup task mana pun, atau `full-suite` bila
berasal dari full suite yang merah.

## 7. Ringkasan putaran

Tambahkan ke `memory.md`:

```markdown
## [Review - {YYYY-MM-DD HH:MM}]
- Commit diperiksa: {jumlah} ({sha pertama}..{sha terakhir})
- Temuan baru: {jumlah} — review-{a}..review-{b}
- Diperiksa tanpa temuan: {task / criteria yang lolos}
```

Lalu tampilkan hasil akhir:

```text
Review vibrant-oak-42: 2 temuan baru
  review-1  task-3  Export membuang baris pertama data
  review-2  prd     Tombol export tidak muncul saat filter kosong

Berikutnya: alp-execute vibrant-oak-42 all
```

Tanpa temuan baru:

```text
Review vibrant-oak-42: 0 temuan baru — loop selesai.
```

## 8. Larangan

- Tidak pernah mengubah kode, test, PRD, task, atau baris Review yang sudah ada.
- Tidak pernah commit, push, stash, atau checkout.
- Tidak pernah menulis temuan tanpa `file:line` yang sudah dibuka dan dicek.
- Tidak pernah menulis ulang temuan yang sudah ada sebagai temuan baru.

<!-- alp:harness-footer -->
