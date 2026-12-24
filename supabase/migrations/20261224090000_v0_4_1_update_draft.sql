-- Lentera Desa — v0.4.1
-- Setelah jalur UPDATE langsung ditutup di v0.4, bendahara tetap perlu memperbaiki
-- draf yang salah ketik sebelum diajukan. RPC ini mengisi kekosongan itu.

create or replace function public.transaction_update_draft(
    p_transaction_id uuid,
    p_uraian text default null,
    p_nilai numeric default null,
    p_tanggal date default null,
    p_vendor_id uuid default null,
    p_alasan_lebih_pagu text default null
)
returns public.transactions
language plpgsql security definer set search_path = public as $$
declare
    v_tx public.transactions;
begin
    if auth.uid() is null then
        raise exception 'Harus login' using errcode = '28000';
    end if;

    select * into v_tx from public.transactions t where t.id = p_transaction_id;
    if not found then
        raise exception 'Transaksi tidak ditemukan' using errcode = 'P0002';
    end if;
    if v_tx.requested_by <> auth.uid() or v_tx.status <> 'draf' then
        raise exception 'Hanya pemohon yang boleh memperbaiki draf' using errcode = '42501';
    end if;
    if p_nilai is not null and p_nilai <= 0 then
        raise exception 'Nilai transaksi harus lebih dari nol' using errcode = '22023';
    end if;
    if p_uraian is not null and length(trim(p_uraian)) < 3 then
        raise exception 'Uraian wajib diisi' using errcode = '22023';
    end if;
    if p_vendor_id is not null and not exists (
        select 1 from public.vendors v where v.id = p_vendor_id and v.village_id = v_tx.village_id
    ) then
        raise exception 'Vendor bukan milik desa ini' using errcode = '42501';
    end if;

    update public.transactions
       set uraian = coalesce(nullif(trim(p_uraian), ''), uraian),
           nilai = coalesce(p_nilai, nilai),
           tanggal = coalesce(p_tanggal, tanggal),
           vendor_id = coalesce(p_vendor_id, vendor_id),
           alasan_lebih_pagu = coalesce(nullif(trim(p_alasan_lebih_pagu), ''), alasan_lebih_pagu),
           catatan_status = 'Diperbaiki pemohon pada ' || to_char(now(), 'YYYY-MM-DD HH24:MI')
     where id = p_transaction_id
    returning * into v_tx;

    return v_tx;
end $$;

grant execute on function public.transaction_update_draft(uuid, text, numeric, date, uuid, text) to authenticated;
