# TKA Remote Dart Backend (`tka_remote_backend`)

Server mandiri berbasis **Dart Native** (`dart:io` `HttpServer`) untuk aplikasi **TKA (Tiket Kereta Api)** (`appstka`).
Komponen ini merupakan **satu-satunya tempat penyimpanan secret server-side** (`SUPABASE_SECRET_KEY`, `BREVO_API_KEY`, `TURNSTILE_SECRET_KEY`, `MAPTILER_API_KEY`, `OTP_HASH_PEPPER`).

---

## 1. Persiapan Environment (`.env`)

1. Salin file `.env.example` menjadi `.env` di dalam folder `remote_backend/`:
   ```bash
   cp .env.example .env
   ```
2. Isi variabel wajib di `remote_backend/.env`:
   - `ENVIRONMENT`: `development` | `staging` | `production`
   - `SUPABASE_URL`: URL project Supabase (`https://<project>.supabase.co`)
   - `SUPABASE_PUBLISHABLE_KEY`: Publishable / Anon key Supabase (`sb_publishable_...`)
   - `SUPABASE_SECRET_KEY`: Secret / Service Role key Supabase (`sb_secret_...`)
   - `BREVO_API_KEY`: API Key Brevo (`xkeysib-...`)
   - `TURNSTILE_SECRET_KEY`: Secret key Cloudflare Turnstile
   - `OTP_HASH_PEPPER`: String acak minimal 32 karakter untuk HMAC-SHA256 OTP

> **Penting**: File `.env` sudah masuk di `.gitignore`. Jangan pernah melakukan commit file `.env` ke Git.

---

## 2. Menjalankan Secara Mandiri (Development & Production)

### A. Menjalankan dengan Dart CLI
```bash
cd remote_backend
dart pub get
dart run bin/server.dart
```

### B. Menjalankan bersama Flutter Web (`localhost:5500`) dari Root Project
```bash
dart run tool/run_dev.dart
```

### C. Menjalankan di Production dengan Docker Compose + Nginx HTTPS
```bash
cd remote_backend
docker compose up -d --build
```
Gunakan konfigurasi `nginx.production.conf` pada reverse proxy Nginx di depan container `127.0.0.1:8787` untuk terminasi TLS/HTTPS dan dukungan WebSocket `/realtime/v1/websocket`.

---

## 3. Menjalankan Automated Security & Integration Tests

```bash
cd remote_backend
dart analyze
dart test
```

