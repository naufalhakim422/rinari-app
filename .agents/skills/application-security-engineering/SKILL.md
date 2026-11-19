---
name: application-security-engineering
description: Standar rekayasa keamanan aplikasi (AppSec), mitigasi OWASP Top 10, audit keamanan khusus Flutter & FastAPI, mitigasi kerentanan IDOR/BOLA, pengamanan kredensial & Gemini AI, secure storage token, git secret scanning, analisis statis, serta security regression testing. Wajib digunakan saat melakukan audit, perbaikan keamanan, atau review kode produksi.
---

# Application Security Engineering (AppSec)

Skill ini memberikan panduan komprehensif audit keamanan aplikasi, mitigasi kerentanan perangkat lunak (termasuk OWASP Top 10), pengamanan tumpukan teknologi modern (khususnya Flutter di sisi klien dan FastAPI di sisi backend), serta integrasi AI aman (Gemini API).

---

## 1. Tujuan & Kapan Skill Digunakan

### Tujuan
- Mengidentifikasi, mengkategorikan, dan memulihkan kerentanan keamanan pada kode aplikasi, API backend, dan aplikasi mobile sebelum masuk ke lingkungan produksi.
- Menjamin isolasi data antar-pengguna (*multi-tenant data privacy*) serta membasmi kerentanan Broken Object Level Authorization (BOLA / IDOR).
- Melindungi rahasia, kunci API, dan token sesi pengguna dari paparan kode sumber atau reverse-engineering klien.

### Kapan Digunakan
- **Audit Keamanan Pra-Rilis:** Melakukan pemindaian menyeluruh terhadap endpoint API, skema otorisasi, dan enkripsi penyimpanan lokal.
- **Deteksi Celah IDOR / BOLA:** Meninjau endpoint mutasi dan query data agar tidak ada akses data lintas akun.
- **Integrasi Layanan AI (Gemini API):** Memastikan prompt injection, pembengkakan token, dan kebocoran API key dicegah secara ketat.
- **Review Kepatuhan OWASP:** Memverifikasi kesiapan terhadap 10 risiko keamanan teratas (Injection, Broken Auth, Security Misconfiguration, dll.).

---

## 2. Alur Kerja Wajib Saat Skill AppSec Dipanggil

Ketika skill AppSec dipanggil oleh pengguna atau sistem untuk mengaudit/memperbaiki proyek, **WAJIB** mengikuti 9 tahapan berurutan berikut:

```mermaid
flowchart TD
    A["1. Mulai Audit Keamanan"] --> B["2. Klasifikasi Temuan (Critical/High/Med/Low)"]
    B --> C["3. Tampilkan Lokasi File & Bukti"]
    C --> D["4. Jelaskan Dampak & Rekomendasi"]
    D --> E["5. Susun Rencana Perbaikan"]
    E --> F{"6. STOP GATE: Tunggu Persetujuan User"}
    F -->|"Disetujui"| G["7. Terapkan Perbaikan Langsung"]
    G --> H["8. Jalankan Security Regression Tests"]
    H --> I["9. Laporkan PASS/FAIL & Status Akhir"]
```

1. **Audit Terlebih Dahulu:** Jangan langsung mengubah kode. Pindai dan analisis seluruh basis kode terkait.
2. **Kelompokkan Temuan:** Klasifikasikan temuan secara tegas ke dalam tier risiko:
   - **CRITICAL:** Celah eksekusi kode (RCE), SQL injection langsung, token backend bocor di klien, atau IDOR akses data publik.
   - **HIGH:** BOLA pada operasi mutasi, token tersimpan di plaintext, CORS wildcard dengan credentials.
   - **MEDIUM:** API documentation terekspos di produksi, missing rate limit pada AI endpoint, debug mode aktif.
   - **LOW:** Header keamanan HTTP belum lengkap, info disclosure minor pada pesan error.
3. **Tampilkan Bukti & Lokasi File:** Tuliskan jalur berkas absolut/relatif beserta baris kode bukti spesifik.
4. **Jelaskan Dampak & Rekomendasi:** Paparkan skenario eksploitasi nyata dan langkah mitigasi teknis.
5. **Susun Rencana Perbaikan:** Tampilkan rencana perubahan kode yang terarah.
6. **STOP GATE (Wajib Konfirmasi):** **Berhenti dan tunggu persetujuan eksplisit pengguna sebelum memodifikasi berkas.**
7. **Perbaiki Langsung:** Setelah disetujui, terapkan perbaikan secara presisi tanpa merusak logika bisnis.
8. **Jalankan Security Regression Tests:** Eksekusi unit/integration test keamanan untuk membuktikan kerentanan telah tertutup.
9. **Tampilkan Hasil Evaluasi:** Sajikan ringkasan PASS/FAIL dan laporkan jika masih ada temuan yang belum terselesaikan.
*Peringatan Keras: Dilarang keras menghapus atau mengubah data produksi tanpa persetujuan tertulis.*

---

## 3. Root Cause Analysis (RCA Framework)

| Kerentanan AppSec | Akar Masalah (Root Cause) | Mekanisme Pembuktian |
|---|---|---|
| **IDOR / BOLA** | Endpoint backend menerima `id` objek dari request klien dan langsung melakukan query DB tanpa memvalidasi kepemilikan (`WHERE user_id = current_user`). | User B dapat membaca atau mengubah data milik User A hanya dengan mengganti parameter `wallet_id` atau `transaction_id`. |
| **Exposed Secret in Client** | Pengembang menaruh API Key (misal Gemini API Key atau Database Secret) di dalam kode Flutter/Dart yang di-compile ke APK. | Melakukan `strings` atau dekompilasi APK (`apktool` / `jadx`) menemukan string API key secara telanjang. |
| **Token Plaintext Storage** | Menyimpan JWT token di `SharedPreferences` (Android XML) alih-alih Android Keystore / EncryptedSharedPreferences. | Membaca berkas `/data/data/<pkg>/shared_prefs/*.xml` pada perangkat rooted menemukan token autentikasi. |
| **Prompt Injection / AI Abuse** | Endpoint AI meneruskan teks mentah pengguna ke LLM tanpa batasan panjang karakter (*max length*) dan tanpa isolasi instruksi sistem. | Pengguna mengirim payload 50.000 karakter yang menghabiskan kuota token dan memicu bypass safety filter. |
| **CORS Wildcard Misconfiguration** | Menyetel `allow_origins=["*"]` di FastAPI sementara klien menggunakan cookie/auth header, membuka celah Cross-Origin Data Theft. | Request dari origin sembarang (misal `evil.com`) dapat membaca respons API sensitif. |

---

## 4. Checklist Lengkap Standar AppSec

### A. Secret Management
- [ ] Pindai seluruh kode sumber Flutter, FastAPI, berkas konfigurasi, dan riwayat Git (`git log -p`) untuk mendeteksi API key, secret, password, atau sertifikat hardcoded.
- [ ] **Pastikan secret backend tidak pernah ditanam di Flutter client.** Flutter hanya boleh memegang public client identifier atau token sesi jangka pendek.
- [ ] Pastikan berkas `.env`, kredensial lokal, dan file keystore/jks telah terdaftar di `.gitignore` dan tidak pernah masuk ke stage Git.

### B. Authentication & Authorization (Anti-IDOR/BOLA)
- [ ] Audit seluruh endpoint FastAPI: **`user_id` WAJIB diekstraksi secara eksklusif dari token JWT yang telah diverifikasi secara kriptografis.**
- [ ] **Dilarang mempercayai `user_id` dari request body, query parameter, path parameter, atau custom header klien.**
- [ ] Setiap operasi `SELECT`, `UPDATE`, dan `DELETE` harus menyertakan filter kepemilikan:
  ```python
  # BENAR:
  query = select(Transaction).where(Transaction.id == tx_id, Transaction.user_id == current_user.id)
  ```
- [ ] Buat dan sertakan automated regression test yang memverifikasi bahwa User A tidak dapat mengakses atau memanipulasi data milik User B (mengembalikan `403 Forbidden` atau `404 Not Found`).

### C. Gemini AI Security
- [ ] Validasi dan sanitasi seluruh input teks ke Gemini dengan batas ketat `max_length` (misal 500–1000 karakter).
- [ ] Terapkan **rate limiting per user_id** (misal maksimal 10 request AI per menit per akun) untuk mencegah pengurasan kuota / biaya.
- [ ] Batasi ukuran payload request AI (`client_max_body_size` dan schema validation).
- [ ] Tangani kegagalan API, timeout jaringan, dan kuota habis dengan pesan ramah tanpa membocorkan stack trace internal.
- [ ] **Gemini API Key wajib disimpan di backend environment variable, DILARANG KERAS diekspos ke aplikasi Flutter.**

### D. FastAPI Production Security
- [ ] `CORSMiddleware` wajib menggunakan daftar allowlist origin eksplisit (domain web/admin resmi).
- [ ] Parameter `debug=False` pada inisialisasi FastAPI di lingkungan produksi.
- [ ] Nonaktifkan dokumentasi otomatis (`docs_url=None`, `redoc_url=None`, `openapi_url=None`) pada mode produksi jika tidak diperlukan oleh publik.
- [ ] Tegakkan protokol HTTPS murni dan konfigurasi SSL/TLS kuat (HSTS enabled).

### E. Flutter Security
- [ ] Gunakan pustaka **`flutter_secure_storage`** (berbasis Android Keystore dan iOS Keychain) untuk menyimpan token autentikasi (Access & Refresh Token).
- [ ] **Dilarang menyimpan token di `SharedPreferences`** atau penyimpanan plaintext lokal.
- [ ] Implementasikan alur token lifecycle lengkap: verifikasi masa kedaluwarsa (*expiration*), rotasi token otomatis (*refresh flow*), dan pembersihan total storage saat logout.
- [ ] Jangan pernah mencetak kredensial, token, atau data pribadi pengguna ke console log (`print` / `debugPrint`) di production build.

### F. Security Verification
- [ ] Jalankan pemindaian rahasia (*secret scanning*) dengan tool seperti `gitleaks`.
- [ ] Jalankan audit kerentanan dependensi: `pip-audit` (Python) dan `flutter pub outdated` (Flutter).
- [ ] Jalankan analisis statis: `ruff` / `bandit` (Python) dan `flutter analyze` (Flutter).
- [ ] Jalankan suite security regression tests sebelum klaim kesiapan produksi.

---

## 5. Contoh Implementasi

### A. FastAPI: Eliminasi IDOR/BOLA & Isolasi Kepemilikan Data
```python
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
from sqlalchemy.orm import Session

router = APIRouter(prefix="/api/v1/wallets", tags=["Wallets"])

# Model request tidak memuat user_id
class WalletUpdateRequest(BaseModel):
    name: str = Field(min_length=1, max_length=50)

@router.patch("/{wallet_id}")
def update_wallet(
    wallet_id: str,
    payload: WalletUpdateRequest,
    db: Session = Depends(get_db_session),
    # user_id DIEKSTRAKSI DARI TOKEN RESMI, BUKAN INPUT USER
    current_user: User = Depends(get_authenticated_current_user),
):
    # Validasi kepemilikan data: wallet_id DAN user_id harus cocok
    wallet = db.query(Wallet).filter(
        Wallet.id == wallet_id,
        Wallet.user_id == current_user.id,
        Wallet.is_deleted == False
    ).first()

    if not wallet:
        # Gunakan 404 agar penyerang tidak dapat menebak eksistensi ID milik user lain
        raise HTTPException(
            status_code=status.HTTP_404_NOT_FOUND,
            detail="Dompet tidak ditemukan atau Anda tidak memiliki akses"
        )

    wallet.name = payload.name
    db.commit()
    db.refresh(wallet)
    return wallet
```

### B. FastAPI: Proteksi Endpoint Gemini AI (Rate Limit & Input Validation)
```python
from fastapi import APIRouter, Depends, HTTPException, status
from pydantic import BaseModel, Field
import os

router = APIRouter(prefix="/api/v1/ai", tags=["AI Integration"])

# KUNCI HANYA ADA DI BACKEND ENV
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY")

class AICaptureRequest(BaseModel):
    # Batasi panjang karakter untuk mencegah token exhaustion
    raw_text: str = Field(min_length=3, max_length=500, description="Input teks transaksi")

@router.post("/parse")
def parse_financial_record_with_ai(
    req: AICaptureRequest,
    current_user: User = Depends(get_authenticated_current_user),
    _rate_limit: None = Depends(enforce_user_rate_limit(max_per_minute=10))
):
    if not GEMINI_API_KEY:
        raise HTTPException(
            status_code=status.HTTP_503_SERVICE_UNAVAILABLE,
            detail="Fitur AI sedang tidak tersedia."
        )
    
    # Panggil Gemini API dengan timeout ketat (misal 5 detik)
    result = call_gemini_service_safe(api_key=GEMINI_API_KEY, prompt=req.raw_text, timeout=5.0)
    return result
```

### C. Flutter: Penyimpanan Token Aman dengan `flutter_secure_storage`
```dart
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class SecureTokenStorage {
  // Konfigurasi enkripsi native Android Keystore
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
      resetOnError: true,
    ),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock,
    ),
  );

  static const _accessTokenKey = 'rinari_access_token';
  static const _refreshTokenKey = 'rinari_refresh_token';

  // Simpan token terenkripsi
  static Future<void> saveTokens({required String accessToken, required String refreshToken}) async {
    await _storage.write(key: _accessTokenKey, value: accessToken);
    await _storage.write(key: _refreshTokenKey, value: refreshToken);
  }

  // Ambil access token
  static Future<String?> getAccessToken() async {
    return await _storage.read(key: _accessTokenKey);
  }

  // Hapus bersih seluruh kredensial saat logout
  static Future<void> clearAuthData() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
  }
}
```

---

## 6. Solusi dan Pencegahan

1. **Prinsip Fail-Safe Defaults:**
   - Secara default, seluruh rute API harus menolak request kecuali jika rute tersebut secara eksplisit dinyatakan sebagai rute publik (misal `/login`, `/register`).
2. **Pencegahan Data Tampering:**
   - Gunakan UUID v4 atau nanoid untuk primary key data publik alih-alih auto-incrementing integer sequence, sehingga menyulitkan serangan *enumeration / crawling*.
3. **Pembersihan Log Produksi:**
   - Terapkan log filter / masking pada middleware untuk otomatis menyensor field: `password`, `token`, `secret`, `credit_card`.

---

## 7. Verifikasi & Security Regression Testing

Setiap perbaikan celah keamanan wajib dibuktikan dengan pengujian regresi keamanan otomatis:

```python
# test_security_idor_regression.py
def test_user_cannot_access_other_users_wallet(client, user_a_token, user_b_wallet):
    """
    Regression Test IDOR/BOLA:
    Memastikan User A yang sah tidak dapat mengakses Wallet milik User B.
    """
    headers = {"Authorization": f"Bearer {user_a_token}"}
    response = client.get(f"/api/v1/wallets/{user_b_wallet.id}", headers=headers)
    
    # Harus 404 (Not Found) atau 403 (Forbidden)
    assert response.status_code in [403, 404], f"Potensi IDOR! Respon: {response.status_code}"
```

---

## 8. Anti-pattern yang Harus Dihindari

- ❌ **Menerima `user_id` dari Payload Klien:** Menulis endpoint `@app.post('/transfer')` yang menerima `user_id` dari JSON body.
- ❌ **Menanam API Key Privat di Aplikasi Mobile:** Menyimpan `const geminiApiKey = 'AIzaSy...'` di file Dart client.
- ❌ **Menggunakan SharedPreferences untuk Token:** Menyimpan auth token di SharedPreferences Android yang tidak terenkripsi.
- ❌ **Menonaktifkan CORS di Produksi:** Menulis `allow_origins=['*']` dengan `allow_credentials=True` demi jalan pintas frontend.
- ❌ **Mengubah Kode Produksi Tanpa Audit & Persetujuan:** Melakukan refactoring atau patch keamanan langsung di live environment tanpa stop gate audit dan pengujian regresi.
