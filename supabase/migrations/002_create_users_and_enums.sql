-- Migración 002: Tipos enumerados, tabla public.users y seed del usuario staff
-- Spec: specs/db/01-user-table-and-enums.md

-- 1. Crear tipos enumerados en PostgreSQL (si no existen)
do $$ begin
  if not exists (select 1 from pg_type where typname = 'user_role') then
    create type public.user_role as enum ('staff', 'parent', 'admin');
  end if;
  if not exists (select 1 from pg_type where typname = 'user_status') then
    create type public.user_status as enum ('pending', 'active');
  end if;
end $$;

-- 2. Crear tabla public.users
create table if not exists public.users (
  id                    uuid primary key references auth.users(id) on delete cascade,
  daycare_id            uuid not null references public.daycares(id) on delete cascade,
  role                  public.user_role not null default 'parent',
  status                public.user_status not null default 'active',
  full_name             text not null,
  avatar_url            text,
  notify_on_post        boolean not null default true,
  daily_summary_enabled boolean not null default true,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

-- 3. Configurar trigger updated_at reutilizando public.handle_updated_at()
drop trigger if exists set_users_updated_at on public.users;
create trigger set_users_updated_at
  before update on public.users
  for each row
  execute function public.handle_updated_at();

-- 4. Habilitar Row Level Security (RLS)
alter table public.users enable row level security;

-- 5. Políticas RLS iniciales
create or replace function public.is_staff_in_daycare(target_daycare_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.users as u
    where u.id = (select auth.uid())
      and u.role = 'staff'
      and u.daycare_id = target_daycare_id
  );
$$;

revoke execute on function public.is_staff_in_daycare(uuid) from public;
grant execute on function public.is_staff_in_daycare(uuid) to authenticated;

drop policy if exists "Users can read own profile" on public.users;
create policy "Users can read own profile" on public.users
  for select
  to authenticated
  using ( (select auth.uid()) = id );

drop policy if exists "Users can update own profile" on public.users;
create policy "Users can update own profile" on public.users
  for update
  to authenticated
  using ( (select auth.uid()) = id )
  with check ( (select auth.uid()) = id );

drop policy if exists "Staff can read users in same daycare" on public.users;
create policy "Staff can read users in same daycare" on public.users
  for select
  to authenticated
  using (
    (select public.is_staff_in_daycare(public.users.daycare_id))
  );

-- 6. Seed del usuario staff de pruebas (john@architeqstudio.com / Abc123?)
-- Se inserta en auth.users y luego su perfil correspondiente en public.users
do $$
declare
  v_user_id uuid := gen_random_uuid();
  v_daycare_id uuid := '00000000-0000-0000-0000-000000000001';
begin
  if not exists (select 1 from auth.users where email = 'john@architeqstudio.com') then
    insert into auth.users (
      id,
      instance_id,
      email,
      encrypted_password,
      email_confirmed_at,
      recovery_sent_at,
      last_sign_in_at,
      raw_app_meta_data,
      raw_user_meta_data,
      created_at,
      updated_at,
      aud,
      role
    ) values (
      v_user_id,
      '00000000-0000-0000-0000-000000000000',
      'john@architeqstudio.com',
      crypt('Abc123?', gen_salt('bf')),
      now(),
      now(),
      now(),
      '{"provider":"email","providers":["email"]}',
      '{"full_name":"John Staff"}',
      now(),
      now(),
      'authenticated',
      'authenticated'
    );

    insert into public.users (
      id,
      daycare_id,
      role,
      status,
      full_name,
      notify_on_post,
      daily_summary_enabled
    ) values (
      v_user_id,
      v_daycare_id,
      'staff',
      'active',
      'John Staff',
      true,
      true
    );
  end if;
end $$;
