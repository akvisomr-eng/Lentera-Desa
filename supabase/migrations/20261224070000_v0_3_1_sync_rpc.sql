-- Lentera Desa — v0.3.1
-- Mencatat event sinkronisasi secara idempoten tanpa bergantung pada RETURNING.
--
-- Alasan: PostgREST dengan Prefer: return=representation ikut mengevaluasi kebijakan
-- SELECT pada baris yang baru ditulis. Kebijakan baca sync_events sengaja sempit
-- (admin_desa/auditor), sehingga INSERT ... RETURNING dari perangkat lapangan ditolak
-- meski kebijakan INSERT lolos. Fungsi ini memindahkan pencatatan event ke dalam
-- security definer dan mengembalikan boolean: true = event baru, false = duplikat.

create or replace function public.sync_record_event(
    p_village uuid,
    p_device text,
    p_local_seq bigint,
    p_entitas text,
    p_payload jsonb
)
returns boolean
language plpgsql security definer set search_path = public as $$
declare
    v_n int;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk sinkronisasi' using errcode = '28000';
    end if;
    if not public.is_village_member(p_village) then
        raise exception 'Anda bukan staf desa ini' using errcode = '42501';
    end if;
    if p_device is null or length(trim(p_device)) = 0 then
        raise exception 'device_id wajib' using errcode = '22023';
    end if;

    insert into public.sync_events (village_id, device_id, local_seq, entitas, payload)
    values (p_village, trim(p_device), p_local_seq, p_entitas, p_payload)
    on conflict (device_id, local_seq) do nothing;

    get diagnostics v_n = row_count;
    return v_n > 0;
end $$;

grant execute on function public.sync_record_event(uuid, text, bigint, text, jsonb) to authenticated;
