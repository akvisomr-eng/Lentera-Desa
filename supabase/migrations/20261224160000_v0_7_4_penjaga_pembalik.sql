-- v0.7.4 — Penjaga baris pembalik di tingkat tabel
--
-- Ditemukan saat menguji v0.7.2/v0.7.3: `credit_reverse()` memang menolak
-- membalik entri pembalik, tetapi penjagaan itu hanya ada di dalam fungsi.
-- Siapa pun yang menulis langsung ke tabel (pemilik skema, migrasi, impor)
-- masih bisa membuat:
--   * pembalik yang menunjuk entri pembalik lain (koreksi berlapis tanpa ujung);
--   * pembalik yang menunjuk pendaftaran/kompetensi ORANG LAIN — ini yang paling
--     berbahaya: SKK peserta A bisa "dinetralkan" oleh baris milik peserta B;
--   * pembalik dengan nilai yang tidak sama dengan kebalikan entri aslinya.
--
-- Trigger ini menutup ketiganya di tingkat basis data, bukan hanya di RPC.

begin;

create or replace function public.credit_ledger_check_pembalik()
returns trigger
language plpgsql
as $$
declare
    v_asli public.credit_ledger;
begin
    if new.pembalik_dari is null then
        return new;
    end if;

    select * into v_asli from public.credit_ledger cl where cl.id = new.pembalik_dari;
    if not found then
        raise exception 'Entri yang hendak dibalik tidak ditemukan' using errcode = 'P0002';
    end if;

    if v_asli.pembalik_dari is not null then
        raise exception 'Pembalik tidak boleh menunjuk entri pembalik'
            using errcode = '22023';
    end if;

    if v_asli.enrollment_id <> new.enrollment_id
       or v_asli.competency_id <> new.competency_id
       or v_asli.village_id <> new.village_id then
        raise exception 'Pembalik harus menunjuk entri dengan pendaftaran, kompetensi, dan desa yang sama'
            using errcode = '22023';
    end if;

    if new.skk <> -v_asli.skk then
        raise exception 'Nilai pembalik harus kebalikan tepat dari entri asli (% ≠ %)',
            new.skk, -v_asli.skk using errcode = '22023';
    end if;

    return new;
end $$;

drop trigger if exists credit_ledger_cek_pembalik on public.credit_ledger;
create trigger credit_ledger_cek_pembalik
    before insert or update on public.credit_ledger
    for each row execute function public.credit_ledger_check_pembalik();

commit;
