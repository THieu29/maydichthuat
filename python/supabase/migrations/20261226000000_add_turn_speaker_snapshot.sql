-- Preserve speaker_name / speaker_role snapshots on public.turns when a speaker is deleted.

alter table public.turns
  add column if not exists speaker_name text,
  add column if not exists speaker_role text;

-- Backfill existing turns that still reference a speaker row.
update public.turns t
set
  speaker_name = coalesce(t.speaker_name, s.name),
  speaker_role = coalesce(t.speaker_role, s.role)
from public.speakers s
where t.speaker_id = s.id
  and (t.speaker_name is null or t.speaker_role is null);

create or replace function public.turns_fill_speaker_snapshot()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_name text;
  v_role text;
begin
  if new.speaker_id is not null and (
    tg_op = 'INSERT'
    or new.speaker_id is distinct from old.speaker_id
    or new.speaker_name is null
    or new.speaker_role is null
  ) then
    select s.name, s.role
      into v_name, v_role
    from public.speakers s
    where s.id = new.speaker_id;

    if found then
      if tg_op = 'UPDATE' and new.speaker_id is distinct from old.speaker_id then
        new.speaker_name := v_name;
        new.speaker_role := v_role;
      else
        new.speaker_name := coalesce(new.speaker_name, v_name);
        new.speaker_role := coalesce(new.speaker_role, v_role);
      end if;
    end if;
  end if;
  return new;
end;
$$;

drop trigger if exists turns_fill_speaker_snapshot_trg on public.turns;
create trigger turns_fill_speaker_snapshot_trg
  before insert or update of speaker_id on public.turns
  for each row
  execute function public.turns_fill_speaker_snapshot();

create or replace function public.speakers_preserve_turn_snapshot()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  update public.turns
  set
    speaker_name = coalesce(speaker_name, old.name),
    speaker_role = coalesce(speaker_role, old.role)
  where speaker_id = old.id;
  return old;
end;
$$;

drop trigger if exists speakers_preserve_turn_snapshot_trg on public.speakers;
create trigger speakers_preserve_turn_snapshot_trg
  before delete on public.speakers
  for each row
  execute function public.speakers_preserve_turn_snapshot();

revoke execute on function public.turns_fill_speaker_snapshot() from public, anon;
revoke execute on function public.speakers_preserve_turn_snapshot() from public, anon;

grant select (speaker_name, speaker_role), insert (speaker_name, speaker_role)
  on public.turns to authenticated;
