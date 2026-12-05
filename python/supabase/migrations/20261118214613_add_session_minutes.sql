-- Add meeting summary & Markdown minutes columns to sessions
alter table public.sessions
  add column if not exists summary text,
  add column if not exists minutes_md text,
  add column if not exists summarized_at timestamptz;

grant update (summary, minutes_md, summarized_at) on public.sessions to authenticated;
