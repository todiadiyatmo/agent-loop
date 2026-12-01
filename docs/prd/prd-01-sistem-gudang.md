# PRD 01 — Sistem Gudang (Laravel 13 + Vue + Inertia)

Status: approved · Tanggal: 2026-12-01

## Ringkasan

Membangun aplikasi web **Sistem Gudang** berbasis Laravel 13 dan Official Laravel Vue Starter Kit (`laravel/vue-starter-kit`) dengan database MySQL 8.4 melalui Docker Compose. Aplikasi ini mengelola Master Barang, Master Lokasi Penyimpanan, dan Penempatan Barang ke lokasi beserta jumlah stoknya melalui relasi many-to-many (`item_stocks`), dengan autentikasi bawaan starter kit, validasi penuh di backend Form Request, serta lokalisasi penuh `id` dan `en`. Seluruh implementasi dikerjakan di dalam folder `sample/` pada repo ini.

## Tujuan

- Menyediakan sistem pencatatan barang, lokasi penyimpanan, dan stok penempatan barang per lokasi bagi admin gudang.
- Menjadi studi kasus tutorial end-to-end bagi pengguna `agent-loop` untuk mempraktikkan alur `alp-plan` → `alp-prepare` → `alp-execute` → `alp-review` langsung di repo ini.

### User Story

1. Sebagai admin, saya dapat login ke sistem menggunakan autentikasi bawaan starter kit.
2. Sebagai admin, saya dapat mengelola data barang (lihat daftar, tambah, lihat detail, ubah, hapus).
3. Sebagai admin, saya dapat mengelola data lokasi penyimpanan (lihat daftar, tambah, lihat detail, ubah, hapus).
4. Sebagai admin, saya dapat menempatkan beberapa barang pada satu lokasi beserta jumlah stoknya.

## Scope

**Masuk:**

- Seluruh kode proyek Sistem Gudang ditempatkan di dalam folder `sample/` (isi `sample/` di-gitignore di repo `agent-loop` sehingga tidak mengotori repo utama).
- Infrastruktur database lokal: `sample/docker/docker-compose-dev.yml` khusus service MySQL `mysql:8.4`.
- Proyek Laravel 13 di `sample/app/` menggunakan Official Laravel Vue Starter Kit (`laravel/vue-starter-kit`: Vue 3 Composition API + TypeScript, Inertia, Tailwind CSS, shadcn-vue, Fortify).
- CRUD Master Barang (`items`), CRUD Master Lokasi (`storage_locations`), dan Penempatan Barang (`item_stocks` via relasi many-to-many).
- Validasi bisnis 100% di backend menggunakan Form Request Laravel; Vue hanya menampilkan `props.errors` dari Inertia.
- Lokalisasi penuh bahasa Indonesia (`id`) dan Inggris (`en`) di folder `sample/app/lang/`, di-share ke Vue melalui Inertia shared props (tanpa teks hard-coded di komponen).
- Seeder contoh data (admin, barang, lokasi, dan penempatan awal) serta `sample/README.md` setup dalam bahasa Indonesia.

**Tidak masuk:**

- Mengubah file milik repo `agent-loop` di luar `sample/` (`skills/`, `skills-overlay/`, `docs/`, `install.sh`, `tests/`, dll.).
- RBAC / Role & Permission (seluruh pengguna yang login memiliki satu level akses).
- Multi gudang, audit log, dan riwayat mutasi stok.
- Optimasi performa dan deployment produksi.
- Automated test (developer melakukan pengujian mandiri).
- Dockerfile apa pun maupun service container tambahan selain MySQL (nginx, php, node, phpmyadmin, dll.).
- Autentikasi kustom, layout dasar kustom, API JSON terpisah, atau CRUD berbasis modal/dialog/drawer/sheet.

## Desain

### 1. Aturan Lokasi Kerja & Harness

- **Kerjakan semuanya di dalam folder `sample/`.** Seluruh file hasil instalasi Laravel, Docker Compose, dan `README.md` proyek Sistem Gudang berada di `sample/`. Jangan membuat atau mengubah file di luar `sample/` selama eksekusi PRD ini.
- Folder `sample/` sudah disediakan (kosong, hanya `.gitkeep`) dan seluruh isinya di-gitignore oleh `.gitignore` repo ini (`sample/*` + `!sample/.gitkeep`).
- Agent **tidak boleh** menginstall package/software di level sistem (`apt`, `brew`, dsb.) secara mandiri. Jika prasyarat belum tersedia, hentikan proses dan konfirmasi ke developer.
- Agent **boleh** menginstall dependency lokal proyek via `composer` dan `npm` di dalam `sample/app/`.
- Prasyarat yang diasumsikan sudah tersedia di host: PHP 8.x terbaru (`pdo_mysql`, `mbstring`, `xml`, `curl`, `zip`, `intl`, `bcmath`, `gd`), Composer, Node.js + npm stable, serta Docker + Docker Compose (atau akses langsung ke MySQL 8 yang sudah berjalan).

### 2. Struktur Folder `sample/`

```text
sample/
├── app/                          → proyek Laravel 13 (laravel/vue-starter-kit)
│   ├── app/                      → Models, Http (Controllers, Requests, Middleware)
│   ├── database/                 → migrations, seeders
│   ├── lang/                     → file bahasa id/ dan en/
│   ├── resources/js/             → komponen Vue (TypeScript)
│   └── .env
├── docker/
│   └── docker-compose-dev.yml    → service MySQL 8.4 saja
└── README.md                     → dokumentasi setup (bahasa Indonesia)
```

Aplikasi Laravel (`php artisan serve`) dan Vite (`npm run dev`) berjalan langsung di host dari dalam `sample/app/` dan terhubung ke container MySQL.

### 3. ERD & Skema Database

![ERD Sistem Gudang](../images/prd-01-erd.svg)

Entitas dan aturan skema:

- **`items`**: `id`, `sku` (string, unik, wajib), `name` (string, wajib), `unit` (string, wajib), `timestamps`.
- **`storage_locations`**: `id`, `code` (string, unik, wajib), `name` (string, wajib), `description` (text, nullable), `timestamps`.
- **`item_stocks`** (pivot): `id`, `item_id` (FK → `items.id`, `cascadeOnDelete`), `storage_location_id` (FK → `storage_locations.id`, `cascadeOnDelete`), `quantity` (unsigned integer, minimal `0`), `timestamps`, serta composite unique `unique(['item_id', 'storage_location_id'])`.

Relasi Eloquent:

- `Item::storageLocations()` → `belongsToMany(StorageLocation::class, 'item_stocks')->withPivot('quantity')->withTimestamps()`.
- `StorageLocation::items()` → `belongsToMany(Item::class, 'item_stocks')->withPivot('quantity')->withTimestamps()`.

### 4. Routing & Pola Halaman

Semua route aplikasi berada di belakang middleware `auth`. Setiap aksi CRUD adalah halaman penuh (full page navigation) menggunakan `<Link>` dari Inertia — **bukan** modal/dialog/drawer/sheet dan **bukan** `window.location`.

Untuk menyeragamkan URI `/new` (alih-alih default `/create`), daftarkan `Route::resourceVerbs(['create' => 'new'])` di `AppServiceProvider` (atau definisikan route eksplisit dengan nama identik):

| Method | URI | Route name | Komponen Vue |
|---|---|---|---|
| `GET` | `/items` | `items.index` | `Pages/Items/Index.vue` |
| `GET` | `/items/new` | `items.create` | `Pages/Items/Create.vue` |
| `POST` | `/items` | `items.store` | — |
| `GET` | `/items/{item}` | `items.show` | `Pages/Items/Show.vue` |
| `GET` | `/items/{item}/edit` | `items.edit` | `Pages/Items/Edit.vue` |
| `PUT` | `/items/{item}` | `items.update` | — |
| `DELETE` | `/items/{item}` | `items.destroy` | — |
| `GET` | `/locations` | `locations.index` | `Pages/Locations/Index.vue` |
| `GET` | `/locations/new` | `locations.create` | `Pages/Locations/Create.vue` |
| `POST` | `/locations` | `locations.store` | — |
| `GET` | `/locations/{location}` | `locations.show` | `Pages/Locations/Show.vue` |
| `GET` | `/locations/{location}/edit` | `locations.edit` | `Pages/Locations/Edit.vue` |
| `PUT` | `/locations/{location}` | `locations.update` | — |
| `DELETE` | `/locations/{location}` | `locations.destroy` | — |
| `GET` | `/placements` | `placements.index` | `Pages/Placements/Index.vue` |
| `GET` | `/placements/new` | `placements.create` | `Pages/Placements/Create.vue` |
| `POST` | `/placements` | `placements.store` | — |

### 5. Mockup UI (Low-Fidelity — 1 SVG per Layar)

#### 5.1 Master Barang — Daftar (`GET /items`)

![Layar Daftar Master Barang](../images/prd-01-screen-items-index.svg)

#### 5.2 Master Barang — Form Tambah / Ubah (`GET /items/new`, `GET /items/{item}/edit`)

![Layar Form Master Barang](../images/prd-01-screen-items-form.svg)

#### 5.3 Master Barang — Detail (`GET /items/{item}`)

![Layar Detail Master Barang](../images/prd-01-screen-items-show.svg)

#### 5.4 Master Lokasi — Daftar (`GET /locations`)

![Layar Daftar Master Lokasi](../images/prd-01-screen-locations-index.svg)

#### 5.5 Master Lokasi — Form Tambah / Ubah (`GET /locations/new`, `GET /locations/{location}/edit`)

![Layar Form Master Lokasi](../images/prd-01-screen-locations-form.svg)

#### 5.6 Master Lokasi — Detail (`GET /locations/{location}`)

![Layar Detail Master Lokasi](../images/prd-01-screen-locations-show.svg)

#### 5.7 Penempatan Barang — Daftar (`GET /placements`)

![Layar Daftar Penempatan Barang](../images/prd-01-screen-placements-index.svg)

#### 5.8 Penempatan Barang — Form (`GET /placements/new`)

![Layar Form Penempatan Barang](../images/prd-01-screen-placements-create.svg)

Aturan perilaku Penempatan Barang:

- Pada `Pages/Placements/Create.vue`, pengguna memilih satu `storage_location_id`, lalu dapat menambah/menghapus baris barang secara dinamis, masing-masing berisi `item_id` dan `quantity` (integer ≥ 0).
- `POST /placements` memvalidasi lewat Form Request (lokasi wajib valid, minimal satu baris barang, setiap `item_id` valid dan unik dalam satu submit, setiap `quantity` integer ≥ 0), lalu menyinkronkan ke tabel `item_stocks` melalui `$location->items()->sync($pivotPayload)`.

### 6. Lokalisasi & Validasi

- Seluruh label, judul halaman, tombol, pesan flash sukses, dan pesan validasi ditempatkan di `sample/app/lang/id/` dan `sample/app/lang/en/`.
- `HandleInertiaRequests::share()` membagikan kamus terjemahan aktif (dan locale aktif) ke Vue via shared props; komponen Vue mengakses teks melalui helper/composable terjemahan, tanpa teks UI hard-coded.
- Tidak ada validasi bisnis di Vue; semua aturan validasi berada di Form Request (`StoreItemRequest`, `UpdateItemRequest`, `StoreStorageLocationRequest`, `UpdateStorageLocationRequest`, `StorePlacementRequest`).

## Acceptance Criteria

- [ ] Seluruh kode proyek Sistem Gudang berada di dalam folder `sample/` tanpa mengubah file repo `agent-loop` di luar `sample/`.
- [ ] `sample/docker/docker-compose-dev.yml` hanya berisi satu service MySQL berbasis image resmi `mysql:8.4` dan dapat terhubung dari aplikasi Laravel di `sample/app/`.
- [ ] Proyek Laravel 13 di `sample/app/` memakai `laravel/vue-starter-kit` apa adanya (Fortify auth + layout bawaan) tanpa Dockerfile.
- [ ] Migrasi membuat tabel `items`, `storage_locations`, dan `item_stocks` dengan FK `cascadeOnDelete`, `unique(item_id, storage_location_id)`, dan `quantity` integer min 0.
- [ ] Model `Item` dan `StorageLocation` memiliki relasi many-to-many dengan `withPivot('quantity')`.
- [ ] Pengguna belum login yang mengakses `/items`, `/locations`, atau `/placements` diarahkan ke halaman login; pengguna yang login dapat mengakses semua halaman.
- [ ] Master Barang mendukung full-page CRUD pada `/items`, `/items/new`, `/items/{item}`, `/items/{item}/edit` dengan validasi backend (SKU unik, nama & satuan wajib).
- [ ] Master Lokasi mendukung full-page CRUD pada `/locations`, `/locations/new`, `/locations/{location}`, `/locations/{location}/edit` dengan validasi backend (kode unik, nama wajib, deskripsi opsional).
- [ ] Penempatan Barang pada `/placements` dan `/placements/new` memungkinkan memilih 1 lokasi, menambah/menghapus beberapa baris barang + quantity secara dinamis, dan menyimpan ke `item_stocks` via relasi `sync`.
- [ ] Seluruh navigasi memakai Inertia `<Link>` tanpa modal/dialog/drawer untuk aksi CRUD.
- [ ] Seluruh teks UI (label, tombol, pesan sukses, pesan validasi) berasal dari `lang/id/` dan `lang/en/` via Inertia shared props tanpa string UI hard-coded di komponen Vue.
- [ ] Database seeder mengisi akun admin contoh serta contoh data barang, lokasi, dan penempatan awal.
- [ ] `sample/README.md` menjelaskan langkah setup lengkap dalam bahasa Indonesia.

## Bukti

- Spesifikasi awal: prompt tutorial Sistem Gudang (Laravel 13 + Vue Starter Kit + MySQL 8.4).
- Diagram ERD: `docs/images/prd-01-erd.svg`.
- Mockup UI (8 layar): `docs/images/prd-01-screen-*.svg`.

## Test Akhir

tidak ada

*(Automated test berada di luar scope PRD ini; setiap task diverifikasi dengan cek lokal di `sample/app/` seperti `php artisan migrate:fresh --seed`, `php artisan route:list`, dan `npm run build`.)*

## Task Breakdown

1. Setup `sample/docker/docker-compose-dev.yml` (MySQL 8.4 saja) dan instalasi Laravel 13 Vue Starter Kit di `sample/app/`. Depends: none
2. Buat migrasi (`items`, `storage_locations`, `item_stocks`), model `Item` & `StorageLocation` beserta relasi `withPivot('quantity')`, dan seeder contoh data di `sample/app/`. Depends: 1
3. Siapkan lokalisasi `sample/app/lang/id/` dan `en/`, Inertia shared props terjemahan + flash message, helper terjemahan Vue, serta `Route::resourceVerbs(['create' => 'new'])`. Depends: 1
4. Implementasi Master Barang: `StoreItemRequest`, `UpdateItemRequest`, `ItemController`, route resource `/items`, dan halaman `Pages/Items/{Index,Create,Edit,Show}.vue`. Depends: 2, 3
5. Implementasi Master Lokasi: `StoreStorageLocationRequest`, `UpdateStorageLocationRequest`, `StorageLocationController`, route resource `/locations`, dan halaman `Pages/Locations/{Index,Create,Edit,Show}.vue`. Depends: 2, 3
6. Implementasi Penempatan Barang: `StorePlacementRequest`, `PlacementController` (`index`, `create`, `store` via `sync`), route `/placements`, dan halaman `Pages/Placements/{Index,Create}.vue` dengan baris barang dinamis. Depends: 2, 3
7. Tambahkan menu navigasi (Barang, Lokasi, Penempatan) pada layout bawaan starter kit, verifikasi build frontend + route, dan tulis `sample/README.md` bahasa Indonesia. Depends: 4, 5, 6
