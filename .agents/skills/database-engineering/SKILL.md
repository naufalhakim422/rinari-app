---
name: database-engineering
description: Panduan rekayasa dan optimasi basis data relasional dan NoSQL, penanganan N+1 query, optimasi indeks, fragmentasi indeks, connection pooling, pencegahan kebocoran koneksi (connection leak), mitigasi database deadlock/deadlock storm, pencegahan SQL injection, perancangan seeder data, dan query tuning tingkat lanjut.
---

# Database Engineering

Skill ini menyediakan standar teknis dalam perancangan skema, optimasi query, manajemen connection pool, indexing, dan mitigasi concurrency lock/deadlock pada sistem basis data produksi.

---

## 1. Tujuan & Kapan Skill Digunakan

### Tujuan
- Memastikan performa eksekusi query tetap optimal dan stabil seiring pertumbuhan volume data (*high throughput, low latency*).
- Menghindari pemborosan resource CPU, RAM basis data, dan kehabisan connection pool (*connection starvation*).
- Mencegah deadlock dan kebuntuan transaksi pada sistem dengan tingkat konkurensi tinggi.

### Kapan Digunakan
- **Optimasi Latensi API:** Query lambat (*slow queries*) yang menyebabkan degradasi performa endpoint backend.
- **Deteksi N+1 Query:** Framework ORM secara tidak sengaja mengeksekusi puluhan atau ratusan subquery dalam loop.
- **Investigasi Connection Leaks:** Basis data mencapai batas maksimum koneksi (`Too many connections` atau `Connection pool exhausted`).
- **Penanganan Deadlock & Lock Contention:** Terjadi kegagalan transaksi berantai (*deadlock storm*) pada transaksi finansial, inventory, atau booking.
- **Audit Indeks & Pemeliharaan:** Analisis missing index, unindexed foreign keys, dan fragmentasi b-tree index.

---

## 2. Langkah Diagnosis Masalah Basis Data

Jalankan alur diagnosis sistematis berikut saat menganalisis performa atau kegagalan database:

```mermaid
flowchart TD
    A["Deteksi Masalah Database"] --> B{"Tipe Masalah"}
    B -->|"Slow Query / High CPU"| C["Analisis EXPLAIN ANALYZE & Slow Query Log"]
    B -->|"Pool Exhaustion / Timeout"| D["Cek Active vs Idle Connections & Leaks"]
    B -->|"Transaction Rollback / Hang"| E["Inspeksi Lock Graph & Deadlock Log"]
    C --> F["Evaluasi Seq Scan, Index Usage & Cardinality"]
    D --> G["Audit Session Scope & Connection Close"]
    E --> H["Analisis Urutan Akuisisi Kunci (Lock Ordering)"]
```

### Langkah Diagnostik:
1. **Periksa Slow Query Log & Metrics:**
   - PostgreSQL: Periksa `pg_stat_statements` untuk query dengan rata-rata atau total waktu eksekusi tertinggi.
   - MySQL: Analisis `slow_query_log` dengan tool seperti `pt-query-digest`.
2. **Jalankan `EXPLAIN (ANALYZE, BUFFERS)`:**
   - Periksa operasi scan: apakah terjadi `Sequential Scan` pada tabel jutaan baris alih-alih `Index Scan` atau `Index Only Scan`?
   - Periksa perkiraan vs aktual baris (*cost estimation vs actual rows*). Jika selisih besar, statistik tabel usang.
3. **Audit Status Connection Pool:**
   - PostgreSQL: Query `pg_stat_activity` dengan filter `state = 'idle in transaction'` atau `state = 'active'`.
   - MySQL: Periksa `SHOW PROCESSLIST` dan nilai `Threads_connected` vs `max_connections`.
4. **Deteksi Deadlock:**
   - PostgreSQL: Amati log `deadlock detected` atau periksa `pg_locks`.
   - MySQL: Jalankan `SHOW ENGINE INNODB STATUS\G` dan baca bagian `LATEST DETECTED DEADLOCK`.

---

## 3. Root Cause Analysis (RCA Framework)

| Masalah Utama | Akar Masalah (Root Cause) | Mekanisme Pembuktian |
|---|---|---|
| **N+1 Query Problem** | ORM melakukan *lazy loading* relasi anak dalam loop iterasi data induk (1 query induk + $N$ query anak). | Jumlah log query melonjak proporsional dengan jumlah data ($1 + N$). Periksa query profiler ORM. |
| **Missing / Ineffective Index** | Tidak ada index pada kolom `WHERE`, `JOIN`, atau `ORDER BY`, atau menggunakan fungsi pada kolom berindeks (misal `LOWER(email)` tanpa functional index). | `EXPLAIN` menampilkan `Seq Scan` dan `Filter` membuang sebagian besar baris. |
| **Connection Leak** | Aplikasi membuka koneksi atau sesi transaksi tetapi tidak menutupnya di blok `finally` / context manager ketika terjadi error. | Jumlah `idle in transaction` meningkat terus menerus hingga mencapai limit `max_connections`. |
| **Deadlock Storm** | Dua atau lebih transaksi konkuren memperbarui resource/baris yang sama dengan urutan yang berbeda (misal Tx A: Row 1 lalu Row 2; Tx B: Row 2 lalu Row 1). | Log database mencatat siklus tunggu lock (`Process X waits for lock on item Y held by process Z`). |
| **Index Fragmentation** | Operasi `DELETE` dan `UPDATE` masif menyebabkan *page split* dan bloat pada struktur B-Tree, mengurangi kepadatan data per disk page. | Periksa rasio bloat menggunakan extension `pgstattuple` (Postgres) atau `ANALYZE TABLE` (MySQL). |

---

## 4. Best Practices Rekayasa Basis Data

1. **Eager Loading untuk Mencegah N+1:**
   - Selalu gunakan `joinedload`, `selectinload` (SQLAlchemy), `includes` (Prisma/TypeORM/Rails), atau `prefetch_related` (Django) ketika membaca relasi.
2. **Kompilasi Indeks Selektif:**
   - Buat indeks komposit (*composite index*) dengan memperhatikan urutan selektivitas: Kolom dengan kesamaan (*equality*) di depan, diikuti rentang (*range*).
   - Indeks foreign key untuk menghindari full table lock saat cascade update/delete.
3. **Manajemen Connection Pool yang Tepat:**
   - Tentukan ukuran pool berdasarkan formula hardware:  
     $$\text{Pool Size} \le (\text{CPU Cores} \times 2) + \text{Disk Spindle / IO Factor}$$
   - Atur `max_idle_time`, `connect_timeout` (2–5 detik), dan `statement_timeout` (misal 10–30 detik) agar koneksi macet otomatis dilepas.
4. **Pencegahan Deadlock dengan Deterministic Lock Ordering:**
   - Seluruh transaksi yang menyentuh multi-tabel atau multi-baris wajib memperbarui baris dalam urutan kunci primer yang terurut (`ORDER BY id ASC`).
   - Gunakan `SELECT ... FOR UPDATE` secara hati-hati dengan timeout pendek (`NOWAIT` atau `SKIP LOCKED`).
5. **Parametrized Queries (Wajib 100%):**
   - **Jangan pernah** menggabungkan string (*string concatenation / interpolation*) dalam query SQL mentah. Gunakan bind parameter dari driver basis data.

---

## 5. Contoh Implementasi

### A. Eliminasi N+1 Query & Leaks dengan SQLAlchemy (Python)
```python
from sqlalchemy import select
from sqlalchemy.orm import selectinload, Session
from contextlib import contextmanager

# 1. PENCEGAHAN N+1: Menggunakan selectinload untuk relasi one-to-many
def get_user_journals_optimized(db: Session, user_id: str):
    stmt = (
        select(User)
        .options(selectinload(User.journals).selectinload(Journal.transactions))
        .where(User.id == user_id)
    )
    return db.scalars(stmt).first()

# 2. PENCEGAHAN CONNECTION LEAK: Safe session management dengan context manager
@contextmanager
def get_safe_db_session(engine):
    session = Session(bind=engine)
    try:
        yield session
        session.commit()
    except Exception:
        session.rollback()
        raise
    finally:
        session.close()  # Menjamin koneksi selalu kembali ke pool
```

### B. Pola Transaksi Pencegahan Deadlock (Deterministic Locking)
```python
def transfer_balance_safe(db: Session, from_wallet_id: str, to_wallet_id: str, amount: float):
    # Urutkan ID secara leksikografis untuk menjamin lock ordering yang sama di semua thread
    first_id, second_id = sorted([from_wallet_id, to_wallet_id])

    # Kunci baris dalam urutan pasti
    w1 = db.query(Wallet).filter(Wallet.id == first_id).with_for_update().one()
    w2 = db.query(Wallet).filter(Wallet.id == second_id).with_for_update().one()

    sender = w1 if w1.id == from_wallet_id else w2
    receiver = w2 if w2.id == to_wallet_id else w1

    if sender.balance < amount:
        raise ValueError("Saldo tidak mencukupi")

    sender.balance -= amount
    receiver.balance += amount
    db.commit()
```

### C. Pembuatan Indeks Optimal & Partial Index (PostgreSQL)
```sql
-- 1. Partial Index untuk data aktif (menghemat memori dan meningkatkan kecepatan)
CREATE INDEX idx_transactions_active_user_date 
ON transactions (user_id, transaction_date DESC) 
WHERE is_deleted = FALSE;

-- 2. Composite Index untuk pencarian kategori bulanan
CREATE INDEX idx_transactions_wallet_category 
ON transactions (wallet_id, category_id, amount);
```

---

## 6. Solusi dan Pencegahan

1. **Pemeliharaan & Defragmentasi Indeks:**
   - Jalankan `REINDEX CONCURRENTLY` (PostgreSQL) secara berkala pada tabel dengan intensitas update/delete tinggi tanpa mengunci pembacaan.
2. **Monitoring Leaked Connections:**
   - Pasang alarm monitoring ketika jumlah koneksi aktif melebihi 80% dari `max_connections`.
   - Gunakan middleware yang mencatat transaksi berdurasi lebih dari 5 detik.
3. **Database Seeding Efisien:**
   - Hindari mengeksekusi `INSERT` satu per satu. Gunakan `bulk_insert_mappings`, `COPY FROM` (Postgres), atau multi-row `INSERT INTO (...) VALUES (...), (...);`.

---

## 7. Verifikasi dan Testing

1. **Audit N+1 Query Menggunakan Test Assertions:**
   - Gunakan query counter pada integration test untuk memastikan jumlah query tidak bertambah saat data relasi bertambah:
   ```python
   def test_no_n_plus_one_on_journal_listing(db_session, query_counter):
       with query_counter(db_session) as count:
           get_user_journals_optimized(db_session, "user_123")
       # Harus 2 query: 1 untuk user/journals, 1 untuk transactions (bukan 1 + N)
       assert count.total <= 2
   ```

2. **Verifikasi Rencana Eksekusi Query (EXPLAIN Plan):**
   ```sql
   EXPLAIN (ANALYZE, BUFFERS) 
   SELECT * FROM transactions WHERE wallet_id = 'w_123' AND transaction_date >= '2026-11-01';
   ```
   *Kriteria Lulus:* Menggunakan `Bitmap Index Scan` / `Index Scan`, waktu eksekusi $< 5\text{ ms}$, dan `Buffers: shared read` rendah.

3. **Uji Konkurensi Deadlock (Concurrent Race Test):**
   - Jalankan 50 thread konkuren yang saling bertukar saldo bolak-balik antara Wallet A dan Wallet B.
   *Kriteria Lulus:* 100% transaksi berhasil tanpa adanya rollback akibat `40P01 Deadlock Detected`.

---

## 8. Anti-pattern yang Harus Dihindari

- ❌ **Query dalam Loop (`for item in items:`):** Mengambil relasi objek anak satu per satu di dalam loop aplikasi.
- ❌ **String Concatenation SQL:** Membuat query mentah `f"SELECT * FROM users WHERE email = '{email}'"`, mengundang bencana SQL Injection.
- ❌ **Over-Indexing:** Membuat indeks pada setiap kolom tabel, yang merusak drastis performa `INSERT`, `UPDATE`, dan `DELETE`.
- ❌ **Long-running Transactions:** Menjalankan operasi I/O eksternal (misal memanggil payment gateway atau email service) di dalam blok transaksi basis data yang sedang menahan lock.
- ❌ **SELECT * pada Tabel Lebar:** Mengambil seluruh kolom termasuk blob, text besar, atau metadata audit pada halaman daftar ringkasan (*list view*).
