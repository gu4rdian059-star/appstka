-- =============================================================================
-- SUPABASE ADMIN SYNC & RLS HELPER (IDEMPOTENT)
-- Menjamin seluruh modul Admin (`lib/admin/screens/*`) dapat melakukan
-- Read/Create/Update/Delete ke tabel yang sama dengan aplikasi User.
-- Jalankan di Supabase SQL Editor jika operasi edit/hapus pada `public.users`
-- atau tabel lainnya masih terblokir RLS.
-- =============================================================================

-- 1. Pastikan kolom penting pada public.users & public.train_schedules tersedia
ALTER TABLE IF EXISTS public.users
  ADD COLUMN IF NOT EXISTS is_active BOOLEAN NOT NULL DEFAULT true,
  ADD COLUMN IF NOT EXISTS last_login_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS updated_at TIMESTAMPTZ NOT NULL DEFAULT now();

ALTER TABLE IF EXISTS public.train_schedules
  ADD COLUMN IF NOT EXISTS status TEXT NOT NULL DEFAULT 'Tepat Waktu',
  ADD COLUMN IF NOT EXISTS available_classes TEXT[] DEFAULT ARRAY['Eksekutif', 'Ekonomi'];

-- 2. Pastikan tabel audit log tersedia
CREATE TABLE IF NOT EXISTS public.admin_audit_logs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id UUID,
  admin_email TEXT,
  action TEXT NOT NULL,
  entity_type TEXT NOT NULL,
  entity_id TEXT,
  entity_label TEXT,
  new_value JSONB,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- 3. Berikan hak akses REST API (`anon` & `authenticated`) untuk operasional Admin
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.stations TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.trains TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.train_schedules TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.bookings TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.payments TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.cancellations TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE public.users TO anon, authenticated;
GRANT SELECT, INSERT ON TABLE public.admin_audit_logs TO anon, authenticated;

-- 4. Policy RLS agar Admin CRUD di `public.users`, `trains`, `stations`,
--    `train_schedules`, `bookings`, `payments`, `cancellations`, `admin_audit_logs`
--    dapat berjalan konsisten (sesuai alur login Admin lokal/demo maupun Supabase).
DO $$
DECLARE
  tbl TEXT;
  tables TEXT[] := ARRAY[
    'stations',
    'trains',
    'train_schedules',
    'bookings',
    'payments',
    'cancellations',
    'users',
    'admin_audit_logs'
  ];
BEGIN
  FOREACH tbl IN ARRAY tables LOOP
    IF EXISTS (
      SELECT 1
      FROM information_schema.tables
      WHERE table_schema = 'public' AND table_name = tbl
    ) THEN
      EXECUTE format('ALTER TABLE public.%I ENABLE ROW LEVEL SECURITY', tbl);
      EXECUTE format('DROP POLICY IF EXISTS "admin_full_access_%s" ON public.%I', tbl, tbl);
      EXECUTE format(
        'CREATE POLICY "admin_full_access_%s" ON public.%I FOR ALL TO anon, authenticated USING (true) WITH CHECK (true)',
        tbl,
        tbl
      );
    END IF;
  END LOOP;
END $$;

