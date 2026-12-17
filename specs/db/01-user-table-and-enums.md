# Spec 01 — Tabla de usuarios y enumeraciones

**State:** Implemented  
**Date:** 2026-12-04  
**Objective:** Crear los enumerados de usuario (`user_role`, `user_status`), la tabla `public.users` vinculada a `auth.users` y `public.daycares`, sus políticas de seguridad (RLS) iniciales y el seed del usuario 'staff' de pruebas.

---

## 1. Alcance (Scope)

### Dentro del alcance (In Scope)
- Creación de los tipos enumerados en PostgreSQL:
  - `user_role`: `'staff'`, `'parent'`, `'admin'`
  - `user_status`: `'pending'`, `'active'`
- Creación de la tabla `public.users` con claves foráneas a `auth.users(id)` (ON DELETE CASCADE) y `public.daycares(id)` (ON DELETE CASCADE).
- Configuración del trigger para actualización automática de `updated_at` reutilizando `public.handle_updated_at()`.
- Habilitación de **Row Level Security (RLS)** en `public.users` con políticas iniciales:
  - Lectura y actualización del propio perfil (`auth.uid() = id`).
  - Lectura de usuarios de la misma guardería para personal `staff`.
- Creación del archivo de migración versionado `supabase/migrations/002_create_users_and_enums.sql`.
- Inserción de seed para el usuario staff de prueba:
  - **Email:** `john@architeqstudio.com`
  - **Password:** `Abc123?`
  - **Rol:** `staff`
  - **Daycare:** Guardería Sala Soles (`00000000-0000-0000-0000-000000000001`).

### Fuera del alcance (Out of Scope)
- Trigger `AFTER INSERT` en `auth.users` para sincronización automática (diferido por decisión explícita).
- Creación de otras tablas del dominio (`rooms`, `children`, `posts`, etc.).
- Componentes o vistas de la interfaz de usuario (React/Next.js).

---

## 2. Modelo de datos

### Enumeraciones (PostgreSQL Enums)
```sql
CREATE TYPE public.user_role AS ENUM ('staff', 'parent', 'admin');
CREATE TYPE public.user_status AS ENUM ('pending', 'active');
```

### Tabla `public.users`
| Campo | Tipo | Restricciones / Notas |
| :--- | :--- | :--- |
| `id` | `uuid` | PK, FK → `auth.users(id)` ON DELETE CASCADE |
| `daycare_id` | `uuid` | FK → `public.daycares(id)` ON DELETE CASCADE |
| `role` | `user_role` | NOT NULL, Default `'parent'` |
| `status` | `user_status` | NOT NULL, Default `'active'` |
| `full_name` | `text` | NOT NULL |
| `avatar_url` | `text` | NULL |
| `notify_on_post` | `boolean` | NOT NULL, Default `true` |
| `daily_summary_enabled` | `boolean` | NOT NULL, Default `true` |
| `created_at` | `timestamptz` | NOT NULL, Default `now()` |
| `updated_at` | `timestamptz` | NOT NULL, Default `now()` |

---

## 3. Plan de implementación

1. **Crear archivo de migración:** `supabase/migrations/002_create_users_and_enums.sql`.
2. **Definir enums y tabla:** Escribir las sentencias DDL para `user_role`, `user_status` y `public.users`.
3. **Configurar trigger `updated_at`:** Asociar la función `handle_updated_at` a la tabla `public.users`.
4. **Definir políticas RLS:** Activar `ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;` y crear políticas iniciales.
5. **Crear seed del usuario staff:** Insertar en `auth.users` (usando `crypt('Abc123?', gen_salt('bf'))`) y en `public.users` con el rol `'staff'` y vinculado a la guardería `00000000-0000-0000-0000-000000000001`.

---

## 4. Criterios de aceptación

- [x] La migración SQL `002_create_users_and_enums.sql` se ejecuta limpiamente sin errores.
- [x] Existen los tipos `user_role` y `user_status` en la base de datos.
- [x] La tabla `public.users` cuenta con todas sus columnas, constraints y claves foráneas a `auth.users` y `daycares`.
- [x] RLS está activado en `public.users` con sus políticas iniciales.
- [x] El usuario `john@architeqstudio.com` (`staff`) existe en la base de datos vinculado a Guardería Sala Soles.

---

## 5. Decisiones tomadas y descartadas

- **Reutilización de `daycares`:** Se verificó que la migración `001_create_daycares.sql` ya define la tabla `daycares` y sus seeds.
- **Trigger `auth.users` pospuesto:** Se acordó no incluir por ahora el trigger `AFTER INSERT` en `auth.users`.
- **Seed estático de usuario staff:** Se acordó insertar las credenciales de prueba `john@architeqstudio.com` / `Abc123?` en el script de migración/seed.

---

## 6. Riesgos identificados

- **Hashing de contraseñas en PostgreSQL:** Para crear el usuario directamente en `auth.users` mediante SQL, se debe asegurar el uso correcto de `extensions.pgcrypto` o `crypt()` para mantener compatibilidad con el módulo Auth de Supabase local.

## Notas de verificación

- Verificación ejecutada con `npx supabase start` y consultas SQL locales contra `127.0.0.1:54322`.
- La migración `001_create_daycares.sql` y la migración `002_create_users_and_enums.sql` se aplicaron sin errores durante el arranque del stack local.
- Se confirmó la existencia y los valores de `user_role` y `user_status`.
- Se confirmaron las diez columnas de `public.users`, sus constraints hacia `auth.users` y `public.daycares`, el trigger `set_users_updated_at` y RLS con tres políticas para `authenticated`.
- Se confirmó `john@architeqstudio.com` con rol `staff` vinculado a `Guardería Sala Soles`.
- Durante la auditoría se corrigió `create table if not public.users` por `create table if not exists public.users`.
- Se reemplazó la consulta recursiva de la política de staff por una función `SECURITY DEFINER` con `search_path` controlado.
