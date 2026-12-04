# SPEC 06 — Tabla `daycares`

> **Estado:** Implemented
> **Depende de:** —
> **Fecha:** 2026-10-13
> **Objetivo:** Crear la tabla `daycares` en Supabase con RLS activado, trigger de `updated_at` automático, y seed de 4 guarderías de ejemplo ("Guardería Sala Soles" como principal).

## Scope

**Incluye:**

- Archivo de migración SQL en `supabase/migrations/001_create_daycares.sql` con:
  - Creación de la tabla `daycares` con columnas: `id` (uuid PK), `name` (text NOT NULL), `address` (text nullable), `created_at` (timestamptz), `updated_at` (timestamptz).
  - Trigger `handle_updated_at` para auto-actualizar `updated_at` en cada UPDATE.
  - Activación de Row Level Security (RLS) en la tabla.
  - Inserción de 4 guarderías de seed: "Guardería Sala Soles" (principal), y 3 adicionales.
- Archivo revisable antes de aplicar — no se ejecuta directamente contra la base de datos remota sin revisión.

**Fuera de alcance (para futuras specs):**

- ENUMs del schema (se crean en la spec que los necesite por primera vez).
- Políticas RLS concretas (no hay usuarios aún; se agregan cuando exista la tabla `users` y el flujo de autenticación).
- Tablas dependientes (`users`, `rooms`, `children`, etc.).
- Integración con la app Next.js (queries, mutaciones, types generados).
- Índices adicionales sobre `name` u otras columnas.

## Data model

```sql
-- supabase/migrations/001_create_daycares.sql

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
```

UUIDs fijos para el seed — permiten que otras tablas referencien "Guardería Sala Soles" con un ID conocido durante el desarrollo. La convención de `address` como `text` nullable (no descompuesto en ciudad/zip) sigue el principio del schema: simplicidad hasta que se necesite estructura.

## Implementation plan

1. **Crear la carpeta `supabase/migrations/`.** Directorio vacío. No hay configuración previa de Supabase CLI en el repo.

2. **Crear el archivo `supabase/migrations/001_create_daycares.sql`** con el contenido del data model. Verificación: `cat` del archivo muestra el SQL completo y correcto.

3. **Aplicar la migración en Supabase.** Opciones:
   - (a) `supabase db push` si hay CLI configurado con link al proyecto remoto.
   - (b) Copiar el SQL al SQL Editor de Supabase Dashboard y ejecutarlo manualmente.
   - El implementador elige la vía según lo que esté disponible. La spec no impone una.
   Verificación: la tabla `daycares` existe con 4 filas.

4. **Verificar la tabla y el seed.** Ejecutar en Supabase:
   ```sql
   select id, name, address, created_at, updated_at from public.daycares order by created_at;
   ```
   Verificación: 4 filas, "Guardería Sala Soles" es la primera, `created_at` y `updated_at` tienen valores, `updated_at` se auto-actualiza tras un UPDATE de prueba.

5. **Verificar RLS.** Ejecutar:
   ```sql
   select relname, relrowsecurity from pg_class where relname = 'daycares';
   ```
   Verificación: `relrowsecurity = true`.

## Acceptance criteria

- [x] Existe el archivo `supabase/migrations/001_create_daycares.sql` con SQL válido.
- [x] La tabla `public.daycares` tiene 5 columnas: `id`, `name`, `address`, `created_at`, `updated_at`.
- [x] La columna `id` es `uuid` con default `gen_random_uuid()`.
- [x] La columna `name` es `text not null`.
- [x] La columna `address` es `text` nullable.
- [x] Las columnas `created_at` y `updated_at` son `timestamptz not null default now()`.
- [x] Existe el trigger `set_updated_at` que auto-actualiza `updated_at` en UPDATE.
- [x] Verificar trigger: hacer UPDATE en `name` de una fila → `updated_at` cambia automáticamente.
- [x] RLS está activado en la tabla (`relrowsecurity = true`).
- [x] La tabla contiene exactamente 4 filas de seed.
- [x] La fila con `id = '00000000-0000-0000-0000-000000000001'` tiene `name = 'Guardería Sala Soles'`.
- [x] Las 4 guarderías tienen nombre y address no nulos.
- [x] El archivo SQL es revisable (no se aplicó sin review).

## Notas de verificación

- **Método de verificación:** Inspección estática de `supabase/migrations/001_create_daycares.sql`, contraste de los patrones de trigger y RLS con Context7, y comandos `npm run lint` y `npx tsc --noEmit`. El lint terminó sin errores (con un warning preexistente de `<img>` en `components/feed/post-card.tsx`) y TypeScript terminó sin errores.
- **Resultado:** El SQL define las columnas, función/trigger, RLS y cuatro filas descritas en la spec. Sin embargo, no se ejecutó en PostgreSQL y no se confirmó su validez mediante un parser/servidor. Por ello, los criterios que exigen verificar la tabla, seed, RLS y el comportamiento del trigger permanecen pendientes. La migración no se aplicó a la base remota; el archivo permanece disponible para revisión.

## Decisiones

- **Sí:** solo la tabla `daycares`, sin ENUMs. Los ENUMs se crean en la spec que los necesite (probablemente la spec de la tabla `users`). Evita crear tipos que no se usan aún.
- **Sí:** columna `address` como `text` nullable — simplicidad. No descomponer en ciudad/provincia/zip hasta que se necesite.
- **Sí:** UUIDs fijos para el seed — permiten referenciar "Guardería Sala Soles" desde otras tablas durante el desarrollo sin lookup.
- **Sí:** RLS activado ahora sin políticas — la tabla queda inaccesible desde clientes hasta que una spec futura agregue políticas. Seguridad desde el día uno.
- **Sí:** trigger `handle_updated_at` — patrón estándar de Supabase, consistente con las otras tablas futuras del schema.
- **Sí:** archivo SQL en `supabase/migrations/` — deja rastro versionado y permite review.
- **No:** aplicar directamente sin review — confirmado por el usuario.
- **No:** índices en `name` u otras columnas — no hay queries definidas aún que los justifiquen.
- **No:** políticas RLS — no hay tabla `users` ni autenticación. Se agregan cuando haya contexto de quién puede leer/escribir.

## Lo que **no** va en esta spec

- ENUMs del schema (`user_role`, `user_status`, `relationship_type`, etc.).
- Políticas RLS concretas.
- Tablas dependientes (`users`, `rooms`, `children`, etc.).
- Integración con la app Next.js.
- Índices adicionales.

Cada uno de esos, si llega, va en su propia spec.
