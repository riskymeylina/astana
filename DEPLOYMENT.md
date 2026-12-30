# Panduan Deployment Astana (`astana.surly.my.id` & `api-astana.surly.my.id`)

Arsitektur produksi:
- **Frontend (Flutter Web)**: GitHub Pages di `https://astana.surly.my.id` (deploy otomatis lewat `.github/workflows/deploy-web.yml`).
- **Backend (Node.js/Express + MySQL 8.4)**: Docker Compose di `backend/docker-compose.yml`.
- **Akses Publik Backend**: Cloudflare Tunnel (`cloudflared`) ke `https://api-astana.surly.my.id` → `http://backend:3000`.
- **Base Database Awal**: `backend/database/01_pui_base.sql` (salinan identik `pui(1).sql`) + `backend/database/02_mark_base_seeders.sql` agar seeder lama tidak menduplikasi properti atau menimpa password user.

---

## 1. Peringatan Keamanan Penting (Wajib!)

File `.env` di root repo saat ini **ter-track di Git**. Sebelum push publik ke GitHub:
1. Hapus dari tracking git (file lokal tidak akan terhapus):
   ```bash
   git rm --cached .env
   ```
2. **Rotasi** kredensial yang sempat ter-commit (`JWT_SECRET`, `DB_PASSWORD`, `TELEGRAM_BOT_TOKEN`, `MIDTRANS_SERVER_KEY`, `MIDTRANS_SIGNATURE_KEY`).

---

## 2. Konfigurasi Backend Docker (`backend/.env`)

Salin contoh konfigurasi dari `backend/.env.example` lalu sesuaikan nilai berikut di `backend/.env`:

```env
NODE_ENV=production
PORT=3000
HOST_PORT=3000
DEBUG_ERRORS=false

DB_HOST=mysql
DB_PORT=3306
DB_NAME=pui
DB_USER=astana_app
DB_PASSWORD=<password-kuat-user-db>
MYSQL_ROOT_PASSWORD=<password-kuat-root-mysql>
AUTO_SEED=false

JWT_SECRET=<hasil-random-48-byte-hex>
CORS_ORIGIN=https://astana.surly.my.id
ALLOW_LOCAL_CORS=false

CLOUDFLARE_TUNNEL_TOKEN=<token-dari-cloudflare-zero-trust>

FIREBASE_PROJECT_ID=astana-95032
TELEGRAM_BOT_TOKEN=<token-bot>
TELEGRAM_CHAT_ID=<chat-id>

MIDTRANS_SERVER_KEY=<server-key>
MIDTRANS_CLIENT_KEY=<client-key>
MIDTRANS_IS_PRODUCTION=false
MIDTRANS_SIGNATURE_KEY=<signature-key>
```

> Generate `JWT_SECRET` kuat dengan perintah:
> ```bash
> node -e "console.log(require('crypto').randomBytes(48).toString('hex'))"
> ```
> **Jangan** isi `DB_USER=root` di Docker Compose karena MySQL 8.4 menolak `MYSQL_USER=root`.

---

## 3. Konfigurasi Cloudflare Tunnel (`api-astana.surly.my.id`)

1. Buka **Cloudflare Zero Trust** → **Networks** → **Tunnels** → **Create a tunnel** (Cloudflared).
2. Salin **tunnel token** ke `CLOUDFLARE_TUNNEL_TOKEN` di `backend/.env`.
3. Pada tab **Public Hostname**, tambahkan:
   - **Subdomain**: `api-astana`
   - **Domain**: `surly.my.id`
   - **Type**: `HTTP`
   - **URL**: `backend:3000`
4. Di pengaturan SSL/TLS zone `surly.my.id`:
   - Gunakan mode **Full (strict)**.
   - Aktifkan **Always Use HTTPS**.

---

## 4. Menjalankan Backend + MySQL + Tunnel

Pastikan Docker Desktop / Docker Engine berjalan, lalu dari folder `backend/`:

```bash
cd backend
docker compose --profile tunnel up -d --build
```

Untuk verifikasi lokal (tanpa tunnel dulu):
```bash
docker compose up -d --build
curl http://127.0.0.1:3000/api/health
```

Cek log dan status:
```bash
docker compose --profile tunnel ps
docker compose --profile tunnel logs -f mysql backend cloudflared
```

Verifikasi global:
```bash
curl https://api-astana.surly.my.id/api/health
```
Respons yang diharapkan: `{"message":"Backend berjalan","status":"ok"}`.

---

## 5. Reset Database ke Base Awal `pui(1).sql`

Saat pertama kali dijalankan (volume `mysql_data` kosong), MySQL otomatis mengimpor `backend/database/01_pui_base.sql` dan `backend/database/02_mark_base_seeders.sql`. Rebuild biasa (`docker compose up -d --build`) **tidak menghapus data produksi** yang sudah masuk.

Jika ingin mereset ulang database ke kondisi awal `pui(1).sql`:

- **Reset DB + uploads**:
  ```bash
  cd backend
  docker compose --profile tunnel down -v
  docker compose --profile tunnel up -d --build
  ```
- **Reset DB saja (pertahankan file uploads)**:
  ```bash
  cd backend
  docker compose --profile tunnel down
  docker volume rm backend_mysql_data
  docker compose --profile tunnel up -d --build
  ```
  *(Sesuaikan nama volume dengan hasil `docker volume ls | grep mysql_data`.)*

---

## 6. Konfigurasi GitHub Pages (`astana.surly.my.id`)

1. Di Cloudflare DNS (`surly.my.id`), tambahkan record:
   - **Type**: `CNAME`
   - **Name**: `astana`
   - **Target**: `riskymeylina.github.io`
   - **Proxy status**: **DNS only** (awan abu-abu) agar GitHub Pages dapat menerbitkan sertifikat SSL otomatis.
2. Di GitHub repository → **Settings** → **Pages**:
   - **Source**: **GitHub Actions**
   - **Custom domain**: `astana.surly.my.id`
   - Centang **Enforce HTTPS** setelah sertifikat selesai diterbitkan.
3. Merge/push perubahan ke branch `main` (atau jalankan manual dari tab **Actions** → **Deploy Flutter Web to GitHub Pages** → **Run workflow**).

---

## 7. Konfigurasi Firebase & Midtrans

- **Firebase Auth (Google Sign-In)**:
  Buka Firebase Console (project `astana-95032`) → **Authentication** → **Settings** → **Authorized domains** → tambahkan `astana.surly.my.id`.
- **Midtrans Payment Notification URL**:
  Atur ke `https://api-astana.surly.my.id/api/purchases/midtrans-webhook`.
