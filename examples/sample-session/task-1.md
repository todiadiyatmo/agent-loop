# Task 1: Fungsi pembentuk CSV dari baris laporan

Depends: none

## Tujuan
Ada satu fungsi murni yang mengubah daftar baris laporan menjadi teks CSV:
baris header dari nama kolom, nilai yang memuat koma, kutip, atau baris baru
di-escape sesuai RFC 4180.

## File yang disentuh
- src/laporan/csv.ts: fungsi `keCsv(kolom, baris)` (baru)
- tests/laporan/csv.test.ts: test untuk escape dan baris kosong (baru)

## Acceptance
- [ ] `keCsv` mengembalikan header + satu baris per data, dipisah `\r\n`
- [ ] nilai berisi `,`, `"`, atau baris baru dibungkus kutip, kutip di dalamnya digandakan
- [ ] daftar kosong menghasilkan header saja

## Cek
`npm test -- tests/laporan/csv.test.ts`
