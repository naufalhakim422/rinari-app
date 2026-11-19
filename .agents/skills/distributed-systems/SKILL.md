---
name: distributed-systems
description: Panduan arsitektur dan pemecahan masalah sistem terdistribusi, idempotency keys, penanganan race conditions, mitigasi deadlock terdistribusi, transaksi terdistribusi (Saga pattern, 2PC), message queue management (RabbitMQ, Kafka, Redis Streams), pencegahan concurrent map writes dan unchecked type assertions, serta strategi retry dengan exponential backoff dan jitter.
---

# Distributed Systems

Skill ini memberikan panduan komprehensif dalam perancangan, penanganan konkurensi tingkat tinggi, serta pemecahan masalah integrasi sistem terdistribusi dan komunikasi asynchronous.

---

## 1. Tujuan & Kapan Skill Digunakan

### Tujuan
- Menjamin konsistensi data (*data consistency*) dan toleransi kesalahan (*fault tolerance*) pada lingkungan multi-instance atau microservices.
- Mencegah inkonsistensi saldo/inventori akibat request ganda (*double charging / duplicate execution*).
- Menjamin pipeline komunikasi message queue berjalan lancar tanpa kehilangan pesan (*at-least-once with idempotency*).

### Kapan Digunakan
- **Implementasi Pembayaran & Mutasi Saldo:** Menerapkan kunci idempotensi (*Idempotency Key*) untuk mencegah eksekusi ganda pada network retry.
- **Race Condition & Double Spending:** Dua thread atau instance backend memodifikasi data yang sama secara bersamaan.
- **Troubleshooting Message Queue:** Penumpukan pesan (*lag / backlog*), *dead letter queue* (DLQ) membludak, atau pesan terduplikasi.
- **Crash Akibat Concurrency di Go/Node:** Terjadi *fatal error: concurrent map read and map write* atau panic akibat *unchecked type assertions*.
- **Integrasi Layanan Tidak Stabil:** Mendesain strategi retry dengan *exponential backoff* dan *jitter* untuk meredam *thundering herd problem*.

---

## 2. Langkah Diagnosis Sistem Terdistribusi

Gunakan alur diagnosis berikut ketika mendeteksi anomali pada sistem terdistribusi:

```mermaid
flowchart TD
    A["Anomali Sistem Terdistribusi"] --> B{"Gejala Utama"}
    B -->|"Duplikasi Data / Double Charge"| C["Audit Idempotency Key & Storage State"]
    B -->|"Panic / Process Crash"| D["Cek Concurrent Writes & Type Assertions"]
    B -->|"Pesan Menumpuk / Worker Hang"| E["Inspeksi Queue Lag, Prefetch & Consumer Ack"]
    C --> F["Periksa Redis SetNX / DB Unique Constraint"]
    D --> G["Jalankan Go Race Detector / Safe Type Checks"]
    E --> H["Analisis Dead Letter Queue & Backpressure"]
```

### Langkah Diagnostik:
1. **Analisis Request Lifecycle & Correlation ID:**
   - Lacak `X-Request-ID` atau `X-Correlation-ID` di seluruh log layanan untuk memetakan alur request dari gateway hingga queue worker.
2. **Periksa Status Idempotensi:**
   - Cek apakah klien mengirim header `Idempotency-Key`.
   - Periksa status cache/database kunci idempotensi: apakah kunci berstatus `IN_PROGRESS` atau `COMPLETED` saat request kedua tiba?
3. **Deteksi Data Races & Concurrency Faults:**
   - Pada aplikasi Go: Jalankan tes atau aplikasi dengan flag race detector: `go test -race ./...` atau `go run -race .`.
   - Periksa apakah ada map global yang diakses bersama tanpa `sync.RWMutex` atau `sync.Map`.
4. **Audit Metrik Message Broker (Kafka / RabbitMQ / Redis):**
   - Amati consumer lag, unacknowledged messages, connection drops, dan memory watermark broker.
   - Periksa apakah consumer mengalami OOM atau timeout saat memproses payload tertentu (*poison pill message*).

---

## 3. Root Cause Analysis (RCA Framework)

| Masalah Utama | Akar Masalah (Root Cause) | Mekanisme Pembuktian |
|---|---|---|
| **Double Charging / Duplicate Records** | Klien melakukan network retry karena timeout sementara backend sebelumnya telah memproses data tanpa validasi idempotensi. | Ditemukan 2 record berbeda dengan parameter bisnis sama tetapi timestamp berjarak beberapa milidetik/detik. |
| **Concurrent Map Writes Crash** | Beberapa goroutine / thread membaca dan menulis ke variabel map internal bahasa pemrograman tanpa mekanisme locking/sinkronisasi. | Log crash menampilkan: `fatal error: concurrent map writes` atau SIGSEGV. |
| **Unchecked Type Assertion Panic** | Program melakukan type assertion `val.(MyType)` tanpa idiom `val, ok := val.(MyType)`, sehingga program panic saat menerima tipe data `nil` atau berbeda. | Log panic menampilkan: `interface conversion: interface {} is nil, not string`. |
| **Thundering Herd / Retry Storm** | Seluruh klien melakukan retry serentak pada detik yang sama setelah service upstream pulih, membebani kembali server yang baru bangkit. | Grafik traffic incoming membentuk lonjakan vertikal tajam setiap interval tetap (misal setiap 5 detik). |
| **Consumer Hang / Stuck Queue** | Consumer tidak mengirim `ACK` atau `NACK`, dan prefetch count bernilai tak terhingga, menyebabkan worker menimbun pesan tanpa memprosesnya. | Queue unacked messages bertambah sementara CPU consumer 0%. |

---

## 4. Best Practices Sistem Terdistribusi

1. **Penerapan Idempotensi End-to-End:**
   - Simpan hasil eksekusi request idempotensi bersama statusnya (`PENDING`, `COMPLETED`, `FAILED`) dalam penyimpanan terpusat (Redis/DB).
   - Jika request dengan key sama datang saat status masih `PENDING`, kembalikan `409 Conflict` atau tunggu respon pertama selesai.
2. **Gunakan Exponential Backoff dengan Full Jitter:**
   - Formula interval retry:  
     $$t_{\text{sleep}} = \text{random}(0, \min(t_{\text{max}}, t_{\text{base}} \times 2^{\text{attempt}}))$$
   - Penambahan jitter acak mencegah seluruh klien memukul server secara bersamaan.
3. **Pola Transaksi Terdistribusi (Saga Pattern):**
   - Hindari Two-Phase Commit (2PC) pada arsitektur modern karena mengunci resource jaringan.
   - Gunakan **Saga Orchestration** atau **Choreography** dengan aksi kompensasi (*compensating actions*) untuk membatalkan langkah sebelumnya jika ada tahapan yang gagal.
4. **Safe Concurrency & Typing:**
   - Selalu lindungi shared in-memory state menggunakan mutex, channel, atau struktur concurrent-safe.
   - Lakukan pemeriksaan eksplisit terhadap casting dan unmarshaling data.

---

## 5. Contoh Implementasi

### A. Idempotency Manager dengan Redis Lock (Python)
```python
import redis
import json
import time

r = redis.Redis(host="localhost", port=6379, db=0, decode_responses=True)

class IdempotencyError(Exception):
    pass

def process_idempotent_operation(key: str, payload: dict, operation_fn):
    lock_key = f"idemp:lock:{key}"
    data_key = f"idemp:data:{key}"
    
    # 1. Cek apakah operasi sudah pernah selesai
    cached_result = r.get(data_key)
    if cached_result:
        return json.loads(cached_result), False  # (data, was_executed)

    # 2. Coba peroleh lock atomik dengan TTL 30 detik
    acquired = r.set(lock_key, "IN_PROGRESS", nx=True, ex=30)
    if not acquired:
        raise IdempotencyError("Operasi sedang diproses oleh permintaan lain. Silakan coba sesaat lagi.")

    try:
        # 3. Jalankan operasi bisnis utama
        result = operation_fn(payload)

        # 4. Simpan hasil sukses dengan TTL 24 jam
        r.set(data_key, json.dumps(result), ex=86400)
        return result, True
    finally:
        # 5. Lepas lock pemrosesan
        r.delete(lock_key)
```

### B. Safe Concurrency & Type Assertion di Go
```go
package main

import (
	"fmt"
	"sync"
)

// SafeStore mengisolasi map dengan sync.RWMutex untuk mencegah concurrent map writes
type SafeStore struct {
	mu   sync.RWMutex
	data map[string]interface{}
}

func NewSafeStore() *SafeStore {
	return &SafeStore{data: make(map[string]interface{})}
}

func (s *SafeStore) Set(key string, val interface{}) {
	s.mu.Lock()
	defer s.mu.Unlock()
	s.data[key] = val
}

// GetString melakukan pembacaan aman dan safe type assertion
func (s *SafeStore) GetString(key string) (string, error) {
	s.mu.RLock()
	val, exists := s.data[key]
	s.mu.RUnlock()

	if !exists {
		return "", fmt.Errorf("key %s tidak ditemukan", key)
	}

	// Safe type assertion: Selalu periksa nilai 'ok'
	strVal, ok := val.(string)
	if !ok {
		return "", fmt.Errorf("nilai untuk %s bukan bertipe string", key)
	}

	return strVal, nil
}
```

### C. Exponential Backoff dengan Jitter
```python
import random
import time

def retry_with_backoff_and_jitter(func, max_retries=5, base_delay=0.5, max_delay=10.0):
    attempt = 0
    while True:
        try:
            return func()
        except Exception as e:
            attempt += 1
            if attempt > max_retries:
                raise e
            
            # Hitung eksponensial backoff
            calculated_delay = min(max_delay, base_delay * (2 ** (attempt - 1)))
            # Tambahkan Full Jitter (acak antara 0 dan calculated_delay)
            sleep_duration = random.uniform(0, calculated_delay)
            
            time.sleep(sleep_duration)
```

---

## 6. Solusi dan Pencegahan

1. **Dead Letter Queue (DLQ) & Alerting:**
   - Batasi jumlah retry pesan pada message broker (misal maksimal 3–5 kali).
   - Pesan yang gagal terus-menerus harus dipindahkan ke DLQ dan memicu alarm agar tidak memblokir antrean pesan valid lainnya.
2. **At-Least-Once Delivery Mindset:**
   - Asumsikan setiap pesan pada Kafka atau RabbitMQ dapat terkirim lebih dari satu kali (*duplicate delivery*). Desain seluruh consumer agar selalu idempotent.
3. **Partition Key & Ordering:**
   - Jika urutan pesan penting (misal urutan mutasi transaksi per akun), gunakan `account_id` sebagai partition/routing key pada broker.

---

## 7. Verifikasi dan Testing

1. **Idempotency Duplicate Request Simulation:**
   - Kirim 10 request serentak dengan `Idempotency-Key` yang identik:
   ```bash
   for i in {1..10}; do
     curl -s -X POST https://api.example.com/transactions \
       -H "Idempotency-Key: test-key-123" \
       -H "Content-Type: application/json" \
       -d '{"amount": 50000}' &
   done; wait
   ```
   *Verifikasi:* Tepat 1 transaksi berhasil dibuat di basis data. 9 request lainnya mengembalikan respon yang sama atau `409 Conflict`.

2. **Go Race Detector Verification:**
   ```bash
   go test -race -v ./pkg/...
   ```
   *Verifikasi:* Output bersih, 0 warning `WARNING: DATA RACE`.

3. **Chaos Monkey / Partition Test:**
   - Simulasikan latency jaringan atau kill worker secara mendadak saat sedang memproses pesan queue.
   *Verifikasi:* Pesan diambil alih oleh worker lain tanpa ada data transaksi ganda.

---

## 8. Anti-pattern yang Harus Dihindari

- ❌ **Client Retry tanpa Backoff & Jitter:** Melakukan loop retry `while (!success) { request(); }` instan yang melumpuhkan server.
- ❌ **Asumsi FIFO pada Queue Terdistribusi:** Mengasumsikan urutan pesan selalu 100% rapi di seluruh node tanpa partition key.
- ❌ **Unchecked Type Casts:** Menulis `val.(int)` secara langsung di Go tanpa memeriksa `ok`, menyebabkan panic fatal saat runtime.
- ❌ **Shared In-Memory State Antar-Instance:** Menyimpan flag idempotensi di variabel memori lokal proses (`global_dict = {}`) pada arsitektur multi-container.
- ❌ **Ignored Poison Pill Messages:** Tidak menangani pesan rusak/malformed di consumer, menyebabkan worker crash berulang-ulang (*crash loop backoff*).
