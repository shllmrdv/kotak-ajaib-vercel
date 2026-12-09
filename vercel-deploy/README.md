# Kotak Ajaib — Deploy ke Vercel

Folder ini berisi website dan backend Gemini dalam satu project. Frontend
mengakses endpoint `/api/health` dan `/api/chat` pada domain yang sama, serta
Supabase untuk login lintas perangkat dan sinkronisasi status pengisian minat.

## 1. Upload isi folder ke GitHub

1. Masuk ke [GitHub](https://github.com) lalu klik **+ → New repository**.
2. Isi **Repository name**, misalnya `kotak-ajaib-vercel`.
3. Pilih **Private** (disarankan) atau **Public**. Repository pribadi di akun
   GitHub personal bisa dihubungkan ke Vercel.
4. Pada bagian **Initialize this repository**, jangan centang README, `.gitignore`,
   atau license. Semua file yang diperlukan sudah ada di folder ini.
5. Klik **Create repository**.
6. Di repository yang baru dibuat, klik **Add file → Upload files**.
7. Dari folder `vercel-deploy` di komputer, unggah **isi foldernya**: `app.py`,
   `snns.html`, `supabase-config.js`, `requirements.txt`, `README.md`,
   `.gitignore`, dan folder `supabase` yang berisi `schema.sql`. Jangan
   mengunggah folder `vercel-deploy` sebagai subfolder.
8. Pastikan `app.py` dan `requirements.txt` terlihat langsung di halaman utama
   repository, lalu klik **Commit changes**.

## 2. Buat API key Gemini

1. Buka [Google AI Studio API Keys](https://aistudio.google.com/app/apikey) dan
   masuk dengan akun Google.
2. Klik **Create API key**. Jika diminta, pilih atau buat Google Cloud project.
3. Salin API key dan simpan sementara dengan aman. Jangan kirim ke chat, jangan
   tempel ke file website, dan jangan unggah ke GitHub.

## 3. Hubungkan GitHub ke Vercel

1. Masuk ke [Vercel](https://vercel.com) menggunakan akun GitHub yang sama.
2. Dari dashboard Vercel klik **Add New… → Project** (atau **New Project**).
3. Jika diminta memasang Vercel GitHub App, klik **Install** atau **Configure
   GitHub App**. Pilih akun GitHub personal, lalu izinkan akses ke repository
   `kotak-ajaib-vercel` (atau pilih **All repositories** jika memang diinginkan).
   Selesaikan dengan **Install/Save**.
4. Kembali ke Vercel. Di daftar repository, cari repository tersebut lalu klik
   **Import**.

## 4. Pilihan pada halaman Configure Project

Gunakan pilihan berikut sebelum deploy:

- **Project Name**: biarkan nama yang disarankan atau isi
  `kotak-ajaib-vercel`. Nama ini menjadi bagian dari alamat `.vercel.app`.
- **Team**: pilih akun personal / **Hobby** jika tersedia dan kamu ingin memakai
  project personal.
- **Framework Preset**: pilih **FastAPI** jika terdeteksi. Jika tidak ada pilihan
  FastAPI, pilih **Other**; Vercel tetap membaca `app.py` dan `requirements.txt`.
- **Root Directory**: pilih `./` atau `.` (repository root), karena `app.py`
  berada langsung di root repository. Jangan pilih subfolder.
- **Build and Output Settings**: biarkan default. Jangan isi **Build Command**,
  **Output Directory**, atau override lain.
- **Environment Variables**: jika bagian ini tersedia, masukkan variable
  `GEMINI_API_KEY` sekarang seperti langkah di bawah. Jika tidak tersedia pada
  halaman ini, tambahkan setelah project dibuat sebelum redeploy.

Lalu klik **Deploy** dan tunggu sampai status deployment **Ready**.

## 5. Tambahkan Environment Variables

Jika belum menambahkannya saat import:

1. Buka project di dashboard Vercel.
2. Buka **Settings → Environment Variables** lalu klik **Add New**.
3. Isi:
   - **Key/Name**: `GEMINI_API_KEY`
   - **Value**: API key yang dibuat di Google AI Studio
   - **Environments**: pilih **Production**. Pilih juga **Preview** jika ingin
     deployment preview dapat memakai AI.
   - **Type**: pilih **Secret/Sensitive** jika pilihan tersebut ditampilkan.
4. Tambahkan variable kedua:
   - **Key/Name**: `TEACHER_ACCESS_CODE`
   - **Value**: buat kode akses rahasia baru yang ditetapkan sekolah. Kode ini
     tidak memiliki nilai bawaan dan tidak dapat dilihat kembali dari website.
   - **Environments**: pilih **Production** (dan **Preview** bila diperlukan).
   - **Type**: pilih **Secret/Sensitive** jika tersedia. Jangan simpan kodenya
     di HTML, file konfigurasi browser, atau repository.
5. Klik **Save**.
6. Variable baru tidak mengubah deployment yang sudah berjalan. Buka
   **Deployments**, pilih deployment terbaru, lalu klik **Redeploy** dan
   konfirmasi. Tunggu sampai statusnya **Ready**.

Saat server lokal dijalankan melalui `START_WEBSITE.bat`, terminal meminta
kode akses guru secara tersembunyi bila `TEACHER_ACCESS_CODE` belum diatur.
Masukkan kode yang ditetapkan sekolah.

Jika kode akses terlupa, admin harus mengganti nilai `TEACHER_ACCESS_CODE`
di Environment Variables Vercel lalu redeploy. Untuk server lokal, hentikan
server dan jalankan ulang `START_WEBSITE.bat`, lalu tetapkan kode baru saat
diminta. Kode akses bersama ini berbeda dari password akun guru.

Tidak perlu menambahkan `GEMINI_MODEL` untuk penggunaan biasa. Backend memakai
default `gemini-3.5-flash-lite`; jika ingin menggantinya, tambahkan variable
`GEMINI_MODEL` dengan nama model Gemini yang tersedia untuk API key-mu, lalu
redeploy.

## 6. Tes website dan AI

1. Di Vercel, buka deployment berstatus **Ready**, lalu klik **Visit**. Alamatnya
   berbentuk `https://nama-project.vercel.app`.
2. Tes endpoint kesehatan dengan membuka
   `https://nama-project.vercel.app/api/health`. Hasil yang diharapkan:
   `{"ready":true}`.
3. Buka alamat utama tadi, masuk ke bagian TemanMU, lalu kirim pesan untuk
   memastikan balasan AI berfungsi.

## Jika belum berhasil

- Hasil `{"ready":false}`: cek ejaan nama variable harus persis
  `GEMINI_API_KEY`, pastikan **Production** terpilih, lalu redeploy.
- Website terbuka tetapi chat gagal: cek **Deployments → deployment terbaru →
  Functions/Runtime Logs**. Pesan error Gemini biasanya menjelaskan apakah key
  atau nama model yang ditolak.
- Deployment gagal: buka deployment tersebut dan periksa **Build Logs**.
  Pastikan `app.py`, `requirements.txt`, dan `snns.html` berada di root
  repository.
- Setiap perubahan yang dikirim ke branch production (biasanya `main`) akan
  memicu deployment baru otomatis.

## Keamanan dan biaya

- Jangan menaruh API key Gemini di `snns.html`, `app.py`, atau repository GitHub.
- `TEACHER_ACCESS_CODE` harus disetel sebagai environment variable server. Kode
  akses bersama adalah lapisan tambahan, bukan pengganti password akun guru.
- `supabase-config.js` berisi Project URL dan publishable/anon key yang memang
  digunakan browser. Jangan pernah menaruh key `service_role` di frontend.
- Endpoint chat dapat diakses publik setelah website dideploy. Jaga API key dan
  pantau kuota serta penggunaan Gemini API.

Dokumentasi resmi:
[Vercel Git deployments](https://vercel.com/docs/git),
[FastAPI di Vercel](https://vercel.com/docs/frameworks/backend/fastapi),
[Environment Variables](https://vercel.com/docs/environment-variables/managing-environment-variables),
[Gemini models](https://ai.google.dev/gemini-api/docs/models).

## Supabase untuk login dan rekap minat lintas perangkat

Fitur sinkronisasi menyimpan **ID siswa, ID pengisian, dan waktu selesai saja**.
Skor dan jawaban minat tetap tersimpan lokal di perangkat siswa. Rekap guru
hanya menampilkan siswa dampingan yang sudah/belum mengisi, jumlah pengisian,
dan waktu terakhir. Hasil game tidak dikirim ke Supabase.

1. Buat project di [Supabase](https://supabase.com/) dan buka **SQL Editor**.
2. Jalankan seluruh isi `supabase/schema.sql`. Script ini membuat profil,
   event pengisian, jadwal konseling otomatis, trigger pendaftaran siswa, dan
   kebijakan Row Level Security. Jalankan ulang setelah memperbarui website
   agar fungsi ketersediaan serta pemesanan slot ikut terpasang.
3. Buka **Project Settings → API**. Salin **Project URL** dan **publishable
   key** (atau legacy **anon key**) ke `supabase-config.js`:
   - `url`: Project URL
   - `anonKey`: publishable/anon key

   Key tersebut memang digunakan oleh browser. **Jangan pernah** memasukkan
   `service_role` key di file ini atau di HTML; akses dibatasi oleh RLS.
4. Di Supabase **Authentication → Providers → Email**, pastikan pendaftaran
   email diaktifkan. Di **Authentication → URL Configuration**, set **Site URL** ke
   domain Vercel production, misalnya `https://nama-project.vercel.app`.
   Tambahkan domain itu juga ke daftar **Redirect URLs**.
5. Siapkan akun guru satu per satu. Ini dilakukan admin di dashboard Supabase,
   bukan lewat formulir daftar di website:

   **A. Buat akun.** Buka **Authentication → Users → Add user**, lalu buat user
   dengan email guru yang akan dipakai untuk login. Ikuti formulir Supabase
   sampai user muncul di daftar **Users**. Catat alamat emailnya persis; email
   ini harus sama dengan email yang nanti dimasukkan ke SQL.

   **B. Atur peran guru.** Buka **SQL Editor → New query**. Salin SQL di bawah,
   lalu ganti nilai contoh sebelum menekan **Run**:
   - `guru@example.com`: email akun guru yang baru dibuat.
   - `'a'`: slot guru yang belum dipakai (`a`, `b`, atau `c`). Gunakan
     huruf kecil dan jangan hapus tanda petiknya.
   - `'Bu Aisyah'`: nama guru yang ingin ditampilkan di website.

   Contoh ini untuk Bu Aisyah, email `guru@example.com`, dan slot `a`:

   ```sql
   update public.profiles as p
   set role = 'teacher',
       teacher_slot = 'a',
       display_name = 'Bu Aisyah'
   from auth.users as u
   where u.id = p.id
     and lower(u.email) = lower('guru@example.com');
   ```

   **C. Periksa hasilnya.** Klik **Run**. Pesan **Success** hanya berarti query
   berhasil dijalankan; email yang keliru bisa membuatnya tidak mengubah akun
   mana pun. Jalankan query pemeriksaan ini setelah mengganti email contoh:

   ```sql
   select p.display_name, p.role, p.teacher_slot
   from public.profiles as p
   join auth.users as u on u.id = p.id
   where lower(u.email) = lower('guru@example.com');
   ```

   Hasilnya harus menampilkan nama guru, `teacher`, dan slot yang dipilih.
   Jika hasilnya kosong, pastikan akun sudah muncul di **Authentication →
   Users** dan email di query sama persis dengan email akun.

   Gunakan slot `a` untuk Bu Aisyah (Kelas XI), `b` untuk Bu Rizka (Kelas X),
   dan `c` untuk Bu Layla (Kelas XII). Slot `a`, `b`, dan `c` masing-masing
   hanya boleh dipakai satu akun guru. Guru masuk dari pilihan profil yang
   sesuai lalu mengisi kode akses yang diverifikasi server.
   Pendaftaran publik hanya membuat akun siswa. Akun untuk tiga guru harus
   dibuat admin melalui **Authentication → Users**, lalu diberi peran `teacher`
   dan slot `a`, `b`, atau `c` di `profiles`. Login Guru BK menampilkan tiga
   profil tersebut dan harus cocok dengan email akun; website tidak memberi
   hak guru kepada akun baru dari browser. Satu akun guru digunakan per slot.
   Saat siswa mendaftar, isi nama, kelas, email, dan guru BK pendamping. Siswa
   juga wajib mengisi nomor telepon ketika mengajukan konsultasi.
6. Jadwal konsultasi berdurasi 45 menit:

   | Guru | Senin–Rabu | Kamis |
   | --- | --- | --- |
   | Bu Aisyah | 07.30, 08.15 | 09.00, 09.45 |
   | Bu Rizka | 09.00, 09.45 | 10.30, 11.15 |
   | Bu Layla | 10.30, 11.15 | 13.00, 13.45 |

   Slot yang sudah dipesan tetap ditampilkan tetapi tidak bisa dipilih. Jika
   slot baru saja dipesan siswa lain, pilih waktu lain yang masih tersedia.
   Nomor telepon hanya ditampilkan pada jadwal guru yang menerima permintaan.
   Setelah perubahan schema, jalankan kembali seluruh `supabase/schema.sql`
   pada SQL Editor agar kolom dan fungsi RPC baru terpasang.
7. Commit file ke GitHub dan tunggu Vercel deploy. Siswa mendaftar/masuk dengan
   akun Supabase yang sama di setiap perangkat. Guru masuk dengan akun yang
   dibuat admin; dashboard jadwal otomatis terbuka setelah login.

Akun demo lokal sebelumnya tidak otomatis menjadi akun Supabase. Pengguna perlu
mendaftar/masuk kembali. Riwayat dan status kuis lama di `localStorage` juga
tidak otomatis diimpor; status baru tercatat setelah siswa mengisi kuis lagi.
Supabase menyinkronkan hanya rekap pengisian minat; fitur demo lain yang masih
menggunakan `localStorage` tetap khusus browser.
