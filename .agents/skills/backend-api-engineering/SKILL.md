---
name: backend-api-engineering
description: Panduan profesional rekayasa API backend modern mencakup REST, gRPC, WebSocket, API Gateway, Reverse Proxy, CORS, JWT auth, validasi payload, rate limiting, throttling, dan timeout resilience. Gunakan saat merancang, mengaudit, mengoptimasi, atau menyelesaikan insiden pada antarmuka backend dan komunikasi antar-layanan.
---

# Backend API Engineering

Skill ini memberikan metodologi standar rekayasa API backend berkinerja tinggi, aman, dan tahan banting (*fault-tolerant*), mencakup arsitektur REST, gRPC, dan WebSocket serta komponen ingress seperti API Gateway dan Reverse Proxy.

---

## 1. Tujuan & Kapan Skill Digunakan

### Tujuan
- Menstandarkan siklus hidup perancangan, implementasi, dan pengamanan antarmuka pemrograman aplikasi (API).
- Memastikan API memiliki latensi rendah, validasi input ketat, otorisasi berbasis peran/klaim yang aman, serta ketahanan terhadap kegagalan jaringan atau lonjakan lalu lintas (*traffic spikes*).

### Kapan Digunakan
- **Desain Arsitektur API Baru:** Menentukan protokol yang tepat (REST vs gRPC vs WebSocket) dan strategi kontrak API.
- **Troubleshooting & Insiden API:** Menangani masalah CORS, kegagalan autentikasi JWT, koneksi WebSocket putus-nyambung, atau timeout berantai (*cascading timeouts*).
- **Hardening & Rate Limiting:** Menerapkan pembatasan laju (*rate limiting*), throttling, dan validasi skema payload ketat untuk mencegah kelebihan beban server.
- **Review Desain Ingress:** Mengonfigurasi API Gateway, reverse proxy (Nginx, Traefik, Envoy), TLS termination, dan header forwarding.

---

## 2. Langkah Diagnosis Masalah API

Saat terjadi kegagalan atau degradasi performa API, jalankan langkah diagnostik terstruktur berikut:

```mermaid
flowchart TD
    A["Deteksi Masalah API"] --> B{"Jenis Gejala"}
    B -->|"4xx / Auth / CORS"| C["Audit Header, Token & Payload"]
    B -->|"5xx / Timeout"| D["Cek Reverse Proxy & Upstream Latency"]
    B -->|"Koneksi Putus / Socket"| E["Inspeksi Handshake & TCP/WS State"]
    C --> F["Periksa Validasi Skema & CORS Policy"]
    D --> G["Cek Upstream Timeout, Throttling & Pooling"]
    E --> H["Analisis Keep-Alive, Heartbeat & Proxy Buffer"]
```

### Langkah Diagnostik:
1. **Inspeksi HTTP Status Code & Header:**
   - Bedakan antara kesalahan klien (`400 Bad Request`, `401 Unauthorized`, `403 Forbidden`, `422 Unprocessable Content`, `429 Too Many Requests`) dan server (`502 Bad Gateway`, `503 Service Unavailable`, `504 Gateway Timeout`).
   - Periksa header keamanan kritis: `Authorization: Bearer <token>`, `Access-Control-Allow-Origin`, `X-Request-ID`, `Content-Type`.

2. **Audit Reverse Proxy & Gateway Logs:**
   - Analisis waktu respons `upstream_response_time` vs `request_time` pada Nginx/Envoy untuk mengisolasi bottleneck (jaringan vs aplikasi upstream).
   - Periksa buffer overflow dan drop koneksi: `client_max_body_size`, `proxy_read_timeout`.

3. **Verifikasi Validasi Payload & Dekoding JSON:**
   - Pastikan kesalahan bukan karena parsing JSON rekursif, ketidakcocokan tipe data (misal string vs integer), atau payload melebihi batas memori buffer.

4. **Investigasi WebSocket & gRPC Streaming:**
   - WebSocket: Periksa status handshake HTTP 101 Switching Protocols, TCP FIN vs RST, ping/pong interval, dan timeout reverse proxy.
   - gRPC: Periksa status code kanonikal (`UNAVAILABLE`, `DEADLINE_EXCEEDED`, `UNAUTHENTICATED`) dan tracing HTTP/2 multiplexing.

---

## 3. Root Cause Analysis (RCA Framework)

| Masalah Utama | Kemungkinan Penyebab Dasar (Root Cause) | Mekanisme Pembuktian |
|---|---|---|
| **CORS Policy Error** | Browser memblokir preflight request (`OPTIONS`) karena header `Access-Control-Allow-Methods` atau `Allow-Headers` tidak lengkap, atau credentials `true` bentrok dengan wildcard `*`. | Cek respons HTTP pada preflight `OPTIONS` via cURL atau browser DevTools Network tab. |
| **504 Gateway Timeout** | Service upstream lambat merespons karena query database lambat, external API blocking, atau connection starvation, melebihi timeout reverse proxy. | Bandingkan `proxy_read_timeout` Nginx dengan APM trace/log durasi handler backend. |
| **429 Throttling Spikes** | Algoritma rate limit (misal Fixed Window) mengalami fenomena *boundary burst*, atau reverse proxy salah membaca IP klien (misal membaca IP load balancer internal). | Periksa konfigurasi `X-Forwarded-For` / `CF-Connecting-IP` dan algoritma bucket Redis. |
| **JWT Verification Failure** | Jam server desinkronisasi (NTP drift), manipulasi header alg (`none`), atau penggunaan public key / secret key yang salah antar-environment. | Dekode payload JWT, bandingkan `exp`, `nbf`, `iss`, dan `aud` terhadap timestamp server saat ini. |
| **WebSocket Connection Drop** | Reverse proxy memutuskan koneksi idle karena timeout koneksi pendek tanpa adanya mekanisme ping-pong / heartbeat berkala. | Simulasikan koneksi idle dan amati setelah berapa detik proxy mengirim `TCP RST`. |

---

## 4. Best Practices Rekayasa API

1. **API Gateway & Reverse Proxy:**
   - Sentralisasi TLS termination, validasi JWT terdistribusi (*edge token validation*), dan global rate limiting pada gateway.
   - Teruskan identitas terverifikasi ke microservice downstream menggunakan header terproteksi internal (misal `X-User-ID`, `X-User-Roles`).
2. **CORS Ketat (Principle of Least Privilege):**
   - **Dilarang** menggunakan `Access-Control-Allow-Origin: *` bersamaan dengan `Access-Control-Allow-Credentials: true`.
   - Gunakan allowlist eksplisit berbasis regex atau daftar domain domain resmi (misal `https://app.rinari.com`).
3. **Validasi Payload & Skema Ketat:**
   - Terapkan validasi berbasis schema (Pydantic di Python/FastAPI, Zod di Node.js, Struct Validator di Go).
   - Batasi ukuran body request (`Content-Length` restriction) untuk mencegah serangan Denial of Service berbasis memori.
4. **Strategi Timeout Bertingkat (Timeout Hierarchy):**
   - `Client Timeout` > `Gateway/Proxy Timeout` > `Upstream API Timeout` > `Database/Sub-service Timeout`.
   - Pastikan upstream menghentikan pemrosesan ketika koneksi klien sudah diputus (*cancellation token / context cancellation*).
5. **Rate Limiting & Throttling Adaptif:**
   - Gunakan algoritma **Token Bucket** atau **Leaky Bucket** dengan backend Redis untuk rate limiting terdistribusi.
   - Sediakan response headers standar RFC: `X-RateLimit-Limit`, `X-RateLimit-Remaining`, `X-RateLimit-Reset`, `Retry-After`.

---

## 5. Contoh Implementasi

### A. FastAPI: Rate Limiting, Payload Validation, dan CORS Aman
```python
from fastapi import FastAPI, Depends, HTTPException, status, Request
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field, constr
import time

app = FastAPI(title="Production Secure API", docs_url=None, redoc_url=None)

# 1. CORS Allowlist Ketat
ORIGIN_ALLOWLIST = [
    "https://rinari.web.app",
    "https://admin.rinari.com",
]

app.add_middleware(
    CORSMiddleware,
    allow_origins=ORIGIN_ALLOWLIST,
    allow_credentials=True,
    allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE"],
    allow_headers=["Authorization", "Content-Type", "X-Request-ID"],
    max_age=600,  # Cache preflight options 10 menit
)

# 2. Strict Payload Validation Model
class TransactionCreateRequest(BaseModel):
    wallet_id: constr(strip_whitespace=True, min_length=3, max_length=64)
    amount: float = Field(gt=0, le=1_000_000_000, description="Nominal harus lebih dari 0")
    description: constr(strip_whitespace=True, max_length=255)
    category_id: constr(strip_whitespace=True, min_length=2, max_length=32)

    class Config:
        extra = "forbid"  # Tolak atribut tak dikenal untuk mencegah mass-assignment

# 3. Middleware Timeout & Request Tracing
@app.middleware("http")
async def add_security_headers_and_timeout(request: Request, call_next):
    start_time = time.time()
    response = await call_next(request)
    process_time = time.time() - start_time
    response.headers["X-Process-Time"] = f"{process_time:.4f}s"
    response.headers["X-Content-Type-Options"] = "nosniff"
    response.headers["X-Frame-Options"] = "DENY"
    return response
```

### B. Konfigurasi Nginx Reverse Proxy (WebSocket, Rate Limit & Timeout)
```nginx
# Rate Limit Zone: 10 request per detik per IP
limit_req_zone $binary_remote_addr zone=api_limit:10m rate=10r/s;

server {
    listen 443 ssl http2;
    server_name api.rinari.com;

    # SSL hardening
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers HIGH:!aNULL:!MD5;

    client_max_body_size 5M;

    # REST API Upstream
    location /api/ {
        limit_req zone=api_limit burst=20 nodelay;
        
        proxy_pass http://backend_upstream;
        proxy_http_version 1.1;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;

        # Timeouts hierarkis
        proxy_connect_timeout 5s;
        proxy_send_timeout 10s;
        proxy_read_timeout 15s;
    }

    # WebSocket Upstream
    location /ws/ {
        proxy_pass http://ws_upstream;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "Upgrade";
        proxy_set_header Host $host;

        # Keep alive connection timeout untuk WebSocket
        proxy_read_timeout 3600s;
        proxy_send_timeout 3600s;
    }
}
```

---

## 6. Solusi dan Pencegahan

1. **Pencegahan Token Hijacking & Expiration Glitches:**
   - Gunakan Access Token berumur pendek (misal 15 menit) dan Refresh Token yang tersimpan aman di HTTP-Only secure cookie atau secure device storage.
   - Rotasi Refresh Token setiap kali digunakan (*Refresh Token Rotation*).
2. **WebSocket Heartbeat / Keepalive:**
   - Klien dan server wajib menyepakati heartbeat (misal ping/pong setiap 30 detik).
   - Jika ping tidak berbalas dalam 2 interval berturut-turut, tutup koneksi dari sisi klien dan lakukan reconnect dengan *exponential backoff*.
3. **Graceful Handling saat Downstream Degradasi:**
   - Gunakan *circuit breaker* (misal Resilience4j, PyBreaker) saat memanggil API pihak ketiga untuk menghindari thread exhaustion.

---

## 7. Verifikasi dan Testing

Lakukan pengujian otomatis dan validasi berikut:

1. **Preflight CORS Test:**
   ```bash
   curl -I -X OPTIONS https://api.example.com/api/v1/resource \
     -H "Origin: https://app.example.com" \
     -H "Access-Control-Request-Method: POST" \
     -H "Access-Control-Request-Headers: Authorization,Content-Type"
   ```
   *Verifikasi:* Output wajib menghasilkan `HTTP/1.1 200/204` dengan header `Access-Control-Allow-Origin: https://app.example.com`.

2. **Rate Limit Stress Test:**
   - Kirim $N$ request melebihi batas burst menggunakan `hey` atau `wrk`:
   ```bash
   hey -n 50 -c 10 https://api.example.com/api/v1/health
   ```
   *Verifikasi:* Request ke-21 dan seterusnya harus menerima respon `429 Too Many Requests`.

3. **Malformed Payload Injection Test:**
   - Kirim JSON dengan field ekstra, tipe data tertukar, atau string sepanjang 10MB.
   *Verifikasi:* Server mengembalikan `400 / 413 / 422` secara instan tanpa mengalami lonjakan konsumsi CPU/RAM.

---

## 8. Anti-pattern yang Harus Dihindari

- ❌ **Wildcard CORS dengan Credentials:** Membuka `Access-Control-Allow-Origin: *` saat menggunakan cookie/auth session, memicu kerentanan pencurian data cross-origin.
- ❌ **Missing Upstream Timeouts:** Membiarkan `proxy_read_timeout` bernilai tak terhingga (`0` atau default sangat besar seperti 10 menit), menyebabkan koneksi gateway macet saat upstream hang.
- ❌ **Unvalidated Large JSON Payloads:** Membaca seluruh body request ke dalam memori tanpa pembatasan ukuran (`Content-Length` check), membuka celah OOM (*Out Of Memory*).
- ❌ **Exposing Internal Microservice Traces in 5xx:** Mengembalikan stack trace mentah bahasa pemrograman (misal Python traceback, Java exception dump) kepada klien publik.
- ❌ **Stateful WebSocket tanpa Sticky Session atau PubSub:** Menghubungkan WebSocket ke beberapa server backend tanpa redis/message broker, menyebabkan pesan antarpengguna hilang karena perbedaan node target.
