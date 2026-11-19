---
name: security-engineering
description: Standar rekayasa keamanan perangkat lunak dan infrastruktur, mitigasi serangan DDoS (L3/L4/L7), pencegahan SQL injection, manajemen rahasia (secret management & rotation), arsitektur autentikasi & otorisasi RBAC/ABAC, konfigurasi aman (security hardening), dan audit kerentanan dependensi rantai pasok (supply chain security).
---

# Security Engineering

Skill ini menetapkan prinsip keamanan komprehensif untuk melindungi aplikasi backend, infrastruktur jaringan, dan data sensitif dari eksploitasi eksternal, kebocoran kredensial, serta serangan terdistribusi.

---

## 1. Tujuan & Kapan Skill Digunakan

### Tujuan
- Menerapkan prinsip *Defense in Depth* dan *Least Privilege* di seluruh lapisan arsitektur (jaringan, sistem operasi, aplikasi, dan basis data).
- Mencegah kebocoran rahasia (*secret leakage*) ke repositori kode atau log aplikasi.
- Memastikan sistem kebal terhadap eksploitasi umum seperti SQL Injection, broken access control, dan serangan kelebihan beban (DDoS).

### Kapan Digunakan
- **Perancangan Sistem Autentikasi & Otorisasi:** Menerapkan RBAC (*Role-Based Access Control*) atau ABAC (*Attribute-Based Access Control*) dengan token kriptografis aman.
- **Mitigasi Serangan DDoS & Abuse:** Menghadapi lonjakan request botnet, brute force login, atau serangan HTTP Flood layer 7.
- **Audit Rahasia & Vault Integration:** Mengintegrasikan HashiCorp Vault, AWS Secrets Manager, atau SOPS untuk rotasi kunci otomatis.
- **Audit Dependensi Pihak Ketiga:** Memindai CVE (*Common Vulnerabilities and Exposures*) pada dependensi library software.
- **Hardening Server & Container:** Menerapkan security headers, mematikan port/fitur tidak aman, dan menegakkan TLS 1.3.

---

## 2. Langkah Diagnosis Keamanan

Gunakan kerangka diagnostik berikut saat mendeteksi indikasi serangan atau celah keamanan:

```mermaid
flowchart TD
    A["Deteksi Insiden / Temuan Keamanan"] --> B{"Kategori Ancaman"}
    B -->|"Traffic Spike / Service Down"| C["Analisis DDoS L4/L7 & Web Application Firewall"]
    B -->|"Data Breach / Unauthorized Data"| D["Audit Query Logs & Access Control Matrix"]
    B -->|"Kredensial Bocor"| E["Investigasi Commit History, CI Logs & Env Vars"]
    C --> F["Periksa Pola User-Agent, IP Source & SYN Flood"]
    D --> G["Cek Parameterized Query & RBAC Enforcement"]
    E --> H["Cabut (Revoke), Rotasi Kunci & Jalankan Secret Scan"]
```

### Langkah Diagnostik:
1. **Analisis Pola Serangan DDoS (Layer 4 vs Layer 7):**
   - Layer 4 (SYN Flood, UDP Reflection): Amati bandwidth jaringan interface, dropped packets, dan conntrack table saturation: `netstat -s`, `ss -t state syn-recv`.
   - Layer 7 (HTTP GET/POST Flood): Analisis distribusi User-Agent, request path seragam, dan lonjakan request per IP di access log.
2. **Audit SQL Query Injection Path:**
   - Periksa apakah parameter input pengguna langsung dimasukkan ke dalam konstruksi query:
     ```python
     # Vulnerable pattern check
     cursor.execute(f"SELECT * FROM users WHERE username = '{user_input}'")
     ```
3. **Pemeriksaan Secret Leakage:**
   - Pindai git commit history dan stash menggunakan tool deteksi pola entropy tinggi:
     ```bash
     trufflehog git file://. --since-commit HEAD~50
     gitleaks detect --verbose
     ```
4. **Verifikasi Hak Akses & Session Hijacking:**
   - Periksa apakah manipulasi parameter ID (`/api/users/123` $\rightarrow$ `/api/users/124`) mengizinkan pembacaan data tanpa validasi kepemilikan sesi.

---

## 3. Root Cause Analysis (RCA Framework)

| Masalah Utama | Akar Masalah (Root Cause) | Mekanisme Pembuktian |
|---|---|---|
| **SQL Injection Vulnerability** | Penggunaan string concatenation atau format string dinamis dalam eksekusi SQL tanpa prepared statement. | Input `' OR 1=1 --` menghasilkan bypass autentikasi atau data dump tak terotorisasi. |
| **DDoS Outage (L7 HTTP Flood)** | Ketiadaan Web Application Firewall (WAF), rate limiting per-klien, atau *challenge* (Cloudflare Turnstile/CAPTCHA) pada endpoint mahal (misal pencarian kompleks atau login). | Lonjakan CPU 100% pada upstream dengan ribuan request per detik menuju satu URL spesifik dari berbagai IP botnet. |
| **Leaked Database Credentials** | Pengembang menyimpan file `.env` ke dalam Git atau mencetak variabel konfigurasi sensitif ke stdout log build CI/CD. | Kredensial ditemukan dalam `git log -p` atau riwayat commit lama. |
| **Privilege Escalation** | Endpoint otorisasi hanya memvalidasi keberadaan token, tetapi tidak memverifikasi izin spesifik (*permission scope / role claim*) terhadap aksi yang diminta. | Akun berstatus `user` biasa dapat memanggil endpoint `/api/admin/system-config`. |
| **Vulnerable Third-Party Package** | Menggunakan library open-source yang memiliki CVE kritis tanpa pinning versi dan scanning otomatis di pipeline. | Scanner dependensi (`pip-audit`, `npm audit`, `trivy`) melaporkan CVE berstatus Critical/High dengan eksploitasi aktif (*RCE / Prototype Pollution*). |

---

## 4. Best Practices Rekayasa Keamanan

1. **Pencegahan Mutlak SQL Injection:**
   - Gunakan selalu **Prepared Statements** atau ORM terpercaya.
   - Jangan pernah menyusun perintah DDL/DML secara dinamis dengan input mentah.
2. **Arsitektur Secret Management Terpusat:**
   - **Zero Secrets in Git:** Tambahkan `.env`, `*.pem`, `*.key`, `service-account.json` ke `.gitignore` sejak commit inisial.
   - Gunakan KMS (Key Management Service) atau Secret Manager di lingkungan cloud; inject rahasia langsung ke memori proses container saat runtime.
3. **Defense-in-Depth Mitigasi DDoS:**
   - **Layer Edge/CDN:** Manfaatkan CDN/WAF (misal Cloudflare, AWS CloudFront + WAF) untuk menyerap serangan volumetrik L3/L4 dan menyaring bad bots.
   - **Layer Origin:** Konfigurasi rate limiting agresif pada reverse proxy lokal untuk endpoint login, register, dan public search.
4. **Prinsip Least Privilege & RBAC:**
   - Terapkan otorisasi berbasis klaim yang terverifikasi secara kriptografis pada setiap handler.
   - Basis data aplikasi harus terhubung menggunakan akun pengguna dengan izin terbatas (misal dilarang `DROP TABLE` atau `SUPERUSER`).
5. **Security Headers Wajib:**
   - Tegakkan header HTTP protektif:
     ```http
     Strict-Transport-Security: max-age=63072000; includeSubDomains; preload
     X-Content-Type-Options: nosniff
     X-Frame-Options: DENY
     Content-Security-Policy: default-src 'self'
     ```

---

## 5. Contoh Implementasi

### A. RBAC & Claim-Based Authorization Middleware (FastAPI / Python)
```python
from fastapi import FastAPI, Depends, HTTPException, status
from fastapi.security import HTTPBearer, HTTPAuthorizationCredentials
import jwt
from enum import Enum

class Role(str, Enum):
    ADMIN = "admin"
    EDITOR = "editor"
    VIEWER = "viewer"

security = HTTPBearer()
SECRET_KEY = "CHANGE_IN_PRODUCTION_FROM_ENV"  # Wajib dari os.getenv

def get_current_user_claims(credentials: HTTPAuthorizationCredentials = Depends(security)) -> dict:
    try:
        payload = jwt.decode(credentials.credentials, SECRET_KEY, algorithms=["HS256"])
        return payload
    except jwt.PyJWTError:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Token autentikasi tidak valid atau sudah kedaluwarsa"
        )

# Dependency Factory untuk role enforcement
def require_role(required_role: Role):
    def role_checker(claims: dict = Depends(get_current_user_claims)):
        user_roles = claims.get("roles", [])
        if required_role.value not in user_roles:
            raise HTTPException(
                status_code=status.HTTP_403_FORBIDDEN,
                detail=f"Izin ditolak: Memerlukan role {required_role.value}"
            )
        return claims
    return role_checker
```

### B. Anti-SQL Injection Menggunakan Parameterized Query (Python Raw DB-API)
```python
import psycopg2

def get_wallet_by_id_safe(conn, wallet_id: str, user_id: str):
    # AMAN: Menggunakan bind variables %s, bukan string formatting
    query = """
        SELECT id, name, balance, currency 
        FROM wallets 
        WHERE id = %s AND user_id = %s AND is_deleted = FALSE;
    """
    with conn.cursor() as cursor:
        cursor.execute(query, (wallet_id, user_id))
        return cursor.fetchone()
```

---

## 6. Solusi dan Pencegahan

1. **Prosedur Darurat Kebocoran Kredensial (Secret Revocation):**
   - Segera cabut kredensial yang bocor di provider pusat.
   - Buat kunci/token baru dan inject ulang ke aplikasi.
   - Periksa access log cloud provider untuk mendeteksi apakah kunci sempat disalahgunakan oleh pihak ketiga.
2. **Automated Secret Scanning di Pre-Commit & CI:**
   - Pasang `pre-commit` hook dengan `gitleaks` agar developer tidak dapat melakukan commit jika terdapat secret terdeteksi.
3. **Automated Dependency Vulnerability Scanning:**
   - Jalankan pemindaian otomatis di CI/CD:
     ```bash
     pip-audit --strict
     npm audit --audit-level=high
     ```

---

## 7. Verifikasi dan Testing

1. **Pengujian Penetrasi SQL Injection Otomatis:**
   ```bash
   sqlmap -u "https://api.example.com/api/v1/wallets?id=1" --batch --risk=1 --level=1
   ```
   *Kriteria Lulus:* 0 vulnerability terdeteksi, parameter ditangani dengan aman.

2. **Automated Secret Scan Verification:**
   ```bash
   gitleaks detect --source=. --verbose
   ```
   *Kriteria Lulus:* `No leaks found`.

3. **Verifikasi Enforce RBAC:**
   - Lakukan request ke endpoint admin menggunakan token milik user biasa.
   *Kriteria Lulus:* Server wajib mengembalikan `HTTP 403 Forbidden`.

---

## 8. Anti-pattern yang Harus Dihindari

- ❌ **Hardcoded Kredensial:** Menulis secret key, password database, atau API key di source code aplikasi.
- ❌ **Client-Side Authorization:** Mengandalkan UI klien (misal menyembunyikan tombol 'Hapus') tanpa verifikasi izin di endpoint backend.
- ❌ **Query SQL Dinamis Mentah:** Menggunakan string format `f"WHERE id = {user_input}"` pada database handler.
- ❌ **Penyimpanan Token Plaintext:** Menyimpan token autentikasi di SharedPreferences atau localStorage tanpa enkripsi native.
- ❌ **Mengabaikan Peringatan Dependency CVE:** Membiarkan paket dengan celah keamanan kritis berbulan-bulan tanpa patch atau upgrade versi.
