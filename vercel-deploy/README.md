# Kotak Ajaib — Deploy ke Vercel

Folder ini berisi website dan backend Gemini dalam satu project. Frontend
mengakses endpoint `/api/health` dan `/api/chat` pada domain yang sama.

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
   `snns.html`, `requirements.txt`, `README.md`, dan `.gitignore`. Jangan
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

## 5. Tambahkan API key sebagai Environment Variable

Jika belum menambahkannya saat import:

1. Buka project di dashboard Vercel.
2. Buka **Settings → Environment Variables** lalu klik **Add New**.
3. Isi:
   - **Key/Name**: `GEMINI_API_KEY`
   - **Value**: API key yang dibuat di Google AI Studio
   - **Environments**: pilih **Production**. Pilih juga **Preview** jika ingin
     deployment preview dapat memakai AI.
   - **Type**: pilih **Secret/Sensitive** jika pilihan tersebut ditampilkan.
4. Klik **Save**.
5. Variable baru tidak mengubah deployment yang sudah berjalan. Buka
   **Deployments**, pilih deployment terbaru, lalu klik **Redeploy** dan
   konfirmasi. Tunggu sampai statusnya **Ready**.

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

- Jangan menaruh API key di `snns.html`, `app.py`, atau repository GitHub.
- Endpoint chat dapat diakses publik setelah website dideploy. Jaga API key dan
  pantau kuota serta penggunaan Gemini API.

Dokumentasi resmi:
[Vercel Git deployments](https://vercel.com/docs/git),
[FastAPI di Vercel](https://vercel.com/docs/frameworks/backend/fastapi),
[Environment Variables](https://vercel.com/docs/environment-variables/managing-environment-variables),
[Gemini models](https://ai.google.dev/gemini-api/docs/models).
