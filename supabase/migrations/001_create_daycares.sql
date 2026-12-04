-- Tabla principal del dominio. Todas las demás entidades
-- (users, rooms, children) dependen de una daycare.
create table public.daycares (
  id         uuid primary key default gen_random_uuid(),
  name       text not null,
  address    text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Trigger auto updated_at (patrón estándar Supabase).
create or replace function public.handle_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger set_updated_at
  before update on public.daycares
  for each row
  execute function public.handle_updated_at();

-- RLS activado. Sin políticas aún (no hay usuarios).
alter table public.daycares enable row level security;

-- Seed de datos.
insert into public.daycares (id, name, address) values
  ('00000000-0000-0000-0000-000000000001', 'Guardería Sala Soles', 'Av. Corrientes 1234, CABA'),
  ('00000000-0000-0000-0000-000000000002', 'Guardería Sala Lunas', 'Calle 42 567, La Plata'),
  ('00000000-0000-0000-0000-000000000003', 'Guardería Sala Estrellas', 'Av. Libertador 890, CABA'),
  ('00000000-0000-0000-0000-000000000004', 'Guardería Sala Arcoíris', 'Bv. Rosariado 1010, Rosario');
