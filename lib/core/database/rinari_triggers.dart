// ============================================================================
// RINARI DATABASE TRIGGERS (Step 2.31 Final Design Implementation)
// 30 Triggers across 5 Groups enforcing automated SQLite financial integrity
// ============================================================================

// ----------------------------------------------------------------------------
// GROUP A: TRANSACTION INTEGRITY (9 triggers)
// ----------------------------------------------------------------------------
const List<String> groupATriggers = [
  // Trigger: trg_validate_tx_category_type_insert
  r"""
CREATE TRIGGER trg_validate_tx_category_type_insert
BEFORE INSERT ON transactions
FOR EACH ROW
WHEN NEW.category_id IS NOT NULL
BEGIN
  SELECT CASE
    -- Transaksi Normal & Penyesuaian: Tipe Kategori WAJIB Sama dengan NEW.type
    WHEN NEW.is_reversal = 0 AND (SELECT type FROM categories WHERE id = NEW.category_id) != NEW.type THEN
      RAISE(ABORT, 'CATEGORY_TYPE_MISMATCH: Kategori transaksi wajib memiliki tipe yang sama dengan transaksi (INCOME, EXPENSE, atau NOTE).')
    -- Transaksi Reversal: Kategori WAJIB Bertipe Kebalikan (Sesuai Kategori Transaksi Asal)
    WHEN NEW.is_reversal = 1 AND (SELECT type FROM categories WHERE id = NEW.category_id) = NEW.type THEN
      RAISE(ABORT, 'REVERSAL_CATEGORY_TYPE_INVALID: Kategori reversal wajib identik dengan kategori transaksi asal yang bertipe berlawanan.')
  END;
END;

-- Trigger 2: Validasi Kategori-Tipe saat UPDATE Transaksi
""",
  // Trigger: trg_validate_tx_category_type_update
  r"""
CREATE TRIGGER trg_validate_tx_category_type_update
BEFORE UPDATE OF type, category_id ON transactions
FOR EACH ROW
WHEN NEW.category_id IS NOT NULL
BEGIN
  SELECT CASE
    WHEN NEW.is_reversal = 0 AND (SELECT type FROM categories WHERE id = NEW.category_id) != NEW.type THEN
      RAISE(ABORT, 'CATEGORY_TYPE_MISMATCH: Kategori transaksi wajib memiliki tipe yang sama dengan transaksi.')
    WHEN NEW.is_reversal = 1 AND (SELECT type FROM categories WHERE id = NEW.category_id) = NEW.type THEN
      RAISE(ABORT, 'REVERSAL_CATEGORY_TYPE_INVALID: Kategori reversal wajib identik dengan kategori transaksi asal.')
  END;
END;

-- Trigger 3: Kunci Perubahan categories.type Jika Sudah Digunakan Transaksi atau Karantina
""",
  // Trigger: trg_validate_tx_currency_wallet_insert
  r"""
CREATE TRIGGER trg_validate_tx_currency_wallet_insert
BEFORE INSERT ON transactions
FOR EACH ROW
WHEN NEW.wallet_id IS NOT NULL
BEGIN
  SELECT CASE
    WHEN (SELECT currency_code FROM wallets WHERE id = NEW.wallet_id) IS NULL THEN
      RAISE(ABORT, 'WALLET_NOT_FOUND: Dompet transaksi tidak ditemukan dalam basis data.')
    WHEN (SELECT currency_code FROM wallets WHERE id = NEW.wallet_id) != NEW.converted_currency_code THEN
      RAISE(ABORT, 'WALLET_CURRENCY_MISMATCH: converted_currency_code transaksi wajib identik dengan currency_code pada dompet sasaran.')
  END;
END;

-- Trigger 5: Validasi Mata Uang Dompet saat UPDATE Transaksi
""",
  // Trigger: trg_validate_tx_currency_wallet_update
  r"""
CREATE TRIGGER trg_validate_tx_currency_wallet_update
BEFORE UPDATE OF wallet_id, converted_currency_code ON transactions
FOR EACH ROW
WHEN NEW.wallet_id IS NOT NULL
BEGIN
  SELECT CASE
    WHEN (SELECT currency_code FROM wallets WHERE id = NEW.wallet_id) IS NULL THEN
      RAISE(ABORT, 'WALLET_NOT_FOUND: Dompet transaksi tidak ditemukan dalam basis data.')
    WHEN (SELECT currency_code FROM wallets WHERE id = NEW.wallet_id) != NEW.converted_currency_code THEN
      RAISE(ABORT, 'WALLET_CURRENCY_MISMATCH: converted_currency_code transaksi wajib identik dengan currency_code pada dompet sasaran.')
  END;
END;

-- Trigger 6: Kunci currency_code dan initial_balance Dompet Setelah Memiliki Transaksi
""",
  // Trigger: trg_validate_reversal_insert
  r"""
CREATE TRIGGER trg_validate_reversal_insert
BEFORE INSERT ON transactions
FOR EACH ROW
WHEN NEW.is_reversal = 1
BEGIN
  SELECT CASE
    WHEN NEW.timestamp != NEW.created_at THEN
      RAISE(ABORT, 'REVERSAL_TIMESTAMP_MISMATCH: Transaksi reversal wajib memiliki timestamp yang identik dengan created_at.')
    WHEN NEW.reversal_of_transaction_id IS NULL THEN
      RAISE(ABORT, 'REVERSAL_TARGET_MISSING: Transaksi reversal wajib mereferensikan transaksi penyesuaian asal.')
    WHEN (SELECT id FROM transactions WHERE id = NEW.reversal_of_transaction_id) IS NULL THEN
      RAISE(ABORT, 'REVERSAL_TARGET_NOT_FOUND: Transaksi asal yang akan dibalikkan tidak ditemukan.')
    WHEN (SELECT is_system_adjustment FROM transactions WHERE id = NEW.reversal_of_transaction_id) != 1 THEN
      RAISE(ABORT, 'REVERSAL_TARGET_INVALID: Hanya transaksi penyesuaian sistem (is_system_adjustment = 1) yang sah untuk dibalikkan.')
    WHEN (SELECT is_reversed FROM transactions WHERE id = NEW.reversal_of_transaction_id) != 0 THEN
      RAISE(ABORT, 'REVERSAL_ALREADY_REVERSED: Transaksi penyesuaian sistem telah dibalikkan sebelumnya.')
    WHEN (SELECT is_deleted FROM transactions WHERE id = NEW.reversal_of_transaction_id) != 0 THEN
      RAISE(ABORT, 'REVERSAL_TARGET_DELETED: Transaksi asal berstatus terhapus (soft-deleted) dan tidak dapat dibalikkan.')
    WHEN (SELECT type FROM transactions WHERE id = NEW.reversal_of_transaction_id) = 'INCOME' AND NEW.type != 'EXPENSE' THEN
      RAISE(ABORT, 'REVERSAL_DIRECTION_INVALID: Reversal untuk penyesuaian INCOME wajib bertipe EXPENSE.')
    WHEN (SELECT type FROM transactions WHERE id = NEW.reversal_of_transaction_id) = 'EXPENSE' AND NEW.type != 'INCOME' THEN
      RAISE(ABORT, 'REVERSAL_DIRECTION_INVALID: Reversal untuk penyesuaian EXPENSE wajib bertipe INCOME.')
    WHEN (SELECT amount FROM transactions WHERE id = NEW.reversal_of_transaction_id) != NEW.amount THEN
      RAISE(ABORT, 'REVERSAL_AMOUNT_MISMATCH: Nominal amount reversal wajib sama persis dengan transaksi penyesuaian asal.')
    WHEN (SELECT converted_amount FROM transactions WHERE id = NEW.reversal_of_transaction_id) != NEW.converted_amount THEN
      RAISE(ABORT, 'REVERSAL_CONVERTED_AMOUNT_MISMATCH: Nominal converted_amount reversal wajib sama persis dengan transaksi penyesuaian asal.')
    WHEN (SELECT original_currency_code FROM transactions WHERE id = NEW.reversal_of_transaction_id) != NEW.original_currency_code THEN
      RAISE(ABORT, 'REVERSAL_CURRENCY_MISMATCH: original_currency_code reversal wajib sama persis dengan transaksi penyesuaian asal.')
    WHEN (SELECT converted_currency_code FROM transactions WHERE id = NEW.reversal_of_transaction_id) != NEW.converted_currency_code THEN
      RAISE(ABORT, 'REVERSAL_CONVERTED_CURRENCY_MISMATCH: converted_currency_code reversal wajib sama persis dengan transaksi penyesuaian asal.')
    WHEN (SELECT exchange_rate_scaled FROM transactions WHERE id = NEW.reversal_of_transaction_id) != NEW.exchange_rate_scaled THEN
      RAISE(ABORT, 'REVERSAL_RATE_MISMATCH: Kurs konversi reversal wajib sama persis dengan transaksi penyesuaian asal.')
    WHEN (SELECT wallet_id FROM transactions WHERE id = NEW.reversal_of_transaction_id) IS NOT NEW.wallet_id THEN
      RAISE(ABORT, 'REVERSAL_WALLET_MISMATCH: Dompet tujuan reversal wajib sama persis dengan transaksi penyesuaian asal.')
    WHEN (SELECT journal_id FROM transactions WHERE id = NEW.reversal_of_transaction_id) != NEW.journal_id THEN
      RAISE(ABORT, 'REVERSAL_JOURNAL_MISMATCH: Jurnal konteks reversal wajib sama persis dengan transaksi penyesuaian asal.')
    WHEN (SELECT category_id FROM transactions WHERE id = NEW.reversal_of_transaction_id) IS NOT NEW.category_id THEN
      RAISE(ABORT, 'REVERSAL_CATEGORY_MISMATCH: Kategori reversal wajib sama persis dengan transaksi penyesuaian asal.')
  END;
END;

-- Trigger 9: Penerapan Reversal Atomik pada Transaksi Asal
""",
  // Trigger: trg_apply_reversal_atomic
  r"""
CREATE TRIGGER trg_apply_reversal_atomic
AFTER INSERT ON transactions
FOR EACH ROW
WHEN NEW.is_reversal = 1
BEGIN
  UPDATE transactions
  SET is_reversed = 1,
      updated_at = NEW.created_at,
      sync_status = 'PENDING'
  WHERE id = NEW.reversal_of_transaction_id;
END;

-- Trigger 10: Proteksi Immutabilitas Penyesuaian Sistem & Otorisasi Pembalikan
""",
  // Trigger: trg_block_system_adjustment_mutation
  r"""
CREATE TRIGGER trg_block_system_adjustment_mutation
BEFORE UPDATE ON transactions
FOR EACH ROW
WHEN OLD.is_system_adjustment = 1
BEGIN
  -- --------------------------------------------------------------------------
  -- KONDISI 1: Transaksi Penyesuaian yang Sudah Dibalikkan (OLD.is_reversed = 1)
  -- Status: BEKU PERMANEN (FROZEN). Seluruh atribut bisnis dilarang berubah.
  -- Hanya pembaruan operasional cloud sync (sync_status: PENDING <-> SYNCED)
  -- dan updated_at yang diizinkan.
  -- --------------------------------------------------------------------------
  SELECT CASE
    WHEN OLD.is_reversed = 1 THEN
      CASE
        WHEN NEW.id != OLD.id OR
             NEW.wallet_id IS NOT OLD.wallet_id OR
             NEW.journal_id != OLD.journal_id OR
             NEW.category_id IS NOT OLD.category_id OR
             NEW.type != OLD.type OR
             NEW.amount != OLD.amount OR
             NEW.converted_amount != OLD.converted_amount OR
             NEW.original_currency_code != OLD.original_currency_code OR
             NEW.converted_currency_code != OLD.converted_currency_code OR
             NEW.exchange_rate_scaled != OLD.exchange_rate_scaled OR
             NEW.timestamp != OLD.timestamp OR
             NEW.timezone_name != OLD.timezone_name OR
             NEW.timezone_offset_minutes != OLD.timezone_offset_minutes OR
             NEW.description != OLD.description OR
             NEW.raw_input_text IS NOT OLD.raw_input_text OR
             NEW.is_note != OLD.is_note OR
             NEW.is_system_adjustment != OLD.is_system_adjustment OR
             NEW.is_reversal != OLD.is_reversal OR
             NEW.reversal_of_transaction_id IS NOT OLD.reversal_of_transaction_id OR
             NEW.is_reversed != OLD.is_reversed OR
             NEW.is_deleted != OLD.is_deleted OR
             NEW.deleted_at IS NOT OLD.deleted_at OR
             NEW.created_at != OLD.created_at THEN
          RAISE(ABORT, 'SYSTEM_ADJUSTMENT_FROZEN: Penyesuaian sistem yang telah dibalikkan terkunci secara permanen dari segala bentuk modifikasi atribut bisnis.')
      END
  END;

  -- --------------------------------------------------------------------------
  -- KONDISI 2: Transisi Reversal Sah (OLD.is_reversed = 0 -> NEW.is_reversed = 1)
  -- Status: Wajib terbukti oleh baris Reversal fisik di transactions.
  -- Seluruh 22 atribut bisnis wajib 100% IDENTIK dengan OLD.
  -- --------------------------------------------------------------------------
  SELECT CASE
    WHEN OLD.is_reversed = 0 AND NEW.is_reversed = 1 THEN
      CASE
        WHEN NOT EXISTS (
          SELECT 1 FROM transactions rev
          WHERE rev.reversal_of_transaction_id = OLD.id
            AND rev.is_reversal = 1
            AND rev.created_at = NEW.updated_at
            AND rev.timestamp = rev.created_at
            AND rev.wallet_id IS OLD.wallet_id
            AND rev.journal_id = OLD.journal_id
            AND rev.category_id IS OLD.category_id
            AND rev.amount = OLD.amount
            AND rev.converted_amount = OLD.converted_amount
            AND rev.original_currency_code = OLD.original_currency_code
            AND rev.converted_currency_code = OLD.converted_currency_code
            AND rev.exchange_rate_scaled = OLD.exchange_rate_scaled
            AND rev.type = (CASE WHEN OLD.type = 'INCOME' THEN 'EXPENSE' ELSE 'INCOME' END)
        ) THEN
          RAISE(ABORT, 'REVERSAL_UNAUTHORIZED: Transisi is_reversed = 1 dilarang tanpa adanya transaksi reversal yang sah dan terverifikasi.')
        -- Verifikasi bahwa tidak ada atribut bisnis yang diselundupkan bersama transisi reversal
        WHEN NEW.id != OLD.id OR
             NEW.wallet_id IS NOT OLD.wallet_id OR
             NEW.journal_id != OLD.journal_id OR
             NEW.category_id IS NOT OLD.category_id OR
             NEW.type != OLD.type OR
             NEW.amount != OLD.amount OR
             NEW.converted_amount != OLD.converted_amount OR
             NEW.original_currency_code != OLD.original_currency_code OR
             NEW.converted_currency_code != OLD.converted_currency_code OR
             NEW.exchange_rate_scaled != OLD.exchange_rate_scaled OR
             NEW.timestamp != OLD.timestamp OR
             NEW.timezone_name != OLD.timezone_name OR
             NEW.timezone_offset_minutes != OLD.timezone_offset_minutes OR
             NEW.description != OLD.description OR
             NEW.raw_input_text IS NOT OLD.raw_input_text OR
             NEW.is_note != OLD.is_note OR
             NEW.is_system_adjustment != OLD.is_system_adjustment OR
             NEW.is_reversal != OLD.is_reversal OR
             NEW.reversal_of_transaction_id IS NOT OLD.reversal_of_transaction_id OR
             NEW.is_deleted != OLD.is_deleted OR
             NEW.deleted_at IS NOT OLD.deleted_at OR
             NEW.created_at != OLD.created_at THEN
          RAISE(ABORT, 'SYSTEM_ADJUSTMENT_MUTATION_FORBIDDEN: Atribut bisnis penyesuaian sistem tidak boleh dimodifikasi saat proses pembalikan.')
        WHEN NEW.sync_status != 'PENDING' THEN
          RAISE(ABORT, 'REVERSAL_SYNC_STATUS_INVALID: Transaksi penyesuaian yang dibalikkan wajib memiliki sync_status = PENDING.')
      END
  END;

  -- --------------------------------------------------------------------------
  -- KONDISI 3: Penyesuaian Sistem Aktif (OLD.is_reversed = 0 -> NEW.is_reversed = 0)
  -- Status: Seluruh atribut bisnis dilarang diubah manual.
  -- --------------------------------------------------------------------------
  SELECT CASE
    WHEN OLD.is_reversed = 0 AND NEW.is_reversed = 0 THEN
      CASE
        WHEN NEW.id != OLD.id OR
             NEW.wallet_id IS NOT OLD.wallet_id OR
             NEW.journal_id != OLD.journal_id OR
             NEW.category_id IS NOT OLD.category_id OR
             NEW.type != OLD.type OR
             NEW.amount != OLD.amount OR
             NEW.converted_amount != OLD.converted_amount OR
             NEW.original_currency_code != OLD.original_currency_code OR
             NEW.converted_currency_code != OLD.converted_currency_code OR
             NEW.exchange_rate_scaled != OLD.exchange_rate_scaled OR
             NEW.timestamp != OLD.timestamp OR
             NEW.timezone_name != OLD.timezone_name OR
             NEW.timezone_offset_minutes != OLD.timezone_offset_minutes OR
             NEW.description != OLD.description OR
             NEW.raw_input_text IS NOT OLD.raw_input_text OR
             NEW.is_note != OLD.is_note OR
             NEW.is_system_adjustment != OLD.is_system_adjustment OR
             NEW.is_reversal != OLD.is_reversal OR
             NEW.reversal_of_transaction_id IS NOT OLD.reversal_of_transaction_id OR
             NEW.is_deleted != OLD.is_deleted OR
             NEW.deleted_at IS NOT OLD.deleted_at OR
             NEW.created_at != OLD.created_at THEN
          RAISE(ABORT, 'SYSTEM_ADJUSTMENT_IMMUTABLE: Transaksi penyesuaian saldo sistem bersifat immutable dan tidak boleh diedit secara manual.')
      END
  END;
END;
""",
  // Trigger: trg_block_tx_physical_delete
  r"""
CREATE TRIGGER trg_block_tx_physical_delete
BEFORE DELETE ON transactions
FOR EACH ROW
BEGIN
  SELECT RAISE(ABORT, 'TRANSACTION_PHYSICAL_DELETE_FORBIDDEN: Penghapusan fisik baris transaksi dilarang demi kepatuhan audit trail. Gunakan soft-delete (is_deleted = 1).');
END;

-- ----------------------------------------------------------------------------
-- 6. AUDIT LEDGER TRIGGERS (TRANSACTIONS, WALLETS, JOURNALS, CATEGORIES, RATES)
-- ----------------------------------------------------------------------------

-- Trigger 12: Audit INSERT Transaksi
""",
  // Trigger: trg_block_tx_class_mutation
  r"""
CREATE TRIGGER trg_block_tx_class_mutation
BEFORE UPDATE ON transactions
FOR EACH ROW
BEGIN
  SELECT CASE
    -- 1. Larangan Mengubah Status Penyesuaian Sistem
    WHEN OLD.is_system_adjustment != NEW.is_system_adjustment THEN
      RAISE(ABORT, 'TX_CLASS_MUTATION_FORBIDDEN: Kolom is_system_adjustment permanen sejak pembuatan dan tidak boleh diubah melalui UPDATE.')
    -- 2. Larangan Mengubah Status Reversal
    WHEN OLD.is_reversal != NEW.is_reversal THEN
      RAISE(ABORT, 'TX_CLASS_MUTATION_FORBIDDEN: Kolom is_reversal permanen sejak pembuatan dan tidak boleh diubah melalui UPDATE.')
    -- 3. Larangan Mengubah Referensi reversal_of_transaction_id
    WHEN NEW.reversal_of_transaction_id IS NOT OLD.reversal_of_transaction_id THEN
      RAISE(ABORT, 'TX_CLASS_MUTATION_FORBIDDEN: reversal_of_transaction_id bersifat permanen dan tidak boleh diubah melalui UPDATE.')
    -- 4. Larangan Konversi antara NOTE dan Transaksi Finansial
    WHEN OLD.is_note != NEW.is_note THEN
      RAISE(ABORT, 'TX_CLASS_MUTATION_FORBIDDEN: Kolom is_note permanen sejak pembuatan (konversi antara NOTE dan transaksi finansial dilarang).')
  END;
END;
""",
];

// ----------------------------------------------------------------------------
// GROUP B: WALLET, JOURNAL & CATEGORY INTEGRITY (11 triggers)
// ----------------------------------------------------------------------------
const List<String> groupBTriggers = [
  // Trigger: trg_block_category_type_change
  r"""
CREATE TRIGGER trg_block_category_type_change
BEFORE UPDATE OF type ON categories
FOR EACH ROW
WHEN NEW.type != OLD.type
BEGIN
  SELECT CASE
    WHEN EXISTS (SELECT 1 FROM transactions WHERE category_id = OLD.id) THEN
      RAISE(ABORT, 'CATEGORY_TYPE_LOCKED: Tipe kategori dilarang diubah karena telah digunakan oleh riwayat transaksi.')
    WHEN EXISTS (SELECT 1 FROM quarantined_transactions WHERE category_id = OLD.id) THEN
      RAISE(ABORT, 'CATEGORY_TYPE_LOCKED_QUARANTINE: Tipe kategori dilarang diubah karena masih dirujuk oleh data karantina.')
  END;
END;

-- ----------------------------------------------------------------------------
-- 2. WALLET INTEGRITY TRIGGERS
-- ----------------------------------------------------------------------------

-- Trigger 4: Validasi Mata Uang Dompet saat INSERT Transaksi
""",
  // Trigger: trg_protect_wallet_integrity
  r"""
CREATE TRIGGER trg_protect_wallet_integrity
BEFORE UPDATE OF currency_code, initial_balance ON wallets
FOR EACH ROW
BEGIN
  SELECT CASE
    WHEN NEW.currency_code != OLD.currency_code AND EXISTS (
      SELECT 1 FROM transactions WHERE wallet_id = OLD.id
    ) THEN
      RAISE(ABORT, 'WALLET_CURRENCY_LOCKED: currency_code dompet dilarang diubah karena telah memiliki riwayat transaksi.')
    WHEN NEW.currency_code != OLD.currency_code AND EXISTS (
      SELECT 1 FROM quarantined_transactions WHERE wallet_id = OLD.id
    ) THEN
      RAISE(ABORT, 'WALLET_CURRENCY_LOCKED_QUARANTINE: currency_code dompet dilarang diubah karena masih dirujuk oleh data karantina.')
    WHEN NEW.initial_balance != OLD.initial_balance AND OLD.reconciliation_status != 'PENDING_USER_RESOLUTION' AND EXISTS (
      SELECT 1 FROM transactions WHERE wallet_id = OLD.id
    ) THEN
      RAISE(ABORT, 'WALLET_INITIAL_BALANCE_LOCKED: initial_balance dompet dilarang diubah setelah riwayat transaksi terbentuk. Gunakan transaksi penyesuaian sistem.')
  END;
END;

-- ----------------------------------------------------------------------------
-- 3. SYNC STATUS CONTRACT TRIGGER
-- ----------------------------------------------------------------------------

-- Trigger 7: Penegakan Kontraktual sync_status = 'PENDING' pada Mutasi Bisnis Transaksi
""",
  // Trigger: trg_wallet_audit_insert
  r"""
CREATE TRIGGER trg_wallet_audit_insert
AFTER INSERT ON wallets
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'WALLET',
    NEW.id,
    'INSERT',
    NULL, NEW.id, NULL, NULL, NULL, NULL,
    json_object(
      'new', json_object(
        'id', NEW.id,
        'name', NEW.name,
        'type', NEW.type,
        'currency_code', NEW.currency_code,
        'initial_balance', NEW.initial_balance,
        'icon_code', NEW.icon_code,
        'color_value', NEW.color_value,
        'is_archived', NEW.is_archived,
        'created_at', NEW.created_at
      )
    ),
    NEW.created_at
  );
END;

-- Trigger 15: Audit UPDATE Dompet
""",
  // Trigger: trg_wallet_audit_update
  r"""
CREATE TRIGGER trg_wallet_audit_update
AFTER UPDATE ON wallets
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'WALLET',
    NEW.id,
    CASE
      WHEN OLD.is_archived = 0 AND NEW.is_archived = 1 THEN 'ARCHIVE'
      WHEN OLD.is_archived = 1 AND NEW.is_archived = 0 THEN 'UNARCHIVE'
      ELSE 'UPDATE'
    END,
    NULL, NEW.id, NULL, NULL, NULL, NULL,
    json_object(
      'old', json_object(
        'id', OLD.id,
        'name', OLD.name,
        'type', OLD.type,
        'currency_code', OLD.currency_code,
        'initial_balance', OLD.initial_balance,
        'icon_code', OLD.icon_code,
        'color_value', OLD.color_value,
        'is_archived', OLD.is_archived,
        'archived_at', OLD.archived_at,
        'created_at', OLD.created_at,
        'updated_at', OLD.updated_at
      ),
      'new', json_object(
        'id', NEW.id,
        'name', NEW.name,
        'type', NEW.type,
        'currency_code', NEW.currency_code,
        'initial_balance', NEW.initial_balance,
        'icon_code', NEW.icon_code,
        'color_value', NEW.color_value,
        'is_archived', NEW.is_archived,
        'archived_at', NEW.archived_at,
        'created_at', NEW.created_at,
        'updated_at', NEW.updated_at
      )
    ),
    NEW.updated_at
  );
END;
""",
  // Trigger: trg_journal_audit_insert
  r"""
CREATE TRIGGER trg_journal_audit_insert
AFTER INSERT ON journal_contexts
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'JOURNAL',
    NEW.id,
    'INSERT',
    NULL, NULL, NEW.id, NULL, NULL, NULL,
    json_object(
      'new', json_object(
        'id', NEW.id,
        'name', NEW.name,
        'description', NEW.description,
        'icon_code', NEW.icon_code,
        'color_value', NEW.color_value,
        'is_default', NEW.is_default,
        'created_at', NEW.created_at
      )
    ),
    NEW.created_at
  );
END;

-- Trigger 17: Audit UPDATE Jurnal
""",
  // Trigger: trg_journal_audit_update
  r"""
CREATE TRIGGER trg_journal_audit_update
AFTER UPDATE ON journal_contexts
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'JOURNAL',
    NEW.id,
    'UPDATE',
    NULL, NULL, NEW.id, NULL, NULL, NULL,
    json_object(
      'old', json_object(
        'name', OLD.name,
        'description', OLD.description,
        'icon_code', OLD.icon_code,
        'color_value', OLD.color_value,
        'is_default', OLD.is_default,
        'updated_at', OLD.updated_at
      ),
      'new', json_object(
        'name', NEW.name,
        'description', NEW.description,
        'icon_code', NEW.icon_code,
        'color_value', NEW.color_value,
        'is_default', NEW.is_default,
        'updated_at', NEW.updated_at
      )
    ),
    NEW.updated_at
  );
END;

-- Trigger 18: Audit INSERT Kategori
""",
  // Trigger: trg_category_audit_insert
  r"""
CREATE TRIGGER trg_category_audit_insert
AFTER INSERT ON categories
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'CATEGORY',
    NEW.id,
    'INSERT',
    NULL, NULL, NULL, NULL, NEW.id, NULL,
    json_object(
      'new', json_object(
        'id', NEW.id,
        'name', NEW.name,
        'type', NEW.type,
        'icon_code', NEW.icon_code,
        'color_value', NEW.color_value,
        'is_default', NEW.is_default,
        'created_at', NEW.created_at
      )
    ),
    NEW.created_at
  );
END;

-- Trigger 19: Audit UPDATE Kategori
""",
  // Trigger: trg_category_audit_update
  r"""
CREATE TRIGGER trg_category_audit_update
AFTER UPDATE ON categories
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'CATEGORY',
    NEW.id,
    'UPDATE',
    NULL, NULL, NULL, NULL, NEW.id, NULL,
    json_object(
      'old', json_object(
        'name', OLD.name,
        'icon_code', OLD.icon_code,
        'color_value', OLD.color_value,
        'updated_at', OLD.updated_at
      ),
      'new', json_object(
        'name', NEW.name,
        'icon_code', NEW.icon_code,
        'color_value', NEW.color_value,
        'updated_at', NEW.updated_at
      )
    ),
    NEW.updated_at
  );
END;

-- Trigger 20: Audit INSERT Kurs Mata Uang (Exchange Rates)
""",
  // Trigger: trg_exchange_rate_audit_insert
  r"""
CREATE TRIGGER trg_exchange_rate_audit_insert
AFTER INSERT ON exchange_rates
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'EXCHANGE_RATE',
    NEW.id,
    'INSERT',
    NULL, NULL, NULL, NULL, NULL, NEW.id,
    json_object(
      'new', json_object(
        'id', NEW.id,
        'base_currency', NEW.base_currency,
        'target_currency', NEW.target_currency,
        'rate_scaled', NEW.rate_scaled,
        'effective_date', NEW.effective_date,
        'created_at', NEW.created_at
      )
    ),
    NEW.created_at
  );
END;

-- ----------------------------------------------------------------------------
-- 7. QUARANTINE LIFECYCLE, PROVENANCE & AUDIT TRIGGERS
-- ----------------------------------------------------------------------------

-- Trigger 21: Validasi Status Awal saat INSERT Karantina
""",
  // Trigger: trg_block_exchange_rate_update
  r"""
CREATE TRIGGER trg_block_exchange_rate_update
BEFORE UPDATE ON exchange_rates
FOR EACH ROW
BEGIN
  SELECT RAISE(ABORT, 'EXCHANGE_RATE_IMMUTABLE: Kurs mata uang historis bersifat immutable dan dilarang dimodifikasi. Sisipkan baris kurs baru dengan effective_date yang sesuai.');
END;

-- Trigger 29 (Baru): Larangan Penghapusan DELETE pada exchange_rates (Append-Only)
""",
  // Trigger: trg_block_exchange_rate_delete
  r"""
CREATE TRIGGER trg_block_exchange_rate_delete
BEFORE DELETE ON exchange_rates
FOR EACH ROW
BEGIN
  SELECT RAISE(ABORT, 'EXCHANGE_RATE_IMMUTABLE: Kurs mata uang historis bersifat immutable dan dilarang dihapus demi kepatuhan jejak audit.');
END;
""",
];

// ----------------------------------------------------------------------------
// GROUP C: AUDIT TRAIL APPEND-ONLY (4 triggers)
// ----------------------------------------------------------------------------
const List<String> groupCTriggers = [
  // Trigger: trg_audit_tx_insert
  r"""
CREATE TRIGGER trg_audit_tx_insert
AFTER INSERT ON transactions
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'TRANSACTION',
    NEW.id,
    CASE WHEN NEW.is_reversal = 1 THEN 'REVERSAL' ELSE 'INSERT' END,
    NEW.id,
    NULL, NULL, NULL, NULL, NULL,
    json_object(
      'new', json_object(
        'id', NEW.id,
        'wallet_id', NEW.wallet_id,
        'journal_id', NEW.journal_id,
        'category_id', NEW.category_id,
        'type', NEW.type,
        'amount', NEW.amount,
        'converted_amount', NEW.converted_amount,
        'original_currency_code', NEW.original_currency_code,
        'converted_currency_code', NEW.converted_currency_code,
        'exchange_rate_scaled', NEW.exchange_rate_scaled,
        'timestamp', NEW.timestamp,
        'timezone_name', NEW.timezone_name,
        'timezone_offset_minutes', NEW.timezone_offset_minutes,
        'description', NEW.description,
        'raw_input_text', NEW.raw_input_text,
        'is_note', NEW.is_note,
        'is_system_adjustment', NEW.is_system_adjustment,
        'is_reversal', NEW.is_reversal,
        'reversal_of_transaction_id', NEW.reversal_of_transaction_id,
        'is_reversed', NEW.is_reversed,
        'is_deleted', NEW.is_deleted,
        'sync_status', NEW.sync_status,
        'created_at', NEW.created_at,
        'updated_at', NEW.updated_at
      )
    ),
    NEW.created_at
  );
END;

-- Trigger 13: Audit UPDATE / SOFT_DELETE / RESTORE / REVERSAL Transaksi
""",
  // Trigger: trg_audit_tx_update
  r"""
CREATE TRIGGER trg_audit_tx_update
AFTER UPDATE ON transactions
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'TRANSACTION',
    NEW.id,
    CASE
      WHEN OLD.is_deleted = 0 AND NEW.is_deleted = 1 THEN 'SOFT_DELETE'
      WHEN OLD.is_deleted = 1 AND NEW.is_deleted = 0 THEN 'RESTORE'
      WHEN OLD.is_reversed = 0 AND NEW.is_reversed = 1 THEN 'REVERSAL'
      ELSE 'UPDATE'
    END,
    NEW.id,
    NULL, NULL, NULL, NULL, NULL,
    json_object(
      'old', json_object(
        'id', OLD.id,
        'wallet_id', OLD.wallet_id,
        'journal_id', OLD.journal_id,
        'category_id', OLD.category_id,
        'type', OLD.type,
        'amount', OLD.amount,
        'converted_amount', OLD.converted_amount,
        'original_currency_code', OLD.original_currency_code,
        'converted_currency_code', OLD.converted_currency_code,
        'exchange_rate_scaled', OLD.exchange_rate_scaled,
        'timestamp', OLD.timestamp,
        'timezone_name', OLD.timezone_name,
        'timezone_offset_minutes', OLD.timezone_offset_minutes,
        'description', OLD.description,
        'raw_input_text', OLD.raw_input_text,
        'sync_status', OLD.sync_status,
        'is_note', OLD.is_note,
        'is_system_adjustment', OLD.is_system_adjustment,
        'is_reversal', OLD.is_reversal,
        'reversal_of_transaction_id', OLD.reversal_of_transaction_id,
        'is_reversed', OLD.is_reversed,
        'is_deleted', OLD.is_deleted,
        'deleted_at', OLD.deleted_at,
        'created_at', OLD.created_at,
        'updated_at', OLD.updated_at
      ),
      'new', json_object(
        'id', NEW.id,
        'wallet_id', NEW.wallet_id,
        'journal_id', NEW.journal_id,
        'category_id', NEW.category_id,
        'type', NEW.type,
        'amount', NEW.amount,
        'converted_amount', NEW.converted_amount,
        'original_currency_code', NEW.original_currency_code,
        'converted_currency_code', NEW.converted_currency_code,
        'exchange_rate_scaled', NEW.exchange_rate_scaled,
        'timestamp', NEW.timestamp,
        'timezone_name', NEW.timezone_name,
        'timezone_offset_minutes', NEW.timezone_offset_minutes,
        'description', NEW.description,
        'raw_input_text', NEW.raw_input_text,
        'sync_status', NEW.sync_status,
        'is_note', NEW.is_note,
        'is_system_adjustment', NEW.is_system_adjustment,
        'is_reversal', NEW.is_reversal,
        'reversal_of_transaction_id', NEW.reversal_of_transaction_id,
        'is_reversed', NEW.is_reversed,
        'is_deleted', NEW.is_deleted,
        'deleted_at', NEW.deleted_at,
        'created_at', NEW.created_at,
        'updated_at', NEW.updated_at
      )
    ),
    NEW.updated_at
  );
END;
""",
  // Trigger: trg_block_audit_events_update
  r"""
CREATE TRIGGER trg_block_audit_events_update
BEFORE UPDATE ON audit_events
FOR EACH ROW
BEGIN
  SELECT RAISE(ABORT, 'AUDIT_LEDGER_IMMUTABLE: Catatan audit ledger bersifat append-only dan dilarang dimodifikasi.');
END;

-- Trigger 27: Larangan DELETE pada Audit Ledger
""",
  // Trigger: trg_block_audit_events_delete
  r"""
CREATE TRIGGER trg_block_audit_events_delete
BEFORE DELETE ON audit_events
FOR EACH ROW
BEGIN
  SELECT RAISE(ABORT, 'AUDIT_LEDGER_IMMUTABLE: Catatan audit ledger bersifat append-only dan dilarang dihapus.');
END;
""",
];

// ----------------------------------------------------------------------------
// GROUP D: QUARANTINE & RECOVERY (5 triggers)
// ----------------------------------------------------------------------------
const List<String> groupDTriggers = [
  // Trigger: trg_quarantine_validate_insert
  r"""
CREATE TRIGGER trg_quarantine_validate_insert
BEFORE INSERT ON quarantined_transactions
FOR EACH ROW
BEGIN
  SELECT CASE
    WHEN NEW.status != 'QUARANTINED' THEN
      RAISE(ABORT, 'QUARANTINE_INVALID_INITIAL_STATUS: Data karantina baru wajib disisipkan dengan status QUARANTINED.')
    WHEN NEW.resolved_transaction_id IS NOT NULL OR NEW.resolved_by IS NOT NULL OR NEW.resolved_at IS NOT NULL THEN
      RAISE(ABORT, 'QUARANTINE_INITIAL_RESOLUTION_FORBIDDEN: Data karantina baru dilarang memiliki atribut pemulihan.')
  END;
END;

-- Trigger 22: Penegakan Siklus Hidup, Immutabilitas Data Mentah & Provenans NULL-Safe
""",
  // Trigger: trg_quarantine_enforce_lifecycle
  r"""
CREATE TRIGGER trg_quarantine_enforce_lifecycle
BEFORE UPDATE ON quarantined_transactions
FOR EACH ROW
BEGIN
  -- 1. Kunci Status Terminal
  SELECT CASE
    WHEN OLD.status IN ('RECOVERED', 'DISCARDED') THEN
      RAISE(ABORT, 'QUARANTINE_LIFECYCLE_TERMINAL: Data karantina yang telah berstatus RECOVERED atau DISCARDED tidak boleh dimodifikasi kembali.')
  END;

  -- 2. Cegah Modifikasi Kolom Data Mentah Historis (NULL-Safe via IS NOT)
  SELECT CASE
    WHEN NEW.id != OLD.id OR NEW.legacy_transaction_id != OLD.legacy_transaction_id OR
         NEW.wallet_id IS NOT OLD.wallet_id OR NEW.journal_id != OLD.journal_id OR
         NEW.category_id IS NOT OLD.category_id OR NEW.type != OLD.type OR
         NEW.amount != OLD.amount OR NEW.original_currency_code != OLD.original_currency_code OR
         NEW.description != OLD.description OR NEW.raw_input_text IS NOT OLD.raw_input_text OR
         NEW.quarantine_reason != OLD.quarantine_reason OR NEW.quarantined_at != OLD.quarantined_at THEN
      RAISE(ABORT, 'QUARANTINE_RAW_DATA_IMMUTABLE: Data mentah historis pada karantina bersifat read-only dan dilarang diubah.')
  END;

  -- 3. Verifikasi Transisi RECOVERED (Validasi Provenans 100% NULL-Safe)
  SELECT CASE
    WHEN NEW.status = 'RECOVERED' THEN
      CASE
        WHEN NEW.resolved_transaction_id IS NULL THEN
          RAISE(ABORT, 'QUARANTINE_RECOVERY_TX_REQUIRED: Pemulihan wajib mereferensikan resolved_transaction_id yang sah.')
        WHEN (SELECT id FROM transactions WHERE id = NEW.resolved_transaction_id) IS NULL THEN
          RAISE(ABORT, 'QUARANTINE_RECOVERY_TX_NOT_FOUND: Transaksi hasil pemulihan tidak ditemukan pada tabel transactions.')
        WHEN (SELECT type FROM transactions WHERE id = NEW.resolved_transaction_id) != OLD.type THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_TYPE_MISMATCH: Tipe transaksi pemulihan tidak cocok dengan data karantina.')
        WHEN OLD.type != 'NOTE' AND (SELECT amount FROM transactions WHERE id = NEW.resolved_transaction_id) != OLD.amount THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_AMOUNT_MISMATCH: Nominal amount transaksi pemulihan tidak cocok dengan data karantina.')
        WHEN OLD.type = 'NOTE' AND (SELECT amount FROM transactions WHERE id = NEW.resolved_transaction_id) != 0 THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_NOTE_AMOUNT_INVALID: Transaksi NOTE hasil pemulihan wajib memiliki amount = 0.')
        WHEN (SELECT original_currency_code FROM transactions WHERE id = NEW.resolved_transaction_id) != OLD.original_currency_code THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_CURRENCY_MISMATCH: original_currency_code transaksi pemulihan tidak cocok dengan data karantina.')
        WHEN (SELECT wallet_id FROM transactions WHERE id = NEW.resolved_transaction_id) IS NOT OLD.wallet_id THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_WALLET_MISMATCH: wallet_id transaksi pemulihan tidak cocok dengan data karantina.')
        WHEN (SELECT journal_id FROM transactions WHERE id = NEW.resolved_transaction_id) != OLD.journal_id THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_JOURNAL_MISMATCH: journal_id transaksi pemulihan tidak cocok dengan data karantina.')
        WHEN (SELECT category_id FROM transactions WHERE id = NEW.resolved_transaction_id) IS NOT OLD.category_id THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_CATEGORY_MISMATCH: category_id transaksi pemulihan tidak cocok dengan data karantina.')
        WHEN (SELECT converted_amount FROM transactions WHERE id = NEW.resolved_transaction_id) != NEW.resolved_converted_amount THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_CONVERTED_MISMATCH: converted_amount transaksi pemulihan tidak cocok dengan resolved_converted_amount.')
        WHEN (SELECT exchange_rate_scaled FROM transactions WHERE id = NEW.resolved_transaction_id) != NEW.resolved_exchange_rate_scaled THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_RATE_MISMATCH: exchange_rate_scaled transaksi pemulihan tidak cocok dengan resolved_exchange_rate_scaled.')
        WHEN (SELECT timestamp FROM transactions WHERE id = NEW.resolved_transaction_id) != NEW.resolved_timestamp THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_TIMESTAMP_MISMATCH: timestamp transaksi pemulihan tidak cocok dengan resolved_timestamp.')
        WHEN (SELECT timezone_name FROM transactions WHERE id = NEW.resolved_transaction_id) != NEW.resolved_timezone_name THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_TZ_NAME_MISMATCH: timezone_name transaksi pemulihan tidak cocok dengan resolved_timezone_name.')
        WHEN (SELECT timezone_offset_minutes FROM transactions WHERE id = NEW.resolved_transaction_id) != NEW.resolved_timezone_offset_minutes THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_TZ_OFFSET_MISMATCH: timezone_offset_minutes transaksi pemulihan tidak cocok dengan resolved_timezone_offset_minutes.')
        WHEN (SELECT description FROM transactions WHERE id = NEW.resolved_transaction_id) != OLD.description THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_DESCRIPTION_MISMATCH: description transaksi pemulihan tidak cocok dengan data karantina.')
        WHEN (SELECT raw_input_text FROM transactions WHERE id = NEW.resolved_transaction_id) IS NOT OLD.raw_input_text THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_RAW_INPUT_MISMATCH: raw_input_text transaksi pemulihan tidak cocok dengan data karantina.')
        WHEN (SELECT sync_status FROM transactions WHERE id = NEW.resolved_transaction_id) != 'PENDING' THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_SYNC_MISMATCH: Transaksi hasil pemulihan wajib berstatus sync_status = PENDING.')
        WHEN (SELECT is_deleted FROM transactions WHERE id = NEW.resolved_transaction_id) != 0 THEN
          RAISE(ABORT, 'QUARANTINE_PROVENANCE_DELETED_MISMATCH: Transaksi hasil pemulihan tidak boleh berstatus terhapus (is_deleted = 0).')
      END
  END;
END;

-- Trigger 23: Audit INSERT Karantina
""",
  // Trigger: trg_quarantine_audit_insert
  r"""
CREATE TRIGGER trg_quarantine_audit_insert
AFTER INSERT ON quarantined_transactions
FOR EACH ROW
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'QUARANTINE',
    NEW.id,
    'INSERT',
    NULL, NULL, NULL, NEW.id, NULL, NULL,
    json_object(
      'new', json_object(
        'id', NEW.id,
        'legacy_transaction_id', NEW.legacy_transaction_id,
        'wallet_id', NEW.wallet_id,
        'journal_id', NEW.journal_id,
        'category_id', NEW.category_id,
        'type', NEW.type,
        'amount', NEW.amount,
        'original_currency_code', NEW.original_currency_code,
        'description', NEW.description,
        'quarantine_reason', NEW.quarantine_reason,
        'status', NEW.status,
        'quarantined_at', NEW.quarantined_at
      )
    ),
    NEW.quarantined_at
  );
END;

-- Trigger 24: Audit Siklus Hidup Karantina (RECOVERED / DISCARDED)
""",
  // Trigger: trg_quarantine_audit_lifecycle
  r"""
CREATE TRIGGER trg_quarantine_audit_lifecycle
AFTER UPDATE OF status ON quarantined_transactions
FOR EACH ROW
WHEN OLD.status = 'QUARANTINED' AND NEW.status IN ('RECOVERED', 'DISCARDED')
BEGIN
  INSERT INTO audit_events (
    id, entity_type, entity_id, action, transaction_id, wallet_id, journal_id, quarantine_id, category_id, exchange_rate_id, payload_json, created_at
  ) VALUES (
    'aud_' || lower(hex(randomblob(16))),
    'QUARANTINE',
    NEW.id,
    CASE WHEN NEW.status = 'RECOVERED' THEN 'QUARANTINE_RECOVERY' ELSE 'QUARANTINE_DISCARD' END,
    NULL, NULL, NULL, NEW.id, NULL, NULL,
    json_object(
      'old', json_object(
        'status', OLD.status
      ),
      'new', json_object(
        'status', NEW.status,
        'resolved_transaction_id', NEW.resolved_transaction_id,
        'resolved_by', NEW.resolved_by,
        'resolved_at', NEW.resolved_at,
        'resolved_timestamp', NEW.resolved_timestamp,
        'resolved_timezone_name', NEW.resolved_timezone_name,
        'resolved_converted_amount', NEW.resolved_converted_amount
      )
    ),
    NEW.resolved_at
  );
END;

-- Trigger 25: Proteksi Penghapusan Fisik Data Karantina
""",
  // Trigger: trg_block_quarantine_physical_delete
  r"""
CREATE TRIGGER trg_block_quarantine_physical_delete
BEFORE DELETE ON quarantined_transactions
FOR EACH ROW
BEGIN
  SELECT RAISE(ABORT, 'QUARANTINE_PHYSICAL_DELETE_FORBIDDEN: Data karantina bersifat permanen untuk integritas riwayat dan dilarang dihapus secara fisik.');
END;

-- ----------------------------------------------------------------------------
-- 8. AUDIT LEDGER APPEND-ONLY PROTECTION TRIGGERS
-- ----------------------------------------------------------------------------

-- Trigger 26: Larangan UPDATE pada Audit Ledger
""",
];

// ----------------------------------------------------------------------------
// GROUP E: SYNC STATUS INTEGRITY (1 triggers)
// ----------------------------------------------------------------------------
const List<String> groupETriggers = [
  // Trigger: trg_enforce_tx_sync_status_pending
  r"""
CREATE TRIGGER trg_enforce_tx_sync_status_pending
BEFORE UPDATE ON transactions
FOR EACH ROW
WHEN (
  (NEW.wallet_id IS NOT OLD.wallet_id OR
   NEW.journal_id IS NOT OLD.journal_id OR
   NEW.category_id IS NOT OLD.category_id OR
   NEW.type IS NOT OLD.type OR
   NEW.amount IS NOT OLD.amount OR
   NEW.converted_amount IS NOT OLD.converted_amount OR
   NEW.original_currency_code IS NOT OLD.original_currency_code OR
   NEW.converted_currency_code IS NOT OLD.converted_currency_code OR
   NEW.exchange_rate_scaled IS NOT OLD.exchange_rate_scaled OR
   NEW.timestamp IS NOT OLD.timestamp OR
   NEW.description IS NOT OLD.description OR
   NEW.raw_input_text IS NOT OLD.raw_input_text OR
   NEW.is_deleted IS NOT OLD.is_deleted OR
   NEW.deleted_at IS NOT OLD.deleted_at)
  AND NEW.sync_status != 'PENDING'
)
BEGIN
  SELECT RAISE(ABORT, 'MUTATION_REQUIRES_PENDING_SYNC: Setiap modifikasi atribut bisnis atau soft-delete wajib menyertakan sync_status = PENDING.');
END;

-- ----------------------------------------------------------------------------
-- 4. REVERSAL & SYSTEM ADJUSTMENT IMMUTABILITY TRIGGERS
-- ----------------------------------------------------------------------------

-- Trigger 8: Validasi Input Reversal saat INSERT
""",
];

// ----------------------------------------------------------------------------
// GROUP F: JOURNAL ISOLATION & MULTI-JOURNAL INTEGRITY (9 triggers - Step 3.5.6)
// ----------------------------------------------------------------------------
const List<String> groupJournalIsolationTriggers = [
  // Trigger 31: Validasi Relasi Jurnal saat INSERT Dompet
  r"""
CREATE TRIGGER IF NOT EXISTS trg_validate_wallet_journal_insert
BEFORE INSERT ON wallets
FOR EACH ROW
BEGIN
  SELECT CASE
    WHEN (SELECT id FROM journal_contexts WHERE id = NEW.journal_id) IS NULL THEN
      RAISE(ABORT, 'WALLET_JOURNAL_NOT_FOUND: journal_id dompet tidak ditemukan dalam basis data.')
  END;
END;
""",
  // Trigger 32: Proteksi Immutabilitas Jurnal Dompet saat UPDATE
  r"""
CREATE TRIGGER IF NOT EXISTS trg_validate_wallet_journal_update
BEFORE UPDATE OF journal_id ON wallets
FOR EACH ROW
WHEN NEW.journal_id != OLD.journal_id
BEGIN
  SELECT CASE
    WHEN (SELECT id FROM journal_contexts WHERE id = NEW.journal_id) IS NULL THEN
      RAISE(ABORT, 'WALLET_JOURNAL_NOT_FOUND: journal_id dompet baru tidak ditemukan dalam basis data.')
    WHEN EXISTS (SELECT 1 FROM transactions WHERE wallet_id = OLD.id) THEN
      RAISE(ABORT, 'WALLET_JOURNAL_LOCKED: Jurnal dompet dilarang diubah karena telah memiliki riwayat transaksi.')
  END;
END;
""",
  // Trigger 33: Validasi Relasi Jurnal saat INSERT Kategori
  r"""
CREATE TRIGGER IF NOT EXISTS trg_validate_category_journal_insert
BEFORE INSERT ON categories
FOR EACH ROW
BEGIN
  SELECT CASE
    WHEN (SELECT id FROM journal_contexts WHERE id = NEW.journal_id) IS NULL THEN
      RAISE(ABORT, 'CATEGORY_JOURNAL_NOT_FOUND: journal_id kategori tidak ditemukan dalam basis data.')
  END;
END;
""",
  // Trigger 34: Proteksi Immutabilitas Jurnal Kategori saat UPDATE
  r"""
CREATE TRIGGER IF NOT EXISTS trg_validate_category_journal_update
BEFORE UPDATE OF journal_id ON categories
FOR EACH ROW
WHEN NEW.journal_id != OLD.journal_id
BEGIN
  SELECT CASE
    WHEN (SELECT id FROM journal_contexts WHERE id = NEW.journal_id) IS NULL THEN
      RAISE(ABORT, 'CATEGORY_JOURNAL_NOT_FOUND: journal_id kategori baru tidak ditemukan dalam basis data.')
    WHEN EXISTS (SELECT 1 FROM transactions WHERE category_id = OLD.id) THEN
      RAISE(ABORT, 'CATEGORY_JOURNAL_LOCKED: Jurnal kategori dilarang diubah karena telah dirujuk oleh transaksi.')
  END;
END;
""",
  // Trigger 35: Validasi Integritas Transaksi-Dompet saat INSERT
  r"""
CREATE TRIGGER IF NOT EXISTS trg_validate_tx_wallet_journal_insert
BEFORE INSERT ON transactions
FOR EACH ROW
WHEN NEW.wallet_id IS NOT NULL
BEGIN
  SELECT CASE
    WHEN (SELECT journal_id FROM wallets WHERE id = NEW.wallet_id) != NEW.journal_id THEN
      RAISE(ABORT, 'TX_WALLET_JOURNAL_MISMATCH: Dompet transaksi wajib dimiliki oleh jurnal yang sama dengan transaksi.')
    WHEN (SELECT is_archived FROM wallets WHERE id = NEW.wallet_id) = 1 THEN
      RAISE(ABORT, 'TX_WALLET_ARCHIVED: Tidak dapat mencatat transaksi pada dompet yang telah diarsipkan.')
  END;
END;
""",
  // Trigger 36: Validasi Integritas Transaksi-Dompet saat UPDATE
  r"""
CREATE TRIGGER IF NOT EXISTS trg_validate_tx_wallet_journal_update
BEFORE UPDATE OF wallet_id, journal_id ON transactions
FOR EACH ROW
WHEN NEW.wallet_id IS NOT NULL
BEGIN
  SELECT CASE
    WHEN (SELECT journal_id FROM wallets WHERE id = NEW.wallet_id) != NEW.journal_id THEN
      RAISE(ABORT, 'TX_WALLET_JOURNAL_MISMATCH: Dompet transaksi wajib dimiliki oleh jurnal yang sama dengan transaksi.')
    WHEN (SELECT is_archived FROM wallets WHERE id = NEW.wallet_id) = 1 THEN
      RAISE(ABORT, 'TX_WALLET_ARCHIVED: Tidak dapat mencatat transaksi pada dompet yang telah diarsipkan.')
  END;
END;
""",
  // Trigger 37: Validasi Integritas Transaksi-Kategori saat INSERT
  r"""
CREATE TRIGGER IF NOT EXISTS trg_validate_tx_category_journal_insert
BEFORE INSERT ON transactions
FOR EACH ROW
WHEN NEW.category_id IS NOT NULL
BEGIN
  SELECT CASE
    WHEN (SELECT journal_id FROM categories WHERE id = NEW.category_id) != NEW.journal_id THEN
      RAISE(ABORT, 'TX_CATEGORY_JOURNAL_MISMATCH: Kategori transaksi wajib dimiliki oleh jurnal yang sama dengan transaksi.')
  END;
END;
""",
  // Trigger 38: Validasi Integritas Transaksi-Kategori saat UPDATE
  r"""
CREATE TRIGGER IF NOT EXISTS trg_validate_tx_category_journal_update
BEFORE UPDATE OF category_id, journal_id ON transactions
FOR EACH ROW
WHEN NEW.category_id IS NOT NULL
BEGIN
  SELECT CASE
    WHEN (SELECT journal_id FROM categories WHERE id = NEW.category_id) != NEW.journal_id THEN
      RAISE(ABORT, 'TX_CATEGORY_JOURNAL_MISMATCH: Kategori transaksi wajib dimiliki oleh jurnal yang sama dengan transaksi.')
  END;
END;
""",
  // Trigger 39: Proteksi Penghapusan Jurnal Fisik jika Memiliki Entitas Terkait
  r"""
CREATE TRIGGER IF NOT EXISTS trg_block_journal_delete_with_entities
BEFORE DELETE ON journal_contexts
FOR EACH ROW
BEGIN
  SELECT CASE
    WHEN EXISTS (SELECT 1 FROM wallets WHERE journal_id = OLD.id) THEN
      RAISE(ABORT, 'JOURNAL_DELETE_RESTRICT_WALLETS: Jurnal tidak dapat dihapus karena masih memiliki dompet.')
    WHEN EXISTS (SELECT 1 FROM categories WHERE journal_id = OLD.id) THEN
      RAISE(ABORT, 'JOURNAL_DELETE_RESTRICT_CATEGORIES: Jurnal tidak dapat dihapus karena masih memiliki kategori.')
    WHEN EXISTS (SELECT 1 FROM transactions WHERE journal_id = OLD.id) THEN
      RAISE(ABORT, 'JOURNAL_DELETE_RESTRICT_TRANSACTIONS: Jurnal tidak dapat dihapus karena masih memiliki riwayat transaksi.')
  END;
END;
""",
];

// ----------------------------------------------------------------------------
// ALL 39 TRIGGERS IN CANONICAL INSTALLATION ORDER (Step 3.5.6)
// ----------------------------------------------------------------------------
const List<String> allTriggers = [
  ...groupATriggers,
  ...groupBTriggers,
  ...groupCTriggers,
  ...groupDTriggers,
  ...groupETriggers,
  ...groupJournalIsolationTriggers,
];

// Backward compatibility alias:
const List<String> all30Triggers = allTriggers;

/// Memasang seluruh database triggers ke dalam database SQLite secara aman dan idempoten.
Future<void> installDatabaseTriggers(Future<void> Function(String sql) executeSql) async {
  for (final triggerSql in allTriggers) {
    final idempotentSql = triggerSql.contains('CREATE TRIGGER IF NOT EXISTS')
        ? triggerSql
        : triggerSql.replaceFirst('CREATE TRIGGER', 'CREATE TRIGGER IF NOT EXISTS');
    await executeSql(idempotentSql);
  }
}
