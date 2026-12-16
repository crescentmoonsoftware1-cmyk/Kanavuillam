-- ==============================================================================
-- KANAVU ILLAM - SECURE DATABASE SCHEMA WITH ROW LEVEL SECURITY (RLS)
-- ==============================================================================

-- 1. Enable UUID Extension
create extension if not exists "uuid-ossp";

-- 2. Projects Table
create table if not exists projects (
  id uuid default uuid_generate_v4() primary key,
  user_id uuid references auth.users(id) on delete cascade,
  user_email text,
  name text not null,
  image_url text,
  model_data jsonb not null default '{}',
  vastu_data jsonb,
  cost_data jsonb,
  elevation_data jsonb,
  structural_data jsonb,
  visual_data jsonb,
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now()
);

-- 3. Add any missing columns to existing table if already created
alter table projects add column if not exists user_id uuid references auth.users(id) on delete cascade;
alter table projects add column if not exists user_email text;
alter table projects add column if not exists vastu_data jsonb;
alter table projects add column if not exists cost_data jsonb;
alter table projects add column if not exists elevation_data jsonb;
alter table projects add column if not exists structural_data jsonb;
alter table projects add column if not exists visual_data jsonb;
alter table projects add column if not exists updated_at timestamp with time zone default now();

-- 4. High-Performance Query Indexes
create index if not exists idx_projects_user_id on projects (user_id);
create index if not exists idx_projects_user_email on projects (user_email);
create index if not exists idx_projects_created_at on projects (created_at desc);

-- ==============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ==============================================================================

-- 5. Enable Row Level Security
alter table projects enable row level security;

-- 6. DROP the insecure prototype policy and old policies
drop policy if exists "Public Access" on projects;
drop policy if exists "Users can view own projects" on projects;
drop policy if exists "Users can insert own projects" on projects;
drop policy if exists "Users can update own projects" on projects;
drop policy if exists "Users can delete own projects" on projects;
drop policy if exists "Service role has full access" on projects;

-- 7. Policy: Service Role (Backend Node.js server) full access
-- Supabase automatically bypasses RLS for service_role, but this policy guarantees explicit permission
create policy "Service role has full access" on projects
  for all
  to service_role
  using (true)
  with check (true);

-- 8. Policy: Authenticated users can SELECT only their own projects
create policy "Users can view own projects" on projects
  for select
  to authenticated
  using (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  );

-- 9. Policy: Authenticated users can INSERT only for themselves
create policy "Users can insert own projects" on projects
  for insert
  to authenticated
  with check (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  );

-- 10. Policy: Authenticated users can UPDATE only their own projects
create policy "Users can update own projects" on projects
  for update
  to authenticated
  using (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  )
  with check (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  );

-- 11. Policy: Authenticated users can DELETE only their own projects
create policy "Users can delete own projects" on projects
  for delete
  to authenticated
  using (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  );

-- ==============================================================================
-- 12. PAYMENTS & TRANSACTIONS TABLE
-- ==============================================================================

create table if not exists payments (
  id uuid default uuid_generate_v4() primary key,
  order_id text not null unique,
  payment_id text,
  user_id uuid references auth.users(id) on delete set null,
  user_email text,
  project_id uuid references projects(id) on delete set null,
  amount numeric(10, 2) not null default 500.00,
  currency text not null default 'INR',
  status text not null default 'pending', -- 'pending', 'paid', 'failed'
  delivery_status text not null default 'PENDING', -- 'PENDING', 'DELIVERED'
  downloaded_at timestamp with time zone,
  report_checksum text,
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now()
);

-- Add delivery/fulfillment tracking columns if missing
alter table payments add column if not exists delivery_status text not null default 'PENDING';
alter table payments add column if not exists downloaded_at timestamp with time zone;
alter table payments add column if not exists report_checksum text;

create index if not exists idx_payments_order_id on payments (order_id);
create index if not exists idx_payments_user_id on payments (user_id);
create index if not exists idx_payments_user_email on payments (user_email);
create index if not exists idx_payments_status on payments (status);

alter table payments enable row level security;

create policy "Service role has full access to payments" on payments
  for all
  to service_role
  using (true)
  with check (true);

create policy "Users can view own payments" on payments
  for select
  to authenticated
  using (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  );

-- ==============================================================================
-- 13. PROFILES TABLE (User display name, phone, avatar)
-- ==============================================================================

create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  full_name text,
  phone text,
  avatar_url text,
  created_at timestamptz default timezone('utc'::text, now()) not null,
  updated_at timestamptz default timezone('utc'::text, now()) not null
);

alter table profiles enable row level security;

create policy "Users can view own profile" on profiles
  for select
  to authenticated
  using (auth.uid() = id);

create policy "Users can update own profile" on profiles
  for update
  to authenticated
  using (auth.uid() = id);

create policy "Users can insert own profile" on profiles
  for insert
  to authenticated
  with check (auth.uid() = id);

create policy "Service role full access on profiles" on profiles
  for all
  to service_role
  using (true)
  with check (true);

-- ==============================================================================
-- 14. HISTORY TABLE (Activity log for projects/actions)
-- ==============================================================================

create table if not exists history (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  user_email text,
  action text not null,
  details jsonb,
  created_at timestamptz default timezone('utc'::text, now()) not null
);

alter table history enable row level security;

create policy "Users can view own history" on history
  for select
  to authenticated
  using (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  );

create policy "Users can insert own history" on history
  for insert
  to authenticated
  with check (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  );

create policy "Service role full access on history" on history
  for all
  to service_role
  using (true)
  with check (true);

-- ==============================================================================
-- 15. PROMO CODES & REDEMPTIONS TABLES (Server-side Promo & Reviewer Unlocks)
-- ==============================================================================

create table if not exists promo_codes (
  id uuid default uuid_generate_v4() primary key,
  code text not null unique,
  discount_percent integer not null default 100 check (discount_percent >= 1 and discount_percent <= 100),
  is_active boolean not null default true,
  max_uses integer,
  used_count integer not null default 0,
  allowed_user_id uuid references auth.users(id) on delete set null,
  expires_at timestamp with time zone,
  created_at timestamp with time zone default now()
);

create index if not exists idx_promo_codes_code on promo_codes (code);

alter table promo_codes enable row level security;

create policy "Service role full access on promo_codes" on promo_codes
  for all
  to service_role
  using (true)
  with check (true);

create table if not exists promo_redemptions (
  id uuid default uuid_generate_v4() primary key,
  promo_code_id uuid references promo_codes(id) on delete cascade not null,
  user_id uuid references auth.users(id) on delete cascade not null,
  order_id text not null,
  created_at timestamp with time zone default now(),
  unique (promo_code_id, user_id)
);

create index if not exists idx_promo_redemptions_user_id on promo_redemptions (user_id);

alter table promo_redemptions enable row level security;

create policy "Service role full access on promo_redemptions" on promo_redemptions
  for all
  to service_role
  using (true)
  with check (true);

-- ==============================================================================
-- 16. FEEDBACK TABLE (User ratings & support comments)
-- ==============================================================================

create table if not exists feedback (
  id uuid default uuid_generate_v4() primary key,
  user_id uuid references auth.users(id) on delete set null,
  user_email text,
  rating integer not null check (rating >= 1 and rating <= 5),
  comment text,
  email_sent boolean default false,
  metadata jsonb default '{}'::jsonb,
  created_at timestamp with time zone default now()
);

create index if not exists idx_feedback_user_id on feedback (user_id);
create index if not exists idx_feedback_user_email on feedback (user_email);
create index if not exists idx_feedback_created_at on feedback (created_at desc);
create index if not exists idx_feedback_rating on feedback (rating);

alter table feedback enable row level security;

drop policy if exists "Service role full access on feedback" on feedback;
drop policy if exists "Users can insert feedback" on feedback;
drop policy if exists "Users can view own feedback" on feedback;

create policy "Service role full access on feedback" on feedback
  for all
  to service_role
  using (true)
  with check (true);

create policy "Users can insert feedback" on feedback
  for insert
  to authenticated
  with check (
    auth.uid() = user_id
    or (auth.jwt() ->> 'email') = user_email
    or user_id is null
  );

create policy "Users can view own feedback" on feedback
  for select
  to authenticated
  using (
    auth.uid() = user_id
    or (auth.jwt() ->> 'email') = user_email
  );




