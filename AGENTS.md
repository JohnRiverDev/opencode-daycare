<!-- BEGIN:nextjs-agent-rules -->

# This is NOT the Next.js you know
##
This version has breaking changes — APIs, conventions, and file structure may all differ from your training data. Read the relevant guide in `node_modules/next/dist/docs/` (resolved from this file's directory; in monorepos the `next` package may not be visible from the repo root) before writing any code. Heed deprecation notices.

This block is written and re-added by `next dev` — verify at `node_modules/next/dist/server/lib/generate-agent-files.js`. Removing it from a diff only re-creates the uncommitted change; committing it with your work keeps the tree clean.

<!-- END:nextjs-agent-rules -->


## Stack (verified from package.json / configs)

- Next.js 16.3.6 (App Router, `app/` only — no `src/`), React 19.2, TypeScript strict.
- Tailwind CSS **v4**: no `tailwind.config.*` file exists. Theme customization goes in `app/globals.css` via `@theme` (CSS-first config).
- Path alias `@/*` maps to the repo root (e.g. `@/app/...`).
- ESLint 9 flat config (`eslint.config.mjs`) with `eslint-config-next` core-web-vitals + typescript presets.
- Supabase: Backend as a Service (BaaS) para autenticación, base de datos PostgreSQL, storage, realtime y edge functions. Se utilizan los paquetes oficiales `@supabase/supabase-js` y `@supabase/ssr` con helpers específicos para Server Components, Client Components y Middleware en Next.js (`utils/supabase/`).

## Commands

- `npm run dev` — dev server on http://localhost:3000
- `npm run lint` — runs plain `eslint` (no `next lint`, no typecheck step)
- No test framework is installed yet. For typechecking use `npx tsc --noEmit`.
- Single-package repo: no workspaces or build codegen. Database changes are versioned in `supabase/migrations/`.

## Spec-driven workflow

- Features are designed with the `/spec` skill and implemented with `/spec-impl` (see `.agents/skills/`). Specs live in `specs/NN-slug.md` or subdirectories like `specs/db/NN-slug.md` for database-related specs and `specs/ui/NN-slug.md` for UI specs; `/spec-impl` expects state `Approved` and creates a branch named `spec-NN-slug`. All specification files created that relate to the database must be placed strictly in the `specs/db/` folder.
- `specs/` does not exist yet — the first `/spec` run creates it (and seeds `specs/.spec-config.yml`).

## Design references

- `references/pantallas/*.dc.html` are static HTML mockups of the app screens (in Spanish: login, feed, niños, publicar, avisos, etc.) plus `references/screenshots/*.png`. Use them as the UI source of truth when implementing screens; the app's user-facing copy is in Spanish.
- Mockups use Google Fonts **Fredoka** and **Nunito** — load via `next/font` rather than `<link>` tags in the real app.

## MCPs

- PlayWright: Todo lo creado por este mcp debe quedar almacenado en la carpeta .playwright-mcp (Screenshots por ejemplo)
- Context7: Utilizaremos este mcp para traer la documentación actualizada del framework.
- Supabase: MCP para interactuar con Supabase (gestión de proyectos, base de datos, autenticación, storage, edge functions, RLS, etc.).

## Skills
- /spec: Usaremos esta skill para crear las especificacione.
- /spec-impl: Usaremos esta skill para implementar las especificaciones.
- supabase: Skill para cualquier tarea que involucre Supabase (autenticación, base de datos, storage, realtime, edge functions, RLS, políticas de seguridad, migraciones, etc.). Cargar ANTES de trabajar con Supabase.
- supabase-postgres-best-practices: Skill con mejores prácticas de PostgreSQL mantenidas por Supabase. Cargar ANTES de crear o modificar tablas, columnas, políticas RLS, triggers, funciones, índices o cualquier operación de base de datos.
- context7-mcp: Skill para usar Context7 MCP y traer documentación actualizada de librerías y frameworks.
- find-skills: Skill para descubrir e instalar nuevas skills cuando se necesita funcionalidad adicional.
- opencode: Skill para cualquier pregunta sobre OpenCode (configuración, troubleshooting, desarrollo de plugins, integración con MCPs, etc.).
- report: Skill para reportar issues o bugs de OpenCode.

## Reglas de código
- Usar código limpio: nombres, variables, funciones, etc., en inglés.
- Cargar la skill `supabase` antes de trabajar con cualquier funcionalidad de Supabase.
- Cargar la skill `supabase-postgres-best-practices` antes de crear o modificar schema de base de datos, políticas RLS, triggers, funciones o índices.
- Usar Context7 para consultar documentación actualizada de Next.js, Supabase, y otras librerías del stack.
- **Toda manipulación de la base de datos requiere una migración versionada** en `supabase/migrations/`: cambios de esquema, políticas, funciones, triggers, índices y también cambios de datos/seed. No hacer cambios directos a la base de datos (por SQL Editor, MCP o CLI) sin que el SQL correspondiente esté primero guardado y revisable como migración.
- La migración no se aplica a una base remota sin revisión y autorización explícita del usuario. Cuando se aplique, verificar el resultado en la base de datos y no marcar como cumplidos criterios que solo se hayan inspeccionado estáticamente.

## Agents
- spec-verifier: Verifica, corrige y marca los criterios de aceptación ("Acceptance criteria") de un spec. Usa Context7 para validar las recomendaciones de Next.js y el MCP de Playwright con visión para comparar pantallas contra los mockups.
