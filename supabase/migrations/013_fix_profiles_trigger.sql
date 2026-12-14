-- Canlı profiles şeması: id, role (NOT NULL), full_name, created_at, updated_at
-- (email / display_name yok). Kayıt tetikleyicisini buna hizala.

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, role, full_name, updated_at)
  values (
    new.id,
    'parent',
    coalesce(
      new.raw_user_meta_data->>'display_name',
      new.raw_user_meta_data->>'full_name',
      new.raw_user_meta_data->>'name',
      split_part(coalesce(new.email, ''), '@', 1)
    ),
    now()
  )
  on conflict (id) do update
    set full_name = coalesce(excluded.full_name, public.profiles.full_name),
        updated_at = now();
  return new;
end;
$$;

-- Opsiyonel uyumluluk kolonları (uygulama e-posta da yazabilsin)
alter table public.profiles
  add column if not exists email text;

alter table public.profiles
  add column if not exists display_name text;

-- display_name yoksa full_name ile senkron tut
create or replace function public.profiles_sync_names()
returns trigger
language plpgsql
as $$
begin
  if new.display_name is null and new.full_name is not null then
    new.display_name := new.full_name;
  end if;
  if new.full_name is null and new.display_name is not null then
    new.full_name := new.display_name;
  end if;
  return new;
end;
$$;

drop trigger if exists profiles_sync_names_trg on public.profiles;
create trigger profiles_sync_names_trg
  before insert or update on public.profiles
  for each row execute function public.profiles_sync_names();
