-- cek_keadaan.sql — potret keadaan database + pagar pemeriksaan
-- psql "$DATABASE_URL" -f tests/cek_keadaan.sql
--
-- Dijalankan sesudah uji/skrip apa pun yang mematikan trigger (mis. pembersihan
-- data uji dengan `disable trigger credit_ledger_no_mutation`). Pernah terjadi:
-- trigger append-only tertinggal NONAKTIF karena pembersihan lupa menyalakannya
-- kembali. Berkas ini menolak keadaan seperti itu.

do $$
declare
    mati text;
begin
    select string_agg(tgname, ', ') into mati
      from pg_trigger
     where tgrelid = 'public.credit_ledger'::regclass
       and not tgisinternal
       and tgenabled <> 'O';

    if mati is not null then
        raise exception 'TRIGGER WAJIB MENYALA TETAPI NONAKTIF: %', mati;
    end if;

    select string_agg(tgname, ', ') into mati
      from pg_trigger
     where tgrelid = 'public.audit_logs'::regclass
       and not tgisinternal
       and tgenabled <> 'O';
    if mati is not null then
        raise exception 'TRIGGER audit_logs NONAKTIF: %', mati;
    end if;
end $$;

select
    (select count(*) from pg_tables where schemaname = 'public')                                as tabel,
    (select count(*) from pg_tables t
      where t.schemaname = 'public' and not exists (
            select 1 from pg_policies p where p.schemaname = t.schemaname and p.tablename = t.tablename))
                                                                                               as tabel_tanpa_rls,
    (select count(*) from pg_policies where schemaname = 'public')                             as kebijakan,
    (select count(*) from pg_views where schemaname = 'public')                                as view,
    (select count(*) from pg_proc p join pg_namespace n on n.oid = p.pronamespace
      where n.nspname = 'public')                                                              as fungsi_public,
    (select count(*) from supabase_migrations.schema_migrations)                               as migrasi,
    (select max(version) from supabase_migrations.schema_migrations)                           as migrasi_terakhir,
    (select count(*) from public.credit_ledger)                                                as buku_kredit,
    (select count(*) from public.credit_ledger where pembalik_dari is not null)                as entri_pembalik,
    (select string_agg(tgname, ', ' order by tgname) from pg_trigger
      where tgrelid = 'public.credit_ledger'::regclass and not tgisinternal and tgenabled = 'O') as trigger_kredit_menyala;

-- Riwayat migrasi harus sama dengan nama berkas di repo (jalur 14 digit).
select version, name
  from supabase_migrations.schema_migrations
 order by version;
