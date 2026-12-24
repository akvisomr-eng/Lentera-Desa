-- 2. Data induk: desa, keanggotaan, keluarga, warga
-- ============================================================

create policy villages_update on public.villages for update
    using (public.has_village_role(id, array['admin_desa']::public.village_role[]))
    with check (public.has_village_role(id, array['admin_desa']::public.village_role[]));

-- Warga boleh melihat keanggotaannya sendiri; pengelola melihat semuanya.
create policy village_members_select_self on public.village_members for select
    using (user_id = auth.uid()
        or public.has_village_role(village_id, array['admin_desa','kepala_desa','auditor']::public.village_role[]));

-- Admin tidak boleh mengangkat/mencabut auditor (independensi pengawasan).
create policy village_members_insert on public.village_members for insert
    with check (public.has_village_role(village_id, array['admin_desa']::public.village_role[])
        and role <> 'auditor');

create policy village_members_update on public.village_members for update
    using (public.has_village_role(village_id, array['admin_desa']::public.village_role[])
        and role <> 'auditor')
    with check (public.has_village_role(village_id, array['admin_desa']::public.village_role[])
        and role <> 'auditor');

create policy village_members_delete on public.village_members for delete
    using (public.has_village_role(village_id, array['admin_desa']::public.village_role[])
        and role <> 'auditor');

create policy households_select on public.households for select
    using (public.is_village_member(village_id)
        or exists (select 1 from public.residents r
                   where r.household_id = households.id and r.user_id = auth.uid()));

create policy households_insert on public.households for insert
    with check (public.has_village_role(village_id, array['admin_desa','kader']::public.village_role[]));

create policy households_update on public.households for update
    using (public.has_village_role(village_id, array['admin_desa','kader']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','kader']::public.village_role[]));

create policy households_delete on public.households for delete
    using (public.has_village_role(village_id, array['admin_desa']::public.village_role[]));

-- residents_select sudah ada di v0.1 (diri sendiri / admin_desa / kepala_pkbm / kader).
-- Perubahan data pribadi oleh warga akan lewat RPC khusus agar kolom NIK tidak bisa diubah.
create policy residents_insert on public.residents for insert
    with check (public.has_village_role(village_id, array['admin_desa','kader']::public.village_role[]));

create policy residents_update on public.residents for update
    using (public.has_village_role(village_id, array['admin_desa','kader']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','kader']::public.village_role[]));

create policy household_members_select on public.household_members for select
    using (public.is_my_resident(resident_id)
        or exists (select 1 from public.households h
                   where h.id = household_members.household_id
                     and public.is_village_member(h.village_id)));

create policy household_members_insert on public.household_members for insert
    with check (exists (select 1 from public.households h
                        where h.id = household_members.household_id
                          and public.has_village_role(h.village_id, array['admin_desa','kader']::public.village_role[])));

create policy household_members_delete on public.household_members for delete
    using (exists (select 1 from public.households h
                   where h.id = household_members.household_id
                     and public.has_village_role(h.village_id, array['admin_desa','kader']::public.village_role[])));
