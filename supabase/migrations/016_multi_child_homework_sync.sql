-- ============================================================
-- 016: Bir veliye birden fazla çocuk + ödev senkronu
-- Yalnızca ekleme yapar; mevcut satırlar silinmez/değişmez.
-- Mevcut çocuklar child_key = '' (ilk çocuk) olarak kalır.
-- Tekrar çalıştırmak güvenlidir.
-- ============================================================

alter table public.students
  add column if not exists child_key text not null default '';

create index if not exists students_profile_child_idx
  on public.students (profile_id, child_key);

-- Veli, kendi hesabındaki belirli bir çocuk için öğrenci kaydı + davet kodu.
create or replace function public.ensure_parent_child_invite_v2(
  p_child_key text,
  p_child_name text,
  p_profile_json jsonb default '{}'::jsonb
)
returns table(student_id uuid, invite_code text, child_name text)
language plpgsql
security definer
set search_path to 'public'
as $$
declare
  caller uuid := auth.uid();
  ckey text := trim(coalesce(p_child_key, ''));
  sid uuid;
  code_text text;
  chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  i int;
  acc jsonb;
begin
  if caller is null then
    raise exception 'authentication_required';
  end if;
  if length(trim(coalesce(p_child_name, ''))) < 1 then
    raise exception 'name_required';
  end if;

  insert into public.profiles (id, role, updated_at)
  values (caller, 'parent', now())
  on conflict (id) do update
    set role = coalesce(public.profiles.role, 'parent'),
        updated_at = now();

  acc := jsonb_build_object(
    'reducedDistractionMode', coalesce((p_profile_json->>'highSensitivityVisual')::boolean, false),
    'soundEnabled', not coalesce((p_profile_json->>'highSensitivitySound')::boolean, false),
    'highSensitivitySound', coalesce((p_profile_json->>'highSensitivitySound')::boolean, false),
    'highSensitivityVisual', coalesce((p_profile_json->>'highSensitivityVisual')::boolean, false)
  );

  select s.id into sid
  from public.students s
  where s.profile_id = caller and s.child_key = ckey
  order by s.created_at asc
  limit 1;

  if sid is null then
    insert into public.students (profile_id, child_key, name, preferences, accessibility)
    values (caller, ckey, trim(p_child_name), coalesce(p_profile_json, '{}'::jsonb), acc)
    returning id into sid;
  else
    update public.students
    set name = trim(p_child_name),
        preferences = coalesce(p_profile_json, preferences),
        accessibility = acc
    where id = sid;
  end if;

  insert into public.parent_student (parent_id, student_id)
  values (caller, sid)
  on conflict do nothing;

  select c.code into code_text
  from public.student_invite_codes c
  where c.student_id = sid
  limit 1;

  if code_text is null then
    loop
      code_text := '';
      for i in 1..6 loop
        code_text := code_text || substr(chars, 1 + floor(random() * length(chars))::int, 1);
      end loop;
      exit when not exists (
        select 1 from public.student_invite_codes x where x.code = code_text
      );
    end loop;
    insert into public.student_invite_codes (code, student_id, parent_id)
    values (code_text, sid, caller);
  end if;

  return query select sid, code_text, trim(p_child_name);
end;
$$;

revoke all on function public.ensure_parent_child_invite_v2(text, text, jsonb) from public, anon;
grant execute on function public.ensure_parent_child_invite_v2(text, text, jsonb) to authenticated;

-- Veli kendi çocuğunun ödev durumunu da güncelleyebilsin (çocuk velinin
-- hesabıyla oynar; mevcut politika students.profile_id üzerinden zaten izin
-- verir). Öğretmen ödevin tamamlandığını buradan okur.
alter table public.assignment_students
  add column if not exists updated_at timestamptz not null default now();
