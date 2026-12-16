-- ==============================================================================
-- KANAVU ILLAM - USER FEEDBACK SCHEMA & ROW LEVEL SECURITY (RLS)
-- File: database/feedback_schema.sql
-- ==============================================================================

-- 1. Ensure UUID Extension is available
create extension if not exists "uuid-ossp";

-- 2. Create Feedback Table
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

-- 3. High-Performance Query Indexes
create index if not exists idx_feedback_user_id on feedback (user_id);
create index if not exists idx_feedback_user_email on feedback (user_email);
create index if not exists idx_feedback_created_at on feedback (created_at desc);
create index if not exists idx_feedback_rating on feedback (rating);

-- ==============================================================================
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ==============================================================================

-- 4. Enable Row Level Security
alter table feedback enable row level security;

-- 5. Drop any existing policies to prevent duplicate policy errors
drop policy if exists "Service role full access on feedback" on feedback;
drop policy if exists "Users can insert feedback" on feedback;
drop policy if exists "Users can view own feedback" on feedback;

-- 6. Policy: Service Role (Backend Node.js server) full access
create policy "Service role full access on feedback" on feedback
  for all
  to service_role
  using (true)
  with check (true);

-- 7. Policy: Authenticated users can INSERT their feedback
create policy "Users can insert feedback" on feedback
  for insert
  to authenticated
  with check (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
    or user_id is null
  );

-- 8. Policy: Authenticated users can view only their own submitted feedback
create policy "Users can view own feedback" on feedback
  for select
  to authenticated
  using (
    auth.uid() = user_id 
    or (auth.jwt() ->> 'email') = user_email
  );

