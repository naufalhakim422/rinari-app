---
name: performance-reliability
description: Standar rekayasa performa dan keandalan sistem (SRE & Performance Engineering), investigasi kebocoran memori (memory leak) & Out of Memory (OOM), bottleneck disk I/O & write latency spikes, TCP port exhaustion & TIME_WAIT saturation, kehabisan connection pool database, log aggregation & observabilitas APM, serta pola ketahanan circuit breaker, timeout, dan adaptive retry.
---

# Performance & Reliability Engineering

Skill ini memberikan panduan teknis mendalam dalam mendiagnosis, mengoptimasi, dan memulihkan masalah performa ekstrem, degradasi throughput, serta kegagalan stabilitas sistem produksi (*Site Reliability Engineering*).

---

## 1. Tujuan & Kapan Skill Digunakan

### Tujuan
- Mengidentifikasi dan melenyapkan bottleneck sumber daya (CPU, RAM, Disk I/O, Socket Jaringan, dan Pool Koneksi).
- Menjamin stabilitas sistem di bawah beban ekstrem melalui pola pertahanan arsitektur (*Circuit Breaker, Bulkheading, Backpressure*).
- Membangun observabilitas terpadu (metrik, log terstruktur, dan distributed tracing) untuk pemantauan proaktif dan deteksi anomali.

### Kapan Digunakan
- **Investigasi Kebocoran Memori (Memory Leak):** Penggunaan RAM proses terus meningkat linier hingga memicu restart OOM.
- **Lonjakan Latensi Disk I/O:** Latensi operasi tulis/baca meningkat tajam (*spikes*) yang melumpuhkan antrean request.
- **TCP Port Exhaustion:** Server tidak dapat membuka koneksi keluar baru (`Cannot assign requested address`).
- **Database Connection Pool Exhaustion:** Seluruh koneksi pool terisi penuh, menyebabkan request antre dan gagal akibat timeout.
- **Degradasi Layanan Pihak Ketiga:** Mencegah kegagalan API downstream melumpuhkan seluruh backend dengan menerapkan *Circuit Breaker*.

---

## 2. Langkah Diagnosis Masalah Performa & Keandalan

Gunakan alur diagnosis berikut untuk mengidentifikasi akar penyebab kelelahan sistem:

```mermaid
flowchart TD
    A["Deteksi Degradasi Performa"] --> B{"Tipe Sumber Daya"}
    B -->|"RAM Meningkat Terus"| C["Memory Profiling & Heap Dump Analysis"]
    B -->|"Disk I/O Wait Tinggi"| D["Analisis iostat, iotop & Disk Write Pattern"]
    B -->|"Koneksi Gagal / Socket Error"| E["Periksa ss / netstat TIME_WAIT & File Descriptors"]
    B -->|"Cascading Failures"| F["Audit Timeout, Thread Starvation & Circuit Breaker"]
    C --> G["Identifikasi Objek Uncollectable / Global References"]
    D --> H["Audit Sync Write, WAL Buffers & Flush Operations"]
    E --> I["Cek HTTP Client Reuse & SO_REUSEADDR"]
```

### Langkah Diagnostik:
1. **Diagnosis Memory Leak & OOM:**
   - Amati grafik alokasi memori (RSS vs Virtual Memory).
   - Buat Heap Dump atau jalankan profiler (misal `tracemalloc` di Python, `pprof` di Go, DevTools Memory di Dart/Flutter).
   - Analisis apakah objek bertambah setelah Garbage Collection (GC) dipicu secara manual.
2. **Diagnosis Disk I/O Bottleneck:**
   ```bash
   iostat -xz 1 10
   iotop -oPa
   ```
   - Periksa kolom `%util` (jika mendekati 100%, disk mengalami saturasi) dan `await` (waktu rata-rata I/O request dalam milidetik).
   - Periksa apakah logging atau penulisan database melakukan operasi sinkron (`fsync`) berlebihan.
3. **Diagnosis TCP Port Exhaustion:**
   ```bash
   ss -s
   netstat -nat | grep TIME_WAIT | wc -l
   ```
   - Jika jumlah socket `TIME_WAIT` mendekati rentang ephemeral port (`sysctl net.ipv4.ip_local_port_range`), sistem mengalami port exhaustion akibat klien tidak me-reuse koneksi HTTP (*connection pooling*).
4. **Diagnosis Database Connection Pool Exhaustion:**
   - Periksa metrik pool: `active_connections`, `idle_connections`, dan `pending_checkout_requests`.
   - Hitung durasi checkout: jika checkout menunggu lebih dari `pool_timeout` (misal 5 detik), cari query lambat yang menahan koneksi.

---

## 3. Root Cause Analysis (RCA Framework)

| Masalah Utama | Akar Masalah (Root Cause) | Mekanisme Pembuktian |
|---|---|---|
| **Memory Leak (RAM Terus Naik)** | Objek atau listener ditambahkan ke list/cache global atau controller tidak di-dispose, sehingga Garbage Collector tidak dapat membebaskan memori. | Heap snapshot menunjukkan jumlah instance objek bertambah seiring bertambahnya request tanpa pernah turun. |
| **TCP Port Exhaustion** | Aplikasi membuat instance `HttpClient` baru untuk setiap outgoing request alih-alih me-reuse satu singleton client dengan connection pooling. | Ribuan socket berada pada status `TIME_WAIT` menuju IP upstream yang sama. |
| **Disk I/O Latency Spikes** | Penulisan log dilakukan secara sinkron (*blocking file write*) pada storage lambat, atau basis data melakukan flush WAL masif pada disk non-SSD. | Lonjakan CPU `%wa` (*wait I/O*) bersamaan dengan lonjakan latensi endpoint. |
| **Connection Pool Starvation** | Satu endpoint mengeksekusi transaksi lambat yang menahan koneksi database, menghabiskan seluruh pool untuk endpoint lainnya. | Metrik `pool_exhausted` meningkat, disertai error `Timeout: Connection pool reached limit`. |
| **Cascading Downstream Outage** | Service B melambat, Service A terus mengirim request tanpa timeout dan tanpa circuit breaker hingga seluruh worker thread Service A habis. | Layanan utama crash meskipun beban pengguna normal, murni karena dependensi eksternal hang. |

---

## 4. Best Practices Rekayasa Performa & Keandalan

1. **Singleton HTTP Client dengan Connection Pooling:**
   - Jangan pernah menginstansiasi client HTTP baru per request. Gunakan shared client yang mendukung HTTP/2 multiplexing dan persistent keep-alive.
2. **Circuit Breaker Pattern:**
   - Pantau tingkat kegagalan (*error rate*) panggilan eksternal. Jika error $> 50\%$ dalam kurun 10 detik, buka sirkuit (*State: OPEN*) dan langsung gagalkan panggilan tanpa membuang waktu tunggu jaringan.
3. **Asynchronous & Buffered Logging:**
   - Gunakan logger non-blocking (misal log aggregation agent Fluentbit / Vector membaca dari buffer atau file asynchronous).
   - Jangan pernah melakukan log synchronous I/O pada jalur kritis (*critical path*) pemrosesan request.
4. **Lifecycle & Resource Disposal:**
   - Di Flutter/Dart: Selalu panggil `.dispose()` pada `TextEditingController`, `AnimationController`, `StreamSubscription`, dan `ScrollController` di method `dispose()`.
   - Di Python/Go: Gunakan context managers (`with` / `defer`) untuk menutup file, session, dan lock secara deterministik.
5. **Observabilitas Terpadu (Golden Signals):**
   - Pantau 4 Golden Signals: **Latency**, **Traffic**, **Errors**, dan **Saturation**.

---

## 5. Contoh Implementasi

### A. Circuit Breaker Sederhana dan Handal (Python)
```python
import time
from enum import Enum

class CircuitState(Enum):
    CLOSED = "CLOSED"      # Normal, traffic lewat
    OPEN = "OPEN"          # Rusak, request langsung ditolak
    HALF_OPEN = "HALF_OPEN"# Uji coba pemulihan

class CircuitBreaker:
    def __init__(self, failure_threshold=5, recovery_timeout=30):
        self.state = CircuitState.CLOSED
        self.failure_threshold = failure_threshold
        self.recovery_timeout = recovery_timeout
        self.failure_count = 0
        self.last_state_change = time.time()

    def call(self, func, *args, **kwargs):
        now = time.time()
        
        # Cek apakah sirkuit OPEN sudah melewati batas recovery
        if self.state == CircuitState.OPEN:
            if now - self.last_state_change > self.recovery_timeout:
                self.state = CircuitState.HALF_OPEN
            else:
                raise RuntimeError("CircuitBreaker OPEN: Layanan eksternal sedang mengalami gangguan.")

        try:
            result = func(*args, **kwargs)
            # Jika sukses saat HALF_OPEN, pulihkan sirkuit
            if self.state == CircuitState.HALF_OPEN:
                self.state = CircuitState.CLOSED
                self.failure_count = 0
            return result
        except Exception as e:
            self.failure_count += 1
            if self.failure_count >= self.failure_threshold:
                self.state = CircuitState.OPEN
                self.last_state_change = now
            raise e
```

### B. HTTP Client Reuse untuk Mencegah TCP Port Exhaustion (Python `httpx`)
```python
import httpx

# SALAH: client = httpx.Client() di dalam fungsi request (memicu port exhaustion)

# BENAR: Singleton reusable client dengan Connection Pooling
http_client = httpx.Client(
    limits=httpx.Limits(max_keepalive_connections=20, max_connections=100),
    timeout=httpx.Timeout(connect=2.0, read=5.0, write=5.0, pool=2.0),
)

def fetch_external_service_data(url: str):
    response = http_client.get(url)
    response.raise_for_status()
    return response.json()
```

---

## 6. Solusi dan Pencegahan

1. **Penyetelan Kernel Linux untuk High Throughput:**
   - Perlebar ephemeral port range dan aktifkan reuse socket:
     ```bash
     sysctl -w net.ipv4.ip_local_port_range="1024 65535"
     sysctl -w net.ipv4.tcp_tw_reuse=1
     sysctl -w net.core.somaxconn=4096
     ```
2. **Pembersihan Resource Controller di Flutter:**
   - Gunakan linter rule `cancel_subscriptions` dan `close_sinks` untuk memastikan tidak ada kebocoran memori pada widget stateful.
3. **Structured JSON Logging:**
   - Cetak log dalam format JSON terstruktur ke stdout, biarkan log collector (DaemonSet) yang menangani pengiriman ke Elasticsearch / Grafana Loki tanpa membebani proses utama.

---

## 7. Verifikasi dan Testing

1. **Load Test & Latency Profiling:**
   - Jalankan uji beban dengan `k6` atau `wrk` untuk mengamati latensi persentil ($P50, P95, P99$):
   ```javascript
   // k6 script snippet
   import http from 'k6/http';
   import { check } from 'k6';

   export const options = {
     vus: 50,
     duration: '30s',
     thresholds: {
       http_req_duration: ['p(95)<200'], // P95 harus di bawah 200ms
     },
   };

   export default function () {
     const res = http.get('https://api.example.com/api/v1/health');
     check(res, { 'status is 200': (r) => r.status === 200 });
   }
   ```

2. **Deteksi Kebocoran Socket (Socket Leak Check):**
   - Amati perubahan socket saat stress test berlangsung:
   ```bash
   watch -n 1 'ss -tan state time-wait | wc -l'
   ```
   *Kriteria Lulus:* Nilai socket TIME_WAIT stabil dan tidak bertambah tak terbatas.

---

## 8. Anti-pattern yang Harus Dihindari

- ❌ **Instansiasi HTTP Client Baru per Permintaan:** Menghabiskan port TCP lokal dan memicu error `EADDRNOTAVAIL`.
- ❌ **Tidak Mengatur Timeout Jaringan:** Membiarkan default timeout tak terbatas (`None`), menyebabkan thread terblokir selamanya jika server tujuan hang.
- ❌ **Synchronous File Logging di Handler Utama:** Menulis log langsung ke disk lokal pada setiap request di tengah load ribuan RPS.
- ❌ **Membiarkan State Listener / Controller Tanpa Dispose:** Menutup halaman atau dialog tanpa memanggil `.dispose()`, mengunci widget dan view hierarchy di RAM.
- ❌ **Blind Retry Storm:** Melakukan retry instan tanpa jeda backoff saat downstream sedang down total.
