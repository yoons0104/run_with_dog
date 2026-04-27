// Supabase 프로젝트 설정
// https://supabase.com/dashboard → 프로젝트 선택 → Settings → API
//
// ── Supabase SQL 스키마 (대시보드 SQL Editor에 붙여넣기) ──────────────
//
// create table public.profiles (
//   id uuid references auth.users on delete cascade primary key,
//   username text,
//   dog_name text,
//   breed text,
//   updated_at timestamptz default now()
// );
//
// create table public.run_records (
//   id text primary key,
//   user_id uuid references public.profiles(id) on delete cascade,
//   date text,
//   elapsed integer,
//   distance float8,
//   calories integer,
//   steps integer,
//   route_points jsonb default '[]'::jsonb,
//   created_at timestamptz default now()
// );
//
// alter table public.profiles enable row level security;
// alter table public.run_records enable row level security;
//
// create policy "profiles_all" on public.profiles for all using (true) with check (auth.uid() = id);
// create policy "records_select" on public.run_records for select using (true);
// create policy "records_write" on public.run_records for all using (auth.uid() = user_id) with check (auth.uid() = user_id);
// ──────────────────────────────────────────────────────────────────────

class SupabaseConfig {
  static const url = 'YOUR_SUPABASE_URL'; // 예: https://xxxx.supabase.co
  static const anonKey = 'YOUR_SUPABASE_ANON_KEY'; // eyJhbGci...

  static bool get isConfigured =>
      url.isNotEmpty && !url.startsWith('YOUR_');
}
