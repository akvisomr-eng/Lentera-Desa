-- 4. Keuangan desa
-- ============================================================

create policy budget_years_select on public.budget_years for select
    using (public.can_access_village(village_id));

create policy budget_years_insert on public.budget_years for insert
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy budget_years_update on public.budget_years for update
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]));

create policy budget_lines_select on public.budget_lines for select
    using (public.can_access_village(village_id));

create policy budget_lines_insert on public.budget_lines for insert
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy budget_lines_update on public.budget_lines for update
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy budget_lines_delete on public.budget_lines for delete
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy vendors_select on public.vendors for select
    using (public.has_village_role(village_id, array['bendahara','sekretaris_desa','verifikator','kepala_desa','auditor']::public.village_role[]));

create policy vendors_insert on public.vendors for insert
    with check (public.has_village_role(village_id, array['bendahara','sekretaris_desa']::public.village_role[]));

create policy vendors_update on public.vendors for update
    using (public.has_village_role(village_id, array['bendahara','sekretaris_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['bendahara','sekretaris_desa']::public.village_role[]));

create policy vendors_delete on public.vendors for delete
    using (public.has_village_role(village_id, array['admin_desa']::public.village_role[]));

-- transaksi hanya bisa diubah bendahara, hanya selama masih draf, dan hanya miliknya sendiri.
-- Tidak ada kebijakan DELETE: pembatalan lewat status 'dibatalkan'.
create policy transactions_update on public.transactions for update
    using (public.tx_is_my_draft(id)
        and public.has_village_role(village_id, array['bendahara']::public.village_role[]))
    with check (public.has_village_role(village_id, array['bendahara']::public.village_role[])
        and requested_by = auth.uid()
        and status in ('draf','diajukan'));

create policy transaction_lines_select on public.transaction_lines for select
    using (exists (select 1 from public.transactions t where t.id = transaction_lines.transaction_id));

create policy transaction_lines_insert on public.transaction_lines for insert
    with check (public.tx_is_my_draft(transaction_id));

create policy transaction_lines_update on public.transaction_lines for update
    using (public.tx_is_my_draft(transaction_id))
    with check (public.tx_is_my_draft(transaction_id));

create policy transaction_lines_delete on public.transaction_lines for delete
    using (public.tx_is_my_draft(transaction_id));

create policy transaction_attachments_select on public.transaction_attachments for select
    using (exists (select 1 from public.transactions t where t.id = transaction_attachments.transaction_id));

create policy transaction_attachments_insert on public.transaction_attachments for insert
    with check (public.tx_is_my_draft(transaction_id) and uploaded_by = auth.uid());

-- Lampiran bersifat bukti: setelah transaksi diajukan tidak boleh dihapus.
create policy transaction_attachments_delete on public.transaction_attachments for delete
    using (public.tx_is_my_draft(transaction_id));

create policy approvals_select on public.approvals for select
    using (exists (select 1 from public.transactions t where t.id = approvals.transaction_id));

-- Trigger trg_sod tetap menjadi penjaga terakhir: pemohon != penyetuju.
create policy approvals_insert on public.approvals for insert
    with check (approver_id = auth.uid()
        and exists (select 1 from public.transactions t
                    where t.id = approvals.transaction_id
                      and t.status in ('diajukan','disetujui')
                      and public.has_village_role(t.village_id, array['verifikator','kepala_desa']::public.village_role[])));

-- ledger_entries: TIDAK ada kebijakan INSERT/UPDATE/DELETE.
-- Posting jurnal hanya melalui fungsi security definer (v0.3) sehingga hash chain utuh.

-- ============================================================
-- 5. Tata kelola: proyek, bukti, usulan, musyawarah
-- ============================================================

create policy projects_select on public.projects for select
    using (public.can_access_village(village_id));

create policy projects_insert on public.projects for insert
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy projects_update on public.projects for update
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]));

create policy projects_delete on public.projects for delete
    using (public.has_village_role(village_id, array['admin_desa']::public.village_role[]));

create policy evidence_select on public.evidence for select
    using (public.can_access_village(village_id));

create policy evidence_insert on public.evidence for insert
    with check (uploaded_by = auth.uid()
        and (public.has_village_role(village_id, array['kader','tutor','admin_desa','sekretaris_desa']::public.village_role[])
             or public.is_village_resident(village_id)));

create policy evidence_delete on public.evidence for delete
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy citizen_confirmations_select on public.citizen_confirmations for select
    using (public.is_my_resident(resident_id)
        or exists (select 1 from public.projects p
                   where p.id = citizen_confirmations.project_id
                     and public.is_village_member(p.village_id)));

create policy citizen_confirmations_insert on public.citizen_confirmations for insert
    with check (public.is_my_resident(resident_id));

-- proposals_select sudah ada di v0.1. Warga hanya boleh mengusulkan atas namanya sendiri.
create policy proposals_insert on public.proposals for insert
    with check (public.is_my_resident(proposer_id));

create policy proposals_update_self on public.proposals for update
    using (public.is_my_resident(proposer_id) and status = 'diajukan')
    with check (public.is_my_resident(proposer_id) and status in ('diajukan','didukung'));

create policy proposals_update_staff on public.proposals for update
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa','bpd']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa','bpd']::public.village_role[]));

create policy proposal_supports_select on public.proposal_supports for select
    using (public.is_my_resident(resident_id)
        or exists (select 1 from public.proposals p
                   where p.id = proposal_supports.proposal_id
                     and public.can_access_village(p.village_id)));

create policy proposal_supports_insert on public.proposal_supports for insert
    with check (public.is_my_resident(resident_id));

create policy proposal_supports_delete on public.proposal_supports for delete
    using (public.is_my_resident(resident_id));

create policy meetings_select on public.meetings for select
    using (public.can_access_village(village_id));

create policy meetings_insert on public.meetings for insert
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy meetings_update on public.meetings for update
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy votes_select on public.votes for select
    using (public.is_my_resident(resident_id)
        or exists (select 1 from public.meetings m
                   where m.id = votes.meeting_id and public.is_village_member(m.village_id)));

-- Satu warga satu suara per usulan (primary key), hanya di musyawarah desanya sendiri.
create policy votes_insert on public.votes for insert
    with check (public.is_my_resident(resident_id)
        and exists (select 1 from public.meetings m
                    where m.id = votes.meeting_id
                      and public.is_village_resident(m.village_id)));

create policy minutes_select on public.minutes for select
    using (exists (select 1 from public.meetings m
                   where m.id = minutes.meeting_id and public.can_access_village(m.village_id)));

create policy minutes_insert on public.minutes for insert
    with check (created_by = auth.uid()
        and exists (select 1 from public.meetings m
                    where m.id = minutes.meeting_id
                      and public.has_village_role(m.village_id, array['admin_desa','sekretaris_desa']::public.village_role[])));

-- ============================================================
-- 6. Pengawasan, AI, indikator, sinkronisasi, notifikasi, persetujuan data
-- ============================================================

create policy anomaly_rules_select on public.anomaly_rules for select
    using (village_id is null
        or public.has_village_role(village_id, array['verifikator','auditor','bendahara','kepala_desa','admin_desa']::public.village_role[]));

create policy anomaly_rules_write on public.anomaly_rules for all
    using (village_id is not null
        and public.has_village_role(village_id, array['admin_desa']::public.village_role[]))
    with check (village_id is not null
        and public.has_village_role(village_id, array['admin_desa']::public.village_role[]));

-- anomali dibuat mesin (service_role); manusia hanya meninjau hasilnya.
create policy anomaly_flags_select on public.anomaly_flags for select
    using (public.has_village_role(village_id, array['verifikator','auditor','bendahara','kepala_desa','admin_desa']::public.village_role[]));

create policy anomaly_flags_update on public.anomaly_flags for update
    using (public.has_village_role(village_id, array['auditor','verifikator']::public.village_role[]))
    with check (public.has_village_role(village_id, array['auditor','verifikator']::public.village_role[])
        and reviewed_by = auth.uid());

-- saran AI selalu melewati manusia: ada yang meninjau sebelum dipakai.
create policy ai_suggestions_select on public.ai_suggestions for select
    using (public.has_village_role(village_id, array['admin_desa','kepala_desa','kepala_pkbm','sekretaris_desa']::public.village_role[]));

create policy ai_suggestions_update on public.ai_suggestions for update
    using (public.has_village_role(village_id, array['admin_desa','kepala_desa','kepala_pkbm']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','kepala_desa','kepala_pkbm']::public.village_role[])
        and reviewed_by = auth.uid()
        and status in ('diterima','ditolak'));

create policy indicators_select on public.indicators for select
    using (public.can_access_village(village_id));

create policy indicators_insert on public.indicators for insert
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy indicators_update on public.indicators for update
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

-- audit_logs ditulis oleh trigger security definer; tidak ada kebijakan tulis.
create policy audit_logs_no_write on public.audit_logs for update using (false);

-- Perangkat lapangan (staf) mengunggah event sinkronisasi offline.
create policy sync_events_insert on public.sync_events for insert
    with check (public.is_village_member(village_id));

create policy sync_events_select on public.sync_events for select
    using (public.has_village_role(village_id, array['admin_desa','auditor']::public.village_role[]));

create policy notifications_select on public.notifications for select
    using (user_id = auth.uid());

create policy notifications_update on public.notifications for update
    using (user_id = auth.uid())
    with check (user_id = auth.uid());

create policy notifications_insert on public.notifications for insert
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','bendahara','kepala_pkbm']::public.village_role[]));

create policy consent_records_select on public.consent_records for select
    using (public.is_my_resident(resident_id)
        or exists (select 1 from public.residents r
                   where r.id = consent_records.resident_id
                     and public.has_village_role(r.village_id, array['admin_desa','kepala_pkbm']::public.village_role[])));

create policy consent_records_insert on public.consent_records for insert
    with check (public.is_my_resident(resident_id));
