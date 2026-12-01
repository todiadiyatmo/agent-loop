<!-- alp:harness-header -->
**Harness: DeepSeek Harness (DSH).** Tidak ada slash command di sini — skill ini dipanggil
dengan namanya ("pakai alp-job untuk full suite"), dan setiap `alp-…` di teks di bawah
menyebut skill saudara, bukan sesuatu yang diketik. Kerja file memakai tool DSH sendiri:
`read`, `write`, `edit`, dan `bash`.

## Harness: DeepSeek Harness (DSH) — memantau job `alp-job`

Tool `bash` DSH memakai parameter `timeoutMs`, satuan **milidetik**. Default-nya tidak
disebutkan, jadi **selalu kirim `timeoutMs` sendiri**: `timeoutMs: 320000` pada setiap
panggilan `alp-job wait` (jendela default 300 detik). Exit 75 berarti panggil `wait` lagi
pada id yang sama.
<!-- /alp:harness-header -->

<!-- alp:harness-footer -->
## Harness: DSH — aturan yang menang

- Baca dengan `read`, ubah file sesi dengan `edit` (jangan menulis ulang seluruh file hanya
  untuk mengubah satu baris tabel), jalankan perintah dengan `bash`.
- Pertanyaan ke developer memakai pilihan terstruktur bila tool-nya tersedia, bukan ya/tidak
  polos.
<!-- /alp:harness-footer -->
