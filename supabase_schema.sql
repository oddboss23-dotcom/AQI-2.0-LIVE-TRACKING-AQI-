-- ============================================================================
-- AeroPulse Air Quality Monitor - Supabase Database Schema
-- Run this script in your Supabase SQL Editor to set up the backend table and RLS policies.
-- ============================================================================

-- 1. Create user_preferences table
create table if not exists public.user_preferences (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade not null unique,
  favorite_cities text[] default array['Tokyo', 'New York'],
  alert_threshold integer default 100,
  notification_preferences jsonb default '{"email": true, "daily_digest": true}'::jsonb,
  created_at timestamp with time zone default timezone('utc'::text, now()) not null,
  updated_at timestamp with time zone default timezone('utc'::text, now()) not null
);

-- 2. Indexes for performance
create index if not exists idx_user_preferences_user_id on public.user_preferences(user_id);

-- 3. Row Level Security (RLS)
alter table public.user_preferences enable row level security;

-- Policy: Users can select their own preferences
create policy "Allow individual user select"
  on public.user_preferences
  for select
  using (auth.uid() = user_id);

-- Policy: Users can insert their own preferences
create policy "Allow individual user insert"
  on public.user_preferences
  for insert
  with check (auth.uid() = user_id);

-- Policy: Users can update their own preferences
create policy "Allow individual user update"
  on public.user_preferences
  for update
  using (auth.uid() = user_id);

-- 4. Trigger to automatically update updated_at timestamp
create or replace function public.handle_updated_at()
returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

create trigger set_user_preferences_updated_at
  before update on public.user_preferences
  for each row
  execute function public.handle_updated_at();

-- 5. Trigger to automatically create user_preferences row upon User Signup
create or replace function public.handle_new_user()
returns trigger as $$
begin
  insert into public.user_preferences (user_id, favorite_cities, alert_threshold, notification_preferences)
  values (
    new.id,
    array['Tokyo', 'New York', 'London'],
    100,
    '{"email": true, "daily_digest": true}'::jsonb
  );
  return new;
end;
$$ language plpgsql security definer;

-- Trigger execution on auth.users insert
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();
