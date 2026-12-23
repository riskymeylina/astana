# Pengujian QRIS Midtrans Sandbox

## Konfigurasi

Salin `backend/.env.example` menjadi `backend/.env`, lalu isi hanya di
server:

```env
MIDTRANS_SERVER_KEY=<Server Key from the Sandbox dashboard>
MIDTRANS_CLIENT_KEY=<Client Key from the Sandbox dashboard>
MIDTRANS_IS_PRODUCTION=false
MIDTRANS_SANDBOX_QRIS_MIN_AMOUNT=10000
MIDTRANS_SANDBOX_QRIS_MAX_AMOUNT=1000000
```

Jangan masukkan Server Key atau Signature Key ke Flutter, Postman collection
yang dibagikan, Git, atau chat. Signature webhook Midtrans diverifikasi memakai
`MIDTRANS_SERVER_KEY`.
Tidak ada `MIDTRANS_SIGNATURE_KEY` terpisah yang perlu dikonfigurasi; jika
variabel tersebut masih ada di `.env`, backend mengabaikannya.
Salin key dari dashboard Sandbox atau Production yang sesuai. Backend memilih
endpoint berdasarkan `MIDTRANS_IS_PRODUCTION`; backend tidak mengandalkan pola
prefix key untuk menentukan lingkungan. Jika key dan endpoint tidak cocok,
respons autentikasi Midtrans (termasuk pesan penolakannya) akan diteruskan
sebagai error API. Simpan Server Key yang hanya ditampilkan saat dibuat dengan
aman, khusus di environment backend.
Referensi resmi: [Access Keys](https://docs.midtrans.com/docs/access-keys) dan
[API Authorization Headers](https://docs.midtrans.com/docs/api-authorization-headers).

Untuk demo Sandbox, backend menyesuaikan nominal charge ke rentang pengujian
(default minimum Rp10.000 dan maksimum Rp1.000.000). Nilai asli tetap tersimpan
sebagai `payment_amount`/harga pesanan dan ditambahkan sebagai
`midtrans_original_gross_amount`; charge Midtrans tersimpan sebagai
`midtrans_gross_amount`. QR resmi Midtrans memuat nominal uji; aplikasi
menampilkan perbedaannya. Settlement atau capture Sandbox yang signature dan
nominalnya tervalidasi memindahkan pesanan ke `payment_review` agar staf dapat
memeriksanya. Status Midtrans tetap berlabel `sandbox_settlement` atau
`sandbox_capture`; transaksi ini tidak membuat invoice maupun dihitung sebagai
pendapatan.

Tombol simulasi di aplikasi tetap tersedia sebagai jalur demo manual dan hanya
aktif jika backend dikonfigurasi untuk Sandbox. Jalur itu menandai transaksi
`simulated`, bukan sebagai pembayaran Midtrans.

Pada Production, backend mengirim total pesanan penuh dan tombol simulasi
dinonaktifkan. Jangan memakai nominal Sandbox untuk penagihan sungguhan.

Jalankan migration untuk menambah kolom nominal charge, lalu restart backend
setelah mengubah `.env`:

```bash
cd backend
npm run migrate
npm run dev
```

## Pengujian melalui Postman

### Opsi A: uji langsung ke Midtrans

`POST https://api.sandbox.midtrans.com/v2/charge`

Headers:

```text
Authorization: Basic {{base64_server_key_colon}}
Content-Type: application/json
Accept: application/json
```

Nilai `base64_server_key_colon` adalah Base64 dari
Server Key yang diambil dari Sandbox Dashboard diikuti titik dua (`:`).
Jangan gunakan Client Key untuk Basic Auth; QRIS Core API menggunakan Server Key.

Body:

```json
{
  "payment_type": "qris",
  "transaction_details": {
    "order_id": "ASTANA-POSTMAN-001",
    "gross_amount": 10000
  },
  "customer_details": {
    "first_name": "Pembeli Sandbox",
    "phone": "081234567890"
  },
  "item_details": [
    {
      "id": "PROP-1",
      "price": 10000,
      "quantity": 1,
      "name": "Uji QRIS Astana Karya"
    }
  ],
  "qris": {
    "acquirer": "gopay"
  }
}
```

Respons sukses biasanya berisi `transaction_id`, `order_id`, `transaction_status`
`pending`, `expiry_time`, dan `actions` dengan action
`generate-qr-code`. Gunakan `actions[].url` sebagai gambar QRIS.

### Opsi B: uji melalui backend aplikasi

### 1. Login untuk mendapatkan token

`POST http://localhost:3000/api/auth/login`

Headers:

```text
Content-Type: application/json
```

Body:

```json
{
  "email": "email-pembeli-sandbox",
  "password": "password-pembeli-sandbox"
}
```

Salin `token` dari respons login. Endpoint pemesanan memakai token tersebut.

### 2. Buat pemesanan QRIS

`POST http://localhost:3000/api/purchases`

Headers:

```text
Content-Type: application/json
Authorization: Bearer {{buyer_token}}
```

Body:

```json
{
  "propertyId": 1,
  "paymentMethod": "QRIS",
  "buyerName": "Pembeli Sandbox",
  "buyerPhone": "081234567890",
  "buyerAddress": "Alamat pengujian",
  "notes": "Pengujian QRIS Midtrans Sandbox"
}
```

`propertyId` harus menunjuk properti yang masih tersedia. Respons sukses
mengandung:

```json
{
  "purchase": {
    "midtransOrderId": "ASTANA-...",
    "midtransTransactionId": "...",
    "midtransQrUrl": "https://...",
    "midtransQrResourceUrl": "https://api.sandbox.midtrans.com/v2/qris/.../qr-code",
    "midtransGrossAmount": 1000000,
    "midtransPaymentStatus": "pending",
    "isSandboxSimulationAvailable": true,
    "midtransExpiryTime": "..."
  }
}
```

`midtransQrUrl` adalah endpoint gambar QR yang diproksi backend. Flutter
mengakses endpoint tersebut dengan Bearer token; backend mengambil PNG dari URL
`actions` Midtrans menggunakan Server Key dan memeriksa hak akses pemilik
pesanan. `midtransQrResourceUrl` berisi resource resmi Midtrans (tidak berisi
credentials); gunakan proxy URL untuk menampilkan QR di aplikasi.
`paymentAmount` tetap total pesanan, sedangkan `midtransGrossAmount`
adalah nominal yang benar-benar diminta dari Midtrans. Key yang disimpan di
environment Postman tidak otomatis tersedia untuk backend; isi `backend/.env`
dan restart server. Jika Midtrans gagal membuat transaksi, backend membatalkan
pesanan yang belum memiliki QR dan tidak membuat QR dummy.

### 3. Cek status

`GET http://localhost:3000/api/purchases/{{purchase_id}}/midtrans-status`

Headers:

```text
Authorization: Bearer {{buyer_token}}
```

Status yang diproses adalah `pending`, `settlement`, `expire`, dan `cancel`.
Pada Sandbox, status Midtrans dicatat tetapi tidak melunasi pesanan penuh;
gunakan tombol simulasi untuk menyelesaikan demo. Pada Production, status
`settlement` hanya mengonfirmasi pesanan jika nominal Midtrans sama dengan total
pesanan. Status `expire` atau `cancel` mengubah pesanan menjadi `cancelled`.
Endpoint detail dan pemeriksaan status menerima peran `pembeli`, `staf`, dan
`admin`; pembeli hanya dapat melihat pesanan miliknya. Endpoint laporan juga
tersedia untuk `staf` dan `admin`.

Laporan menggunakan satu agregasi transaksi canonical yang menghapus duplikasi
antara pesanan online dan penjualan historis. `total_transactions` menghitung
transaksi canonical semua status; `confirmed_transactions`,
`sold_units`, dan `total_revenue` hanya menghitung penjualan completed.
Simulasi Sandbox bukan pelunasan: transaksi simulasi tidak menambah revenue
atau hitungan penjualan confirmed. `GET /api/admin/reports/sales` menyertakan
`historicalSales` dan `totalRevenue` dari agregasi yang sama dengan laporan
global. Payload transaksi menandai simulasi melalui
`midtransPaymentStatus: "simulated"` dan `isSandboxSimulated: true`.
Endpoint `/api/admin/reports/sales` dan `/api/admin/reports/transactions`
menyertakan field `summary` (jumlah transaksi, confirmed/sold, pembeli unik,
dan revenue) yang berasal dari agregasi server yang sama.

## Webhook Midtrans

Atur URL notification pada Midtrans Sandbox ke:

```text
https://alamat-backend-yang-bisa-diakses-midtrans.com/api/purchases/midtrans-webhook
```

Untuk pengujian lokal, gunakan tunnel HTTPS seperti Cloudflare Tunnel atau
ngrok. Midtrans tidak dapat mengakses `localhost`.

Webhook tidak memerlukan login aplikasi. Backend memverifikasi
`signature_key`, lingkungan pesanan, dan nominal Midtrans. Settlement Sandbox
yang valid memindahkan pesanan ke `payment_review`; nominal yang tidak cocok
tidak mengubahnya ke status tersebut. Pesanan hanya dikonfirmasi dan invoice
dibuat setelah settlement Production yang nominalnya cocok dengan total
pesanan.

## Normalisasi transaksi demo lama (operator saja)

Jika seluruh transaksi confirmed saat ini memang data demo dan hanya dua
transaksi confirmed terbaru yang harus dipertahankan, jalankan utilitas ini
secara manual. Utilitas tidak dipanggil oleh startup atau migration. Hentikan
backend terlebih dahulu, verifikasi database berisi data demo saja, lalu set
`MIDTRANS_IS_PRODUCTION=false`, `ALLOW_DEMO_TRANSACTION_NORMALIZATION=true`,
dan `DEMO_NORMALIZATION_SERVER_STOPPED=true` pada environment proses saat
menjalankan `npm run db:normalize-demo-transactions` (jalankan `npm run migrate`
terlebih dahulu jika migration operation-marker belum diterapkan). Transaksi
confirmed lama akan ditandai cancelled dalam satu transaksi DB; status properti
dihitung ulang (penjualan historis completed yang masih ada tetap berstatus
Terjual) dan jumlah transaksi, pembatalan, serta properti yang dibuka dilaporkan.
Marker database mencegah utilitas dijalankan lagi. Jangan jalankan pada data
Production atau data yang mencakup transaksi asli.

## QRIS dan Payment Link

Keduanya adalah alur berbeda:

- **QRIS Core API**: backend memanggil `POST https://api.sandbox.midtrans.com/v2/charge`
  dengan `payment_type: "qris"`. Respons berisi QR dinamis untuk ditampilkan
  sendiri di aplikasi.
- **Payment Link**: Midtrans membuat URL halaman pembayaran yang di-host
  Midtrans. Pengguna membuka URL tersebut, lalu memilih metode pembayaran yang
  tersedia.

Keduanya dapat tersedia dalam satu sistem, tetapi satu pesanan sebaiknya
memakai satu alur pembayaran. Jangan membuat QRIS dan Payment Link untuk
order ID yang sama. Webhook tetap menjadi sumber pembaruan status untuk
keduanya.
