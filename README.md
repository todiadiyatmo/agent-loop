# agent-loop

Coding agent paling sering gagal bukan karena kodenya, tetapi karena rencananya:
ide besar dikerjakan sekaligus, konteks hilang di tengah jalan, dan tidak ada yang
memeriksa hasilnya terhadap apa yang diminta. `agent-loop` adalah contoh tipis
cara plan yang benar: ide atau PRD dipecah menjadi **sesi task di disk**,
dikerjakan satu unit satu commit, **direview** dengan bukti `file:line`, lalu
diulang sampai review tidak menemukan apa-apa lagi.

Isinya lima skill, satu CLI, dan tidak ada yang lain:

| Skill | Peran |
|---|---|
| `alp-plan` | ide → PRD di `docs/prd/` lewat wawancara singkat, lalu berhenti untuk persetujuan |
| `alp-prepare` | PRD → sesi task di `./tmp/{session-id}/`, atau tambah task ke sesi yang ada |
| `alp-execute` | kerjakan task satu per satu atau semuanya; satu unit = satu commit |
| `alp-review` | baca diff sesi, catat temuan sebagai baris review; tidak pernah mengubah kode |
| `alp-job` | jalankan perintah lama secara lepas, pantau di foreground |

Didukung di **Claude Code, Codex, opencode, DSH (DeepSeek Harness), dan AGY
(Google Antigravity)**.

## Tutorial

Tutorial singkat penggunaan dapat dibaca di:

- [**Tutorial: Membangun Sistem Gudang dengan `agent-loop`**](docs/tutorial.md) — panduan langkah demi langkah alur `alp-plan` → `alp-prepare` → `alp-execute` → `alp-review` pada studi kasus nyata.
- [**Contoh PRD Sistem Gudang**](docs/prd/prd-01-sistem-gudang.md) — contoh PRD lengkap dengan ERD dan mockup SVG.

## Daftar isi

- [Tutorial](#tutorial)
- [Instal](#instal)
- [Cara kerja](#cara-kerja)
  - [Alur utama](#alur-utama)
  - [Dua cara eksekusi](#dua-cara-eksekusi)
  - [Isi folder sesi](#isi-folder-sesi)
  - [`alp-job`](#alp-job)
- [Loop](#loop)
- [Asal-usul](#asal-usul)
- [Lisensi](#lisensi)

## Instal

```bash
git clone <url-repo-ini> agent-loop && cd agent-loop
bash install.sh                    # semua harness yang terdeteksi
bash install.sh --claude --codex   # atau pilih sendiri: --claude --codex --opencode --dsh --agy
```

Installer hanya menyalin file: skill ke folder skill tiap harness, CLI ke
`~/.agent-loop/bin/alp-job`. Tidak ada yang ditulis ke `AGENTS.md`/`CLAUDE.md`
global, `~/.bashrc`, atau konfigurasi harness.

```bash
bash uninstall.sh                  # hapus alp-* dan ~/.agent-loop/bin (log job dibiarkan)
bash tests/smoke.sh                # uji install/uninstall di HOME sandbox ./tmp/smoke-home
```

## Cara kerja

### Alur utama

![Alur utama: alp-plan, alp-prepare, alp-execute, alp-review, ulangi bila ada temuan](assets/diagrams/alur-utama.svg)

```text
alp-plan tambahkan export CSV di halaman laporan   # wawancara → docs/prd/prd-01-export-csv.md, berhenti
alp-prepare docs/prd/prd-01-export-csv.md          # setelah disetujui → ./tmp/vibrant-oak-42/
alp-execute vibrant-oak-42 all                     # kerjakan semua task
alp-review vibrant-oak-42                          # catat temuan sebagai baris review
alp-execute vibrant-oak-42 all                     # baris review dikerjakan lebih dulu
```

Cara memanggil skill per harness:

| Harness | Pemanggilan |
|---|---|
| Claude Code, opencode, AGY | `/alp-plan …`, `/alp-prepare …`, `/alp-execute …`, `/alp-review …` |
| Codex, DSH | sebut nama skill-nya: "pakai alp-execute pada vibrant-oak-42" |

### Dua cara eksekusi

![Dua cara eksekusi: semua lalu review sekali, atau satu task lalu review](assets/diagrams/dua-cara-eksekusi.svg)

`alp-execute {id} all` cepat dan cocok untuk task yang saling lepas.
`alp-execute {id}` (satu unit) lalu `alp-review {id}` lebih lambat, tetapi
kesalahan di task awal ketahuan sebelum task berikutnya dibangun di atasnya.
`alp-execute {id} task-3` mengerjakan satu task tertentu.

### Isi folder sesi

![Isi folder sesi dan skill yang menulis setiap file](assets/diagrams/isi-folder-sesi.svg)

Sesi tinggal di project, di `./tmp/{session-id}/`, dan `tmp/` masuk `.gitignore`.
`memory.md` hanya ditambah, tidak pernah ditimpa — itu satu-satunya ingatan
antar-eksekusi. Contoh sesi lengkap ada di
[`examples/sample-session/`](examples/sample-session/).

### `alp-job`

![alp-job: run, wait, exit 75 berarti wait lagi, lalu clean](assets/diagrams/alp-job.svg)

```bash
~/.agent-loop/bin/alp-job run --session vibrant-oak-42 --task full-suite -- npm test
~/.agent-loop/bin/alp-job wait vibrant-oak-42-full-suite-npm-test
```

| Exit | Arti |
|---|---|
| `0` / `1` | job berakhir 0 / bukan 0 |
| `2` | id tidak dikenal |
| `3` | ditolak: id itu masih berjalan atau sedang diluncurkan |
| `4` | pid hilang tanpa hasil (dibunuh, crash, OOM) |
| `64` | salah pakai |
| `75` | jendela `wait` habis, job masih hidup — `wait` lagi |

## Loop

Tidak ada runner otomatis, dan memang sengaja. Loop-nya hanya ini:

1. `alp-execute {id} all`
2. `alp-review {id}`
3. Ada baris review baru, atau masih ada unit yang bisa dikerjakan? Kembali
   ke 1. Sisa pekerjaan tertahan task `blocked`? Putuskan blocker-nya dulu, ubah
   statusnya menjadi `todo`, baru kembali ke 1. Semua `done` dan review tidak
   menemukan apa-apa lagi? Selesai.

`alp-execute` selalu mengerjakan baris review yang `todo` sebelum task, jadi
langkah 1 yang sama memperbaiki temuan putaran sebelumnya. Tiap putaran
meninggalkan commit `{session-id} task-N: …` / `review-N: …` yang bisa dibaca dan
di-revert satu per satu. Skrip yang mengulang dua perintah itu mudah ditulis;
yang tidak bisa diotomasi adalah keputusan kapan sebuah temuan memang bukan
masalah — itu tetap di tangan developer.

## Asal-usul

Disarikan dari TCA (`tonjoo-coding-agent`) dan menggantikan `prd-coder`.

## Lisensi

[MIT](LICENSE)
