alter table public.turns
  add column if not exists reply_to_turn_id uuid references public.turns(id) on delete set null;

create index if not exists turns_reply_to_turn_id_idx
  on public.turns (reply_to_turn_id)
  where reply_to_turn_id is not null;

grant insert (
  session_id, idx, device_id, speaker_id, src_lang, tgt_lang, lid_method,
  audio_path, duration_s, asr_text, translation, mode, glossary_hits,
  t_mt_ms, t_total_ms, status, error, reply_to_turn_id
), delete on public.turns to authenticated;

drop policy if exists turns_insert on public.turns;
create policy turns_insert on public.turns
  for insert to authenticated
  with check (
    exists (
      select 1 from public.sessions s
      where s.id = turns.session_id
        and s.owner = (select auth.uid())
    )
    and (
      turns.speaker_id is null
      or exists (
        select 1 from public.speakers p
        where p.id = turns.speaker_id
          and p.owner = (select auth.uid())
      )
    )
    and (
      turns.reply_to_turn_id is null
      or exists (
        select 1 from public.turns parent
        where parent.id = turns.reply_to_turn_id
          and parent.session_id = turns.session_id
      )
    )
  );

drop policy if exists turns_delete on public.turns;
create policy turns_delete on public.turns
  for delete to authenticated
  using (
    exists (
      select 1 from public.sessions s
      where s.id = turns.session_id
        and s.owner = (select auth.uid())
    )
  );
