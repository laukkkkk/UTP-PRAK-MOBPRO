create extension if not exists "pgcrypto";

create table public.tugas (
  id uuid primary key default gen_random_uuid(),
  judul text not null,
  matkul text not null,
  tipe text not null check (tipe in ('individu','kelompok')),
  link text,
  deadline timestamptz not null,
  selesai boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.kerjaan (
  id uuid primary key default gen_random_uuid(),
  judul text not null,
  deskripsi text,
  deadline timestamptz not null,
  selesai boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.notes (
  id uuid primary key default gen_random_uuid(),
  isi text not null,
  created_at timestamptz not null default now()
);

create table public.todos (
  id uuid primary key default gen_random_uuid(),
  isi text not null,
  selesai boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.bot_sessions (
  chat_id bigint primary key,
  state jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create index on public.tugas (deadline);
create index on public.kerjaan (deadline);

alter table public.tugas enable row level security;
alter table public.kerjaan enable row level security;
alter table public.notes enable row level security;
alter table public.todos enable row level security;
alter table public.bot_sessions enable row level security;

create policy "Authenticated users can manage tugas" on public.tugas
  for all to authenticated using (true) with check (true);
create policy "Authenticated users can manage kerjaan" on public.kerjaan
  for all to authenticated using (true) with check (true);
create policy "Authenticated users can manage notes" on public.notes
  for all to authenticated using (true) with check (true);
create policy "Authenticated users can manage todos" on public.todos
  for all to authenticated using (true) with check (true);
-- bot_sessions: RLS aktif tanpa policy. Hanya diakses backend dengan secret key.
