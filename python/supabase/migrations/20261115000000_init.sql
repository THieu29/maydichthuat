-- vtrans: Vietnamese-English turn-based speech translation
-- Schema, grants, RLS, search, storage, realtime.

create extension if not exists unaccent with schema extensions;

-- Immutable unaccent wrapper (needed for generated columns / indexes)
create or replace function public.f_unaccent(text)
returns text
language sql immutable parallel safe strict
set search_path = ''
as $$ select extensions.unaccent('extensions.unaccent'::regdictionary, $1) $$;

-- ---------------------------------------------------------------- tables
create table public.sessions (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null default auth.uid() references auth.users on delete cascade,
  title text not null check (char_length(title) between 1 and 200),
  translate_mode text not null default 'glossary_history'
    check (translate_mode in ('independent', 'glossary', 'glossary_history')),
  history_turns int not null default 6 check (history_turns between 0 and 30),
  lang_lock text check (lang_lock in ('vi', 'en')),
  created_at timestamptz not null default now(),
  ended_at timestamptz
);
create index sessions_owner_idx on public.sessions (owner, created_at desc);

create table public.speakers (
  id uuid primary key default gen_random_uuid(),
  owner uuid not null default auth.uid() references auth.users on delete cascade,
  name text not null check (char_length(name) between 1 and 100),
  role text not null default 'other' check (role in ('teacher', 'student', 'other')),
  lang text not null check (lang in ('vi', 'en', 'auto')),
  emb_model text,
  emb_enrolled real[],
  emb_current real[],
  enroll_seconds real not null default 0,
  created_at timestamptz not null default now()
);
create index speakers_owner_idx on public.speakers (owner);

create table public.session_speakers (
  session_id uuid not null references public.sessions on delete cascade,
  speaker_id uuid not null references public.speakers on delete cascade,
  primary key (session_id, speaker_id)
);
create index session_speakers_speaker_idx on public.session_speakers (speaker_id);

create table public.devices (
  id text primary key,
  owner uuid references auth.users on delete set null,
  name text,
  token_hash text not null,
  active_session_id uuid references public.sessions on delete set null,
  enroll_speaker_id uuid references public.speakers on delete set null,
  last_seen timestamptz
);
create index devices_owner_idx on public.devices (owner);
create index devices_session_idx on public.devices (active_session_id);
create index devices_enroll_idx on public.devices (enroll_speaker_id);

create table public.turns (
  id uuid primary key default gen_random_uuid(),
  session_id uuid not null references public.sessions on delete cascade,
  idx int not null,
  device_id text,
  speaker_id uuid references public.speakers on delete set null,
  spk_score real,
  spk_margin real,
  src_lang text check (src_lang in ('vi', 'en')),
  tgt_lang text check (tgt_lang in ('vi', 'en')),
  lid_method text check (lid_method in ('speaker', 'whisper', 'heuristic', 'lock')),
  audio_path text,
  duration_s real,
  asr_text text,
  translation text,
  mode text,
  stt_model text,
  llm_model text,
  glossary_hits jsonb,
  t_vad_ms int, t_spk_ms int, t_stt_ms int, t_mt_ms int, t_total_ms int,
  status text not null default 'processing'
    check (status in ('processing', 'ok', 'no_speech', 'error')),
  error text,
  created_at timestamptz not null default now(),
  fts tsvector generated always as (
    to_tsvector('simple', public.f_unaccent(coalesce(asr_text, '') || ' ' || coalesce(translation, '')))
  ) stored,
  unique (session_id, idx)
);
create index turns_fts_idx on public.turns using gin (fts);
create index turns_speaker_idx on public.turns (speaker_id);

create table public.glossary_terms (
  id bigint generated always as identity primary key,
  vi text not null,
  en text not null,
  aliases_vi text[] not null default '{}',
  aliases_en text[] not null default '{}',
  category text,
  note text,
  unique (vi, en)
);

-- ---------------------------------------------------------------- grants
-- Explicit, minimal grants (do not rely on default privileges).
revoke all on public.sessions, public.speakers, public.session_speakers,
  public.devices, public.turns, public.glossary_terms from anon, authenticated;

grant select, delete on public.sessions to authenticated;
grant insert (title, translate_mode, history_turns, lang_lock) on public.sessions to authenticated;
grant update (title, translate_mode, history_turns, lang_lock, ended_at) on public.sessions to authenticated;

-- embeddings are server-only: column-level select
grant select (id, owner, name, role, lang, emb_model, enroll_seconds, created_at)
  on public.speakers to authenticated;
grant insert (name, role, lang) on public.speakers to authenticated;
grant update (name, role, lang) on public.speakers to authenticated;
grant delete on public.speakers to authenticated;

grant select, insert, delete on public.session_speakers to authenticated;

grant select (id, owner, name, active_session_id, enroll_speaker_id, last_seen)
  on public.devices to authenticated;

grant select on public.turns to authenticated;
grant select on public.glossary_terms to authenticated;

grant all on public.sessions, public.speakers, public.session_speakers,
  public.devices, public.turns, public.glossary_terms to service_role;

-- ---------------------------------------------------------------- RLS
alter table public.sessions enable row level security;
alter table public.speakers enable row level security;
alter table public.session_speakers enable row level security;
alter table public.devices enable row level security;
alter table public.turns enable row level security;
alter table public.glossary_terms enable row level security;

create policy sessions_select on public.sessions for select to authenticated
  using ((select auth.uid()) = owner);
create policy sessions_insert on public.sessions for insert to authenticated
  with check ((select auth.uid()) = owner);
create policy sessions_update on public.sessions for update to authenticated
  using ((select auth.uid()) = owner) with check ((select auth.uid()) = owner);
create policy sessions_delete on public.sessions for delete to authenticated
  using ((select auth.uid()) = owner);

create policy speakers_select on public.speakers for select to authenticated
  using ((select auth.uid()) = owner);
create policy speakers_insert on public.speakers for insert to authenticated
  with check ((select auth.uid()) = owner);
create policy speakers_update on public.speakers for update to authenticated
  using ((select auth.uid()) = owner) with check ((select auth.uid()) = owner);
create policy speakers_delete on public.speakers for delete to authenticated
  using ((select auth.uid()) = owner);

create policy session_speakers_select on public.session_speakers for select to authenticated
  using (exists (select 1 from public.sessions s
                 where s.id = session_id and s.owner = (select auth.uid())));
create policy session_speakers_insert on public.session_speakers for insert to authenticated
  with check (
    exists (select 1 from public.sessions s where s.id = session_id and s.owner = (select auth.uid()))
    and exists (select 1 from public.speakers p where p.id = speaker_id and p.owner = (select auth.uid())));
create policy session_speakers_delete on public.session_speakers for delete to authenticated
  using (exists (select 1 from public.sessions s
                 where s.id = session_id and s.owner = (select auth.uid())));

create policy devices_select on public.devices for select to authenticated
  using ((select auth.uid()) = owner);

create policy turns_select on public.turns for select to authenticated
  using (exists (select 1 from public.sessions s
                 where s.id = session_id and s.owner = (select auth.uid())));

create policy glossary_select on public.glossary_terms for select to authenticated
  using (true);

-- ---------------------------------------------------------------- search
create or replace function public.search_turns(q text, p_session uuid default null, p_limit int default 50)
returns setof public.turns
language sql stable
security invoker
set search_path = ''
as $$
  select t.*
  from public.turns t
  where (p_session is null or t.session_id = p_session)
    and t.fts @@ websearch_to_tsquery('simple', public.f_unaccent(q))
  order by ts_rank(t.fts, websearch_to_tsquery('simple', public.f_unaccent(q))) desc,
           t.created_at desc
  limit least(greatest(p_limit, 1), 200)
$$;
revoke execute on function public.search_turns(text, uuid, int) from public, anon;
grant execute on function public.search_turns(text, uuid, int) to authenticated, service_role;
revoke execute on function public.f_unaccent(text) from anon;

-- ---------------------------------------------------------------- storage
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('audio', 'audio', false, 5242880, array['audio/wav', 'audio/x-wav'])
on conflict (id) do nothing;

-- object path: {session_id}/{turn_id}.wav ; server writes with service_role
create policy audio_read_own on storage.objects for select to authenticated
  using (
    bucket_id = 'audio'
    and exists (select 1 from public.sessions s
                where s.id::text = (storage.foldername(name))[1]
                  and s.owner = (select auth.uid())));

-- ---------------------------------------------------------------- realtime
alter publication supabase_realtime add table public.turns;
