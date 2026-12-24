-- Lentera Desa — v0.5: PKBM sebagai sistem manajemen pembelajaran
-- Kurikulum berjenjang (modul → materi), bank soal (pilihan ganda / benar-salah /
-- jawaban singkat), ujian dengan penilaian otomatis, dan pelacakan kemajuan belajar.
--
-- Prinsip keamanan penting: KUNCI JAWABAN TIDAK PERNAH sampai ke perangkat peserta.
-- Tabel questions dan question_options hanya bisa dibaca staf; peserta menerima
-- naskah soal lewat fungsi quiz_paper() yang membuang kolom kunci dan benar.

create type public.lesson_kind as enum ('teks','video','tautan','berkas');
create type public.question_kind as enum ('pilihan_ganda','benar_salah','jawaban_singkat');
create type public.attempt_status as enum ('berjalan','selesai');

-- ------------------------------------------------------------
-- Jadwal pertemuan (menghubungkan kehadiran ke pertemuan tertentu)
-- ------------------------------------------------------------
create table if not exists public.course_sessions (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    course_id uuid not null references public.courses(id) on delete cascade,
    pertemuan_ke int not null check (pertemuan_ke > 0),
    tanggal date not null,
    topik text,
    tutor_id uuid references public.village_members(id) on delete set null,
    created_at timestamptz not null default now(),
    unique (course_id, pertemuan_ke)
);

alter table public.attendance_records
    add column if not exists session_id uuid references public.course_sessions(id) on delete set null;

-- ------------------------------------------------------------
-- Kurikulum: modul dan materi
-- ------------------------------------------------------------
create table if not exists public.modules (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    course_id uuid not null references public.courses(id) on delete cascade,
    urutan int not null check (urutan > 0),
    judul text not null,
    deskripsi text,
    created_at timestamptz not null default now(),
    unique (course_id, urutan)
);

create table if not exists public.lessons (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    module_id uuid not null references public.modules(id) on delete cascade,
    urutan int not null check (urutan > 0),
    judul text not null,
    jenis public.lesson_kind not null default 'teks',
    isi_md text,
    storage_path text,
    durasi_menit int check (durasi_menit is null or durasi_menit >= 0),
    wajib boolean not null default true,
    created_at timestamptz not null default now(),
    unique (module_id, urutan)
);

create table if not exists public.lesson_progress (
    lesson_id uuid not null references public.lessons(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    village_id uuid not null references public.villages(id) on delete cascade,
    status text not null default 'proses' check (status in ('belum','proses','selesai')),
    detik numeric(10,0) not null default 0 check (detik >= 0),
    updated_at timestamptz not null default now(),
    primary key (lesson_id, resident_id)
);

-- ------------------------------------------------------------
-- Bank soal dan ujian
-- ------------------------------------------------------------
create table if not exists public.quizzes (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    course_id uuid not null references public.courses(id) on delete cascade,
    module_id uuid references public.modules(id) on delete cascade,
    judul text not null,
    jenis text not null default 'latihan' check (jenis in ('latihan','ujian')),
    nilai_lulus numeric(5,2) not null default 70 check (nilai_lulus between 0 and 100),
    waktu_menit int check (waktu_menit is null or waktu_menit > 0),
    acak boolean not null default false,
    aktif boolean not null default true,
    created_at timestamptz not null default now()
);

create table if not exists public.questions (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    quiz_id uuid not null references public.quizzes(id) on delete cascade,
    urutan int not null check (urutan > 0),
    jenis public.question_kind not null default 'pilihan_ganda',
    pertanyaan text not null,
    skor numeric(5,2) not null default 1 check (skor > 0),
    kunci text,
    pembahasan text,
    unique (quiz_id, urutan)
);

create table if not exists public.question_options (
    id uuid primary key default gen_random_uuid(),
    question_id uuid not null references public.questions(id) on delete cascade,
    urutan int not null check (urutan > 0),
    teks text not null,
    benar boolean not null default false,
    unique (question_id, urutan)
);

create table if not exists public.quiz_attempts (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    quiz_id uuid not null references public.quizzes(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    started_at timestamptz not null default now(),
    submitted_at timestamptz,
    skor numeric(5,2),
    jumlah_benar int not null default 0,
    jumlah_soal int not null default 0,
    status public.attempt_status not null default 'berjalan'
);

create unique index if not exists quiz_attempts_satu_berjalan
    on public.quiz_attempts (quiz_id, resident_id) where status = 'berjalan';

create table if not exists public.attempt_answers (
    attempt_id uuid not null references public.quiz_attempts(id) on delete cascade,
    question_id uuid not null references public.questions(id) on delete cascade,
    option_id uuid references public.question_options(id) on delete set null,
    jawaban_text text,
    benar boolean,
    skor_didapat numeric(5,2) not null default 0,
    dijawab_pada timestamptz not null default now(),
    primary key (attempt_id, question_id)
);

-- ------------------------------------------------------------
-- Fungsi bantu
-- ------------------------------------------------------------
-- Warga yang terdaftar di salah satu kelas desa tersebut.
create or replace function public.is_enrolled_in_village(p_village uuid)
returns boolean language sql stable security definer set search_path = public as $$
    select exists (
        select 1 from public.enrollments e
        join public.residents r on r.id = e.resident_id
        where e.village_id = p_village and r.user_id = auth.uid()
    );
$$;

create or replace function public.is_staff_pkbm(p_village uuid)
returns boolean language sql stable security definer set search_path = public as $$
    select public.has_village_role(p_village,
        array['kepala_pkbm','tutor','kader','admin_desa']::public.village_role[]);
$$;

-- ------------------------------------------------------------
-- RLS
-- ------------------------------------------------------------
alter table public.course_sessions enable row level security;
alter table public.modules enable row level security;
alter table public.lessons enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.quizzes enable row level security;
alter table public.questions enable row level security;
alter table public.question_options enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.attempt_answers enable row level security;

-- pertemuan: dibaca warga desa, ditulis staf PKBM
create policy course_sessions_select on public.course_sessions for select
    using (public.can_access_village(village_id));
create policy course_sessions_write on public.course_sessions for all
    using (public.is_staff_pkbm(village_id)) with check (public.is_staff_pkbm(village_id));

-- modul: dibaca peserta kelas & staf, ditulis staf PKBM
create policy modules_select on public.modules for select
    using (public.is_staff_pkbm(village_id) or public.is_enrolled_in_village(village_id));
create policy modules_write on public.modules for all
    using (public.is_staff_pkbm(village_id)) with check (public.is_staff_pkbm(village_id));

create policy lessons_select on public.lessons for select
    using (public.is_staff_pkbm(village_id) or public.is_enrolled_in_village(village_id));
create policy lessons_write on public.lessons for all
    using (public.is_staff_pkbm(village_id)) with check (public.is_staff_pkbm(village_id));

-- kemajuan belajar: milik peserta sendiri; staf boleh membaca
create policy lesson_progress_select on public.lesson_progress for select
    using (public.is_my_resident(resident_id) or public.has_village_role(village_id,
        array['kepala_pkbm','tutor','kader','admin_desa']::public.village_role[]));
create policy lesson_progress_write on public.lesson_progress for all
    using (public.is_my_resident(resident_id)) with check (public.is_my_resident(resident_id));

-- kuis: peserta hanya melihat yang aktif
create policy quizzes_select on public.quizzes for select
    using (public.is_staff_pkbm(village_id)
        or (aktif and public.is_enrolled_in_village(village_id)));
create policy quizzes_write on public.quizzes for all
    using (public.is_staff_pkbm(village_id)) with check (public.is_staff_pkbm(village_id));

-- KUNCI JAWABAN: hanya staf. Peserta memakai quiz_paper().
create policy questions_staff_only on public.questions for all
    using (public.is_staff_pkbm(village_id)) with check (public.is_staff_pkbm(village_id));
create policy question_options_staff_only on public.question_options for all
    using (exists (select 1 from public.questions q
                   where q.id = question_options.question_id and public.is_staff_pkbm(q.village_id)))
    with check (exists (select 1 from public.questions q
                        where q.id = question_options.question_id and public.is_staff_pkbm(q.village_id)));

-- percobaan: peserta melihat miliknya, staf melihat desanya; tulis hanya lewat RPC
create policy quiz_attempts_select on public.quiz_attempts for select
    using (public.is_my_resident(resident_id) or public.is_staff_pkbm(village_id));
create policy attempt_answers_select on public.attempt_answers for select
    using (exists (select 1 from public.quiz_attempts a
                   where a.id = attempt_answers.attempt_id
                     and (public.is_my_resident(a.resident_id) or public.is_staff_pkbm(a.village_id))));

-- ------------------------------------------------------------
-- RPC: naskah soal tanpa kunci jawaban
-- ------------------------------------------------------------
create or replace function public.quiz_paper(p_quiz_id uuid)
returns jsonb
language plpgsql stable security definer set search_path = public as $$
declare
    v_q public.quizzes;
    v_hasil jsonb;
begin
    select * into v_q from public.quizzes z where z.id = p_quiz_id;
    if not found then
        raise exception 'Kuis tidak ditemukan' using errcode = 'P0002';
    end if;
    if not (public.is_staff_pkbm(v_q.village_id) or public.is_enrolled_in_village(v_q.village_id)) then
        raise exception 'Anda tidak terdaftar pada desa ini' using errcode = '42501';
    end if;
    if not v_q.aktif and not public.is_staff_pkbm(v_q.village_id) then
        raise exception 'Kuis sedang tidak dibuka' using errcode = '42501';
    end if;

    select jsonb_build_object(
        'kuis', jsonb_build_object(
            'id', v_q.id, 'judul', v_q.judul, 'jenis', v_q.jenis,
            'nilai_lulus', v_q.nilai_lulus, 'waktu_menit', v_q.waktu_menit),
        'soal', coalesce(jsonb_agg(jsonb_build_object(
            'id', s.id, 'urutan', s.urutan, 'jenis', s.jenis,
            'pertanyaan', s.pertanyaan, 'skor', s.skor,
            'opsi', coalesce(s.opsi, '[]'::jsonb)) order by s.urutan), '[]'::jsonb))
    into v_hasil
    from (
        select q.*, (
            select jsonb_agg(jsonb_build_object('id', o.id, 'urutan', o.urutan, 'teks', o.teks)
                             order by o.urutan)
            from public.question_options o where o.question_id = q.id
        ) as opsi
        from public.questions q where q.quiz_id = p_quiz_id
    ) s;

    return v_hasil;
end $$;

-- ------------------------------------------------------------
-- RPC: mulai, jawab, kumpulkan
-- ------------------------------------------------------------
create or replace function public.quiz_start(p_quiz_id uuid)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
    v_q public.quizzes;
    v_resident uuid;
    v_id uuid;
begin
    select * into v_q from public.quizzes z where z.id = p_quiz_id;
    if not found then
        raise exception 'Kuis tidak ditemukan' using errcode = 'P0002';
    end if;
    v_resident := public.my_resident_id(v_q.village_id);
    if v_resident is null then
        raise exception 'Hanya peserta terdaftar yang boleh mengerjakan' using errcode = '42501';
    end if;
    if not v_q.aktif then
        raise exception 'Kuis sedang tidak dibuka' using errcode = '55000';
    end if;

    select id into v_id from public.quiz_attempts a
    where a.quiz_id = p_quiz_id and a.resident_id = v_resident and a.status = 'berjalan';
    if v_id is not null then
        return v_id;
    end if;

    insert into public.quiz_attempts (village_id, quiz_id, resident_id, jumlah_soal)
    select v_q.village_id, p_quiz_id, v_resident, count(*)
    from public.questions q where q.quiz_id = p_quiz_id
    returning id into v_id;

    return v_id;
end $$;

create or replace function public.quiz_answer(
    p_attempt_id uuid,
    p_question_id uuid,
    p_option_id uuid default null,
    p_jawaban_text text default null
)
returns void
language plpgsql security definer set search_path = public as $$
declare
    v_a public.quiz_attempts;
begin
    select * into v_a from public.quiz_attempts a where a.id = p_attempt_id;
    if not found then
        raise exception 'Percobaan tidak ditemukan' using errcode = 'P0002';
    end if;
    if not public.is_my_resident(v_a.resident_id) then
        raise exception 'Ini bukan percobaan milik Anda' using errcode = '42501';
    end if;
    if v_a.status <> 'berjalan' then
        raise exception 'Percobaan sudah dikumpulkan' using errcode = '55000';
    end if;
    if not exists (select 1 from public.questions q
                   where q.id = p_question_id and q.quiz_id = v_a.quiz_id) then
        raise exception 'Soal bukan bagian dari kuis ini' using errcode = '42501';
    end if;
    if p_option_id is not null and not exists (
        select 1 from public.question_options o
        where o.id = p_option_id and o.question_id = p_question_id) then
        raise exception 'Pilihan jawaban bukan milik soal ini' using errcode = '42501';
    end if;

    insert into public.attempt_answers (attempt_id, question_id, option_id, jawaban_text, dijawab_pada)
    values (p_attempt_id, p_question_id, p_option_id, p_jawaban_text, now())
    on conflict (attempt_id, question_id) do update
        set option_id = excluded.option_id,
            jawaban_text = excluded.jawaban_text,
            dijawab_pada = now();
end $$;

-- Penilaian otomatis: pilihan ganda & benar-salah lewat opsi yang bertanda benar,
-- jawaban singkat dibandingkan tanpa membedakan huruf besar/kecil dan spasi tepi.
create or replace function public.quiz_submit(p_attempt_id uuid)
returns public.quiz_attempts
language plpgsql security definer set search_path = public as $$
declare
    v_a public.quiz_attempts;
    v_total_skor numeric := 0;
    v_didapat numeric := 0;
    v_benar int := 0;
    v_hasil public.quiz_attempts;
begin
    select * into v_a from public.quiz_attempts a where a.id = p_attempt_id;
    if not found then
        raise exception 'Percobaan tidak ditemukan' using errcode = 'P0002';
    end if;
    if not public.is_my_resident(v_a.resident_id) then
        raise exception 'Ini bukan percobaan milik Anda' using errcode = '42501';
    end if;
    if v_a.status <> 'berjalan' then
        raise exception 'Percobaan ini sudah dikumpulkan' using errcode = '55000';
    end if;

    select coalesce(sum(q.skor), 0) into v_total_skor
    from public.questions q where q.quiz_id = v_a.quiz_id;
    if v_total_skor = 0 then
        raise exception 'Kuis ini belum punya soal' using errcode = '55000';
    end if;

    -- nilai setiap jawaban
    update public.attempt_answers aa
       set benar = sub.benar,
           skor_didapat = case when sub.benar then sub.skor else 0 end
    from (
        select q.id as question_id,
               q.skor,
               case q.jenis
                   when 'pilihan_ganda' then coalesce(o.benar, false)
                   when 'benar_salah' then coalesce(o.benar, false)
                   else (q.kunci is not null
                         and lower(trim(coalesce(aa2.jawaban_text,''))) = lower(trim(q.kunci)))
               end as benar
        from public.attempt_answers aa2
        join public.questions q on q.id = aa2.question_id
        left join public.question_options o on o.id = aa2.option_id
        where aa2.attempt_id = p_attempt_id
    ) sub
    where aa.attempt_id = p_attempt_id and aa.question_id = sub.question_id;

    select coalesce(sum(aa.skor_didapat), 0), count(*) filter (where aa.benar)
    into v_didapat, v_benar
    from public.attempt_answers aa where aa.attempt_id = p_attempt_id;

    update public.quiz_attempts
       set status = 'selesai',
           submitted_at = now(),
           skor = round(v_didapat / v_total_skor * 100, 2),
           jumlah_benar = v_benar
     where id = p_attempt_id
    returning * into v_hasil;

    return v_hasil;
end $$;

-- ------------------------------------------------------------
-- RPC: tandai materi selesai
-- ------------------------------------------------------------
create or replace function public.lesson_complete(p_lesson_id uuid)
returns void
language plpgsql security definer set search_path = public as $$
declare
    v_l public.lessons;
    v_resident uuid;
begin
    select * into v_l from public.lessons l where l.id = p_lesson_id;
    if not found then
        raise exception 'Materi tidak ditemukan' using errcode = 'P0002';
    end if;
    v_resident := public.my_resident_id(v_l.village_id);
    if v_resident is null then
        raise exception 'Hanya peserta terdaftar' using errcode = '42501';
    end if;

    insert into public.lesson_progress (lesson_id, resident_id, village_id, status, updated_at)
    values (p_lesson_id, v_resident, v_l.village_id, 'selesai', now())
    on conflict (lesson_id, resident_id) do update
        set status = 'selesai', updated_at = now();
end $$;

-- ------------------------------------------------------------
-- View: kemajuan belajar per peserta
-- ------------------------------------------------------------
create or replace view public.v_course_progress as
select e.id as enrollment_id, e.village_id, e.course_id, e.resident_id,
       count(distinct l.id) filter (where l.wajib) as materi_wajib,
       count(distinct lp.lesson_id) filter (where lp.status = 'selesai' and l.wajib) as materi_selesai,
       case when count(distinct l.id) filter (where l.wajib) = 0 then 0
            else round(100.0 * count(distinct lp.lesson_id) filter (where lp.status = 'selesai' and l.wajib)
                       / count(distinct l.id) filter (where l.wajib), 1) end as persen_selesai
from public.enrollments e
left join public.modules m on m.course_id = e.course_id
left join public.lessons l on l.module_id = m.id
left join public.lesson_progress lp on lp.lesson_id = l.id and lp.resident_id = e.resident_id
group by e.id, e.village_id, e.course_id, e.resident_id;

grant execute on function public.quiz_paper(uuid) to authenticated;
grant execute on function public.quiz_start(uuid) to authenticated;
grant execute on function public.quiz_answer(uuid, uuid, uuid, text) to authenticated;
grant execute on function public.quiz_submit(uuid) to authenticated;
grant execute on function public.lesson_complete(uuid) to authenticated;
