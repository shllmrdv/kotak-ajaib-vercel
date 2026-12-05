# Kotak Ajaib — Deploy ke Vercel

Folder ini adalah salinan siap-deploy. `app.py` menjalankan website dan API Gemini
di domain Vercel yang sama, sehingga frontend bisa memanggil `/api/health` dan
`/api/chat`.

## Isi folder

- `snns.html` — website.
- `app.py` — FastAPI backend untuk Vercel.
- `requirements.txt` — dependency FastAPI.

## Langkah deploy

1. Buat repository GitHub baru.
2. Upload **isi folder ini** ke root repository, sehingga `app.py` dan
   `requirements.txt` terlihat langsung di halaman utama repository.
3. Import repository itu dari dashboard Vercel. Vercel akan mendeteksi aplikasi
   Python/FastAPI. Jika Root Directory diminta, pilih folder yang berisi
   `app.py`.
4. Di Vercel buka **Project → Settings → Environment Variables**.
5. Tambahkan:
   - Name: `GEMINI_API_KEY`
   - Value: API key dari Google AI Studio
   - Environment: Production (tambahkan Preview/Development jika diperlukan)
6. Opsional: tambahkan `GEMINI_MODEL` jika ingin mengganti model default
   `gemini-3.5-flash-lite`. Gunakan nama model yang tersedia untuk API key-mu.
7. Deploy. Jika API key ditambahkan setelah deployment, jalankan redeploy agar
   deployment baru menerima variable tersebut.
8. Tes `https://DOMAIN-VERCEL/api/health`; hasil normal:
   `{"ready":true}`. Buka `https://DOMAIN-VERCEL/` untuk websitenya.

## Keamanan

- Jangan menaruh API key di `snns.html`, `app.py`, atau repository GitHub.
- Simpan key hanya sebagai Environment Variable di Vercel.
- Endpoint chat bersifat publik setelah website dideploy. Pantau kuota dan
  penggunaan Gemini API.

Dokumentasi: [Vercel Python Runtime](https://vercel.com/docs/functions/runtimes/python)
dan [Environment Variables](https://vercel.com/docs/environment-variables).
