-- Grant column-restricted UPDATE on user-owned glossary terms
grant update (abbr, aliases_en, aliases_vi, en, vi)
  on public.glossary_terms to authenticated;

drop policy if exists glossary_update on public.glossary_terms;
create policy glossary_update on public.glossary_terms
  for update to authenticated
  using (owner = (select auth.uid()))
  with check (owner = (select auth.uid()));
