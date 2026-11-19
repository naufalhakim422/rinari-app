---
name: devops-infrastructure
description: Standar rekayasa infrastruktur, containerization Docker, orkestrasi Kubernetes, pipeline CI/CD, load balancing, reverse proxy, caching edge/layer, konfigurasi SSL/TLS, health checks (liveness/readiness), strategi deployment tanpa downtime (blue-green, canary, rolling), serta prosedur rollback otomatis.
---

# DevOps & Infrastructure Engineering

Skill ini menyediakan metodologi operasional, deployment, dan otomatisasi infrastruktur cloud-native untuk menjamin ketersediaan tinggi (*high availability*), proses rilis yang aman, dan pemulihan cepat saat terjadi insiden.

---

## 1. Tujuan & Kapan Skill Digunakan

### Tujuan
- Mengotomatiskan siklus pengujian, build, dan deployment perangkat lunak melalui pipeline CI/CD yang teruji.
- Mengelola container dan resource komputasi secara efisien dengan isolasi aman, konfigurasi terpusat (*12-Factor App*), dan health check yang akurat.
- Meminimalkan atau meniadakan downtime produksi melalui strategi rilis mutakhir dan mekanisme rollback otomatis.

### Kapan Digunakan
- **Perancangan Pipeline CI/CD:** Membuat atau mengoptimasi GitHub Actions, GitLab CI, atau ArgoCD untuk linting, testing, dan rilis artefak (APK/Docker).
- **Audit Container Docker:** Mengurangi ukuran image (*multi-stage build*), memindai celah keamanan image (*Trivy*), dan menjalankan container non-root.
- **Konfigurasi Kubernetes / Cluster:** Menyetel resource requests/limits, Horizontal Pod Autoscaler (HPA), serta liveness dan readiness probes.
- **Deployment & Rollback:** Mengatur rolling update, canary deployment, atau memicu rollback instan saat error rate melonjak pasca-rilis.
- **Troubleshooting Jaringan & SSL:** Masalah sertifikat TLS kedaluwarsa, load balancer 502/503, atau caching headers yang keliru.

---

## 2. Langkah Diagnosis Infrastruktur & CI/CD

Gunakan alur diagnostik berikut untuk mengisolasi kegagalan infrastruktur atau pipeline:

```mermaid
flowchart TD
    A["Kegagalan Infrastruktur / CI/CD"] --> B{"Lingkup Masalah"}
    B -->|"Pipeline CI/CD Gagal"| C["Audit Step Log, Cache & Runner Environment"]
    B -->|"Container Crash / OOMKilled"| D["Cek Exit Code 137, Limits & Memory Profiler"]
    B -->|"Traffic / 502 Bad Gateway"| E["Periksa Health Check, Readiness & Ingress"]
    C --> F["Validasi Dependency SHA, Secrets & Lint"]
    D --> G["Sesuaikan Resource Requests/Limits & Cgroup"]
    E --> H["Uji Endpoint Probes & Endpoint Slices"]
```

### Langkah Diagnostik:
1. **Inspeksi Container Lifecycle & Exit Codes:**
   - Exit Code `137`: Container dimatikan oleh Linux OOM Killer (`OOMKilled`). Periksa grafik memori.
   - Exit Code `1`: Kesalahan aplikasi / unhandled runtime exception.
   - Exit Code `143`: Container menerima sinyal SIGTERM wajar (graceful shutdown).
2. **Evaluasi Kubernetes Probes & Events:**
   ```bash
   kubectl describe pod <pod-name> -n <namespace>
   kubectl get events --sort-by='.metadata.creationTimestamp' -n <namespace>
   ```
   - Cari event `Unhealthy Readiness probe failed` atau `Back-off restarting failed container`.
3. **Pemeriksaan Health Checks & Load Balancer Upstream:**
   - Pastikan endpoint health check (`/healthz` atau `/readyz`) mengembalikan `200 OK` dalam batas timeout (misal $< 2\text{ detik}$).
   - Bedakan *Liveness Probe* (apakah proses masih hidup?) dari *Readiness Probe* (apakah siap menerima traffic?).
4. **Audit Validitas Sertifikat SSL/TLS:**
   ```bash
   openssl s_client -connect api.example.com:443 -servername api.example.com
   ```
   - Periksa tanggal kedaluwarsa, chain of trust, dan dukungan protokol (hanya TLSv1.2 & TLSv1.3).

---

## 3. Root Cause Analysis (RCA Framework)

| Masalah Utama | Akar Masalah (Root Cause) | Mekanisme Pembuktian |
|---|---|---|
| **OOMKilled Pod (Exit Code 137)** | Aplikasi melebihi batas `resources.limits.memory` karena kebocoran memori atau alokasi buffer tak terduga. | `kubectl get pod <pod>` menampilkan status `OOMKilled: true` dengan `Last State: Terminated`. |
| **502 Bad Gateway saat Rolling Update** | Pod lama langsung dimatikan sebelum load balancer memperbarui routing, atau pod baru menerima traffic sebelum inisialisasi framework selesai. | `ReadinessProbe` tidak dikonfigurasi, atau aplikasi tidak menangani sinyal `SIGTERM` dengan graceful shutdown. |
| **CI/CD Build Runner Hang / Timeout** | Pipeline menunggu input interaktif (prompt password/UAC), atau lockfile tidak sinkron dengan repository package. | Log runner berhenti di step tertentu selama 6+ jam hingga batas timeout sistem tercapai. |
| **Flapping / CrashLoopBackOff** | Container gagal terhubung ke database atau secret environment variable wajib (`DATABASE_URL`) tidak tersedia saat startup. | Log container menampilkan `KeyError: 'DATABASE_URL'` sesaat sebelum crash. |
| **Stale Cache / Cache Poisoning** | Header `Cache-Control` pada reverse proxy atau CDN salah menyetel konten dinamis menjadi `public, max-age=86400`. | Pengguna A menerima data pribadi Pengguna B dari CDN cache hit (`X-Cache: HIT`). |

---

## 4. Best Practices DevOps & Infrastruktur

1. **Docker Multi-Stage Builds & Non-Root Execution:**
   - Gunakan multi-stage builds untuk memisahkan compiler/SDK dari runtime final demi meminimalkan ukuran image dan attack surface.
   - Jangan pernah menjalankan container sebagai `root`. Buat dan gunakan user non-privileged (`USER appuser`).
2. **Karakteristik 12-Factor App:**
   - Simpan konfigurasi di environment variables, bukan di hardcoded file.
   - Buat aplikasi *stateless* dan bagikan state ke backing services (Redis/Database).
3. **Pemisahan Liveness vs Readiness Probes:**
   - **Liveness Probe:** Uji internal ringan (apakah thread utama masih responsif?). Jika gagal $\rightarrow$ Restart container.
   - **Readiness Probe:** Uji kesiapan dependensi (apakah koneksi DB dan pool siap?). Jika gagal $\rightarrow$ Cabut pod dari traffic load balancer, jangan di-restart.
4. **Strategi Zero-Downtime Deployment & Graceful Shutdown:**
   - Tangkap sinyal `SIGTERM`, tolak koneksi baru, selesaikan request yang sedang berjalan (grace period 15–30 detik), lalu terminate.
   - Konfigurasi `preStop` hook di Kubernetes untuk memberi jeda propagation ke Ingress controller.
5. **Kebijakan Rollback Otomatis:**
   - Integrasikan metrik error rate (misal 5xx $> 1\%$) atau latency spike ($P99 > 2\text{s}$) pada pipeline deployment. Jika terpicu dalam 5 menit pertama, jalankan `rollout undo` secara otomatis.

---

## 5. Contoh Implementasi

### A. Production Multi-Stage Dockerfile (FastAPI / Python)
```dockerfile
# Build Stage
FROM python:3.12-slim AS builder

WORKDIR /app
RUN apt-get update && apt-get install -y --no-install-recommends gcc libpq-dev && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir --prefix=/install -r requirements.txt

# Final Runtime Stage
FROM python:3.12-slim

WORKDIR /app

# Buat grup dan user non-root
RUN groupadd -g 1001 appgroup && \
    useradd -u 1001 -g appgroup -s /bin/false appuser && \
    apt-get update && apt-get install -y --no-install-recommends libpq5 curl && \
    rm -rf /var/lib/apt/lists/*

# Salin dependensi dari builder
COPY --from=builder /install /usr/local
COPY --chown=appuser:appgroup ./app /app/app

USER appuser

EXPOSE 8000

# Health check native container
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD curl -f http://localhost:8000/healthz || exit 1

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "2", "--timeout-graceful-shutdown", "20"]
```

### B. Kubernetes Deployment dengan Probes & Graceful Shutdown
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: rinari-api
  namespace: production
  labels:
    app: rinari-api
spec:
  replicas: 3
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 0
  selector:
    matchLabels:
      app: rinari-api
  template:
    metadata:
      labels:
        app: rinari-api
    spec:
      containers:
      - name: api
        image: ghcr.io/naufalhakim422/rinari-api:v1.4.2
        imagePullPolicy: IfNotPresent
        resources:
          requests:
            cpu: "250m"
            memory: "256Mi"
          limits:
            cpu: "1000m"
            memory: "512Mi"
        lifecycle:
          preStop:
            exec:
              command: ["/bin/sh", "-c", "sleep 10"]
        livenessProbe:
          httpGet:
            path: /healthz
            port: 8000
          initialDelaySeconds: 15
          periodSeconds: 10
          timeoutSeconds: 2
          failureThreshold: 3
        readinessProbe:
          httpGet:
            path: /readyz
            port: 8000
          initialDelaySeconds: 5
          periodSeconds: 5
          timeoutSeconds: 2
          failureThreshold: 2
```

---

## 6. Solusi dan Pencegahan

1. **Immutable Infrastructure & Pinning Versi:**
   - Selalu sematkan tag versi SHA atau rilis spesifik (`python:3.12.3-slim`, bukan `python:latest`).
   - Hindari mutable tags pada base image dan library pihak ketiga untuk memastikan build bersifat *deterministic* dan *reproducible*.
2. **Penanganan Graceful Shutdown di Kode Aplikasi:**
   - Tangkap `SIGINT` dan `SIGTERM` pada framework aplikasi untuk menutup koneksi database pool secara rapi sebelum proses exit.
3. **Automated Rollback Hook:**
   - Konfigurasikan skrip deployment untuk memvalidasi status rilis:
   ```bash
   kubectl rollout status deployment/rinari-api -n production --timeout=180s || \
   (echo "Deployment timeout! Rolling back..." && kubectl rollout undo deployment/rinari-api -n production)
   ```

---

## 7. Verifikasi dan Testing

1. **Uji Zero-Downtime saat Rolling Update:**
   - Jalankan load test konstan saat deployment sedang berlangsung:
   ```bash
   hey -z 60s -q 20 -c 5 https://api.example.com/healthz
   ```
   *Kriteria Lulus:* 0 error (`Status 200: 100%`), tidak ada lonjakan error 502/503 saat pod lama dimatikan dan pod baru aktif.

2. **Verifikasi Keamanan Image Container:**
   ```bash
   trivy image --severity HIGH,CRITICAL ghcr.io/org/repo:tag
   ```
   *Kriteria Lulus:* 0 celah keamanan kritis (*zero critical vulnerabilities*).

3. **Verifikasi Non-Root Container Execution:**
   ```bash
   docker run --rm <image-name> id
   ```
   *Kriteria Lulus:* UID $\ne 0$ (bukan `uid=0(root)`).

---

## 8. Anti-pattern yang Harus Dihindari

- ❌ **Menjalankan Container sebagai Root:** Memberikan hak akses root di container yang dapat dieksploitasi untuk *container breakout* ke mesin host.
- ❌ **Tag `:latest` di Lingkungan Produksi:** Menggunakan `:latest` yang memicu inkonsistensi versi antar-pod saat terjadi restart atau scaling.
- ❌ **Hardcoded Secrets di Dockerfile / Image:** Menuliskan password basis data atau secret key di layer Dockerfile yang dapat terbaca melalui `docker history`.
- ❌ **Readiness Probe Identik dengan Liveness Probe:** Menjadikan liveness probe bergantung pada konektivitas database eksternal; jika database down sesaat, seluruh container cluster akan di-restart massal secara sia-sia.
- ❌ **Deployment Tanpa Resource Limits:** Membiarkan container tanpa batas `limits.memory`, berisiko memakan seluruh RAM mesin host dan memicu kernel panic pada host.
