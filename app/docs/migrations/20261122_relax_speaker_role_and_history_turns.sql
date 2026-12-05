alter table public.speakers drop constraint if exists speakers_role_check;
alter table public.speakers
  add constraint speakers_role_check
  check (char_length(btrim(role)) between 1 and 60);

alter table public.sessions drop constraint if exists sessions_history_turns_check;
alter table public.sessions
  add constraint sessions_history_turns_check
  check (history_turns >= 0);
