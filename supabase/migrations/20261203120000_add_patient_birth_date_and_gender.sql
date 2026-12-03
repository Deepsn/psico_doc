alter table public.patients
  add column birth_date date,
  add column gender text
    check (gender in ('female', 'male', 'nonBinary', 'other'));
