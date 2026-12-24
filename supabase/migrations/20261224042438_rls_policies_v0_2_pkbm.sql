-- 3. PKBM: program, kelas, pendaftaran, kehadiran, penilaian, sertifikat
-- ============================================================

create policy learning_programs_select on public.learning_programs for select
    using (public.can_access_village(village_id));

create policy learning_programs_insert on public.learning_programs for insert
    with check (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy learning_programs_update on public.learning_programs for update
    using (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy learning_programs_delete on public.learning_programs for delete
    using (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

-- Kompetensi dengan village_id null adalah katalog nasional: boleh dibaca semua pengguna.
create policy competencies_select on public.competencies for select
    using (village_id is null or public.can_access_village(village_id));

create policy competencies_insert on public.competencies for insert
    with check (village_id is not null
        and public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy competencies_update on public.competencies for update
    using (village_id is not null
        and public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]))
    with check (village_id is not null
        and public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy courses_select on public.courses for select
    using (public.can_access_village(village_id));

create policy courses_insert on public.courses for insert
    with check (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy courses_update on public.courses for update
    using (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy courses_delete on public.courses for delete
    using (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy course_competencies_select on public.course_competencies for select
    using (exists (select 1 from public.courses c
                   where c.id = course_competencies.course_id
                     and public.can_access_village(c.village_id)));

create policy course_competencies_insert on public.course_competencies for insert
    with check (exists (select 1 from public.courses c
                        where c.id = course_competencies.course_id
                          and public.has_village_role(c.village_id, array['kepala_pkbm','admin_desa']::public.village_role[])));

create policy course_competencies_delete on public.course_competencies for delete
    using (exists (select 1 from public.courses c
                   where c.id = course_competencies.course_id
                     and public.has_village_role(c.village_id, array['kepala_pkbm','admin_desa']::public.village_role[])));

-- enrollments_select sudah ada di v0.1.
create policy enrollments_insert on public.enrollments for insert
    with check (public.has_village_role(village_id, array['kepala_pkbm','kader','tutor']::public.village_role[]));

create policy enrollments_update on public.enrollments for update
    using (public.has_village_role(village_id, array['kepala_pkbm','tutor']::public.village_role[]))
    with check (public.has_village_role(village_id, array['kepala_pkbm','tutor']::public.village_role[]));

create policy enrollments_delete on public.enrollments for delete
    using (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy attendance_records_select on public.attendance_records for select
    using (public.has_village_role(village_id, array['kepala_pkbm','tutor','kader']::public.village_role[])
        or exists (select 1 from public.enrollments e
                   join public.residents r on r.id = e.resident_id
                   where e.id = attendance_records.enrollment_id and r.user_id = auth.uid()));

create policy attendance_records_insert on public.attendance_records for insert
    with check (public.has_village_role(village_id, array['kepala_pkbm','tutor','kader']::public.village_role[])
        and recorded_by = auth.uid());

create policy attendance_records_update on public.attendance_records for update
    using (public.has_village_role(village_id, array['kepala_pkbm','tutor','kader']::public.village_role[])
        and recorded_by = auth.uid())
    with check (public.has_village_role(village_id, array['kepala_pkbm','tutor','kader']::public.village_role[])
        and recorded_by = auth.uid());

create policy attendance_records_delete on public.attendance_records for delete
    using (public.has_village_role(village_id, array['kepala_pkbm']::public.village_role[]));

create policy assessments_select on public.assessments for select
    using (public.has_village_role(village_id, array['kepala_pkbm','tutor','kader']::public.village_role[])
        or exists (select 1 from public.enrollments e
                   join public.residents r on r.id = e.resident_id
                   where e.id = assessments.enrollment_id and r.user_id = auth.uid()));

create policy assessments_insert on public.assessments for insert
    with check (public.has_village_role(village_id, array['kepala_pkbm','tutor']::public.village_role[])
        and created_by = auth.uid());

create policy assessments_update on public.assessments for update
    using (public.has_village_role(village_id, array['kepala_pkbm','tutor']::public.village_role[]))
    with check (public.has_village_role(village_id, array['kepala_pkbm','tutor']::public.village_role[]));

create policy assessment_scores_select on public.assessment_scores for select
    using (exists (select 1 from public.assessments a
                   where a.id = assessment_scores.assessment_id
                     and (public.has_village_role(a.village_id, array['kepala_pkbm','tutor','kader']::public.village_role[])
                          or exists (select 1 from public.enrollments e
                                     join public.residents r on r.id = e.resident_id
                                     where e.id = a.enrollment_id and r.user_id = auth.uid()))));

create policy assessment_scores_insert on public.assessment_scores for insert
    with check (exists (select 1 from public.assessments a
                        where a.id = assessment_scores.assessment_id
                          and public.has_village_role(a.village_id, array['kepala_pkbm','tutor']::public.village_role[])));

create policy assessment_scores_update on public.assessment_scores for update
    using (exists (select 1 from public.assessments a
                   where a.id = assessment_scores.assessment_id
                     and public.has_village_role(a.village_id, array['kepala_pkbm','tutor']::public.village_role[])))
    with check (exists (select 1 from public.assessments a
                        where a.id = assessment_scores.assessment_id
                          and public.has_village_role(a.village_id, array['kepala_pkbm','tutor']::public.village_role[])));

create policy portfolio_items_select on public.portfolio_items for select
    using (public.is_my_resident(resident_id)
        or public.has_village_role(village_id, array['kepala_pkbm','tutor','kader','admin_desa']::public.village_role[]));

create policy portfolio_items_insert on public.portfolio_items for insert
    with check (public.is_my_resident(resident_id)
        or public.has_village_role(village_id, array['kepala_pkbm','tutor','kader']::public.village_role[]));

create policy portfolio_items_update on public.portfolio_items for update
    using (public.is_my_resident(resident_id)
        or public.has_village_role(village_id, array['kepala_pkbm','tutor']::public.village_role[]))
    with check (public.is_my_resident(resident_id)
        or public.has_village_role(village_id, array['kepala_pkbm','tutor']::public.village_role[]));

create policy portfolio_items_delete on public.portfolio_items for delete
    using (public.is_my_resident(resident_id)
        or public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

-- credentials_select sudah ada di v0.1. Sertifikat tidak bisa dihapus, hanya dicabut.
create policy credentials_insert on public.credentials for insert
    with check (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[])
        and issued_by = auth.uid());

create policy credentials_update on public.credentials for update
    using (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

-- Verifikasi publik: siapa pun (termasuk anon) boleh mencatat percobaan verifikasi.
create policy verification_requests_insert on public.verification_requests for insert
    with check (true);

create policy verification_requests_select on public.verification_requests for select
    using (exists (select 1 from public.credentials c
                   where c.id = verification_requests.credential_id
                     and public.has_village_role(c.village_id, array['kepala_pkbm','admin_desa','auditor']::public.village_role[])));
