# Task 2: Endpoint GET /laporan/export.csv

Depends: 1

## Tujuan
Endpoint yang membaca filter dari query string dengan `bacaFilter` yang sudah
ada, menjalankan query laporan yang sama dengan halaman, lalu mengirim hasilnya
sebagai file CSV.

## File yang disentuh
- src/laporan/routes.ts: route `GET /laporan/export.csv`
- tests/laporan/export.test.ts: test endpoint (baru)

## Acceptance
- [ ] respons ber-`Content-Type: text/csv` dan `Content-Disposition: attachment; filename="laporan.csv"`
- [ ] isi file sama dengan baris yang tampil di halaman untuk filter yang sama
- [ ] filter tidak valid → 400, bukan file kosong

## Cek
`npm test -- tests/laporan/export.test.ts`
