-- ============================================================
-- Motodelivery — Supabase Schema
-- Run this in your Supabase SQL editor (Database → SQL Editor)
-- ============================================================

-- Enable PostGIS (available by default on hosted Supabase)
create extension if not exists postgis;

-- ============================================================
-- PROFILES
-- ============================================================
create table if not exists public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  full_name   text not null,
  phone       text not null,
  role        text not null check (role in ('customer', 'rider')),
  created_at  timestamptz not null default now()
);

alter table public.profiles enable row level security;

create policy "Users can view own profile"
  on public.profiles for select
  using (auth.uid() = id);

create policy "Users can update own profile"
  on public.profiles for update
  using (auth.uid() = id);

create policy "Users can insert own profile"
  on public.profiles for insert
  with check (auth.uid() = id);

-- ============================================================
-- RIDERS
-- ============================================================
create table if not exists public.riders (
  id          uuid primary key references public.profiles(id) on delete cascade,
  latitude    double precision,
  longitude   double precision,
  is_online   boolean not null default false,
  rating      double precision not null default 5.0,
  updated_at  timestamptz not null default now()
);

alter table public.riders enable row level security;

-- Anyone logged in can read rider locations (for matching + tracking)
create policy "Authenticated can read riders"
  on public.riders for select
  using (auth.role() = 'authenticated');

-- Only the rider can update their own row
create policy "Rider can update own row"
  on public.riders for update
  using (auth.uid() = id);

create policy "Rider can insert own row"
  on public.riders for insert
  with check (auth.uid() = id);

-- ============================================================
-- DELIVERIES
-- ============================================================
create type delivery_status as enum (
  'requested',
  'accepted',
  'en_route_pickup',
  'picked_up',
  'en_route_delivery',
  'delivered',
  'cancelled'
);

create table if not exists public.deliveries (
  id                uuid primary key default gen_random_uuid(),
  customer_id       uuid not null references public.profiles(id),
  rider_id          uuid references public.profiles(id),
  pickup_lat        double precision not null,
  pickup_lng        double precision not null,
  pickup_address    text not null,
  drop_lat          double precision not null,
  drop_lng          double precision not null,
  drop_address      text not null,
  item_description  text not null,
  status            delivery_status not null default 'requested',
  price             double precision,
  created_at        timestamptz not null default now(),
  completed_at      timestamptz
);

alter table public.deliveries enable row level security;

-- Customer sees their own deliveries
create policy "Customer sees own deliveries"
  on public.deliveries for select
  using (auth.uid() = customer_id);

-- Rider sees deliveries assigned to them OR unassigned ones
create policy "Rider sees relevant deliveries"
  on public.deliveries for select
  using (
    auth.uid() = rider_id
    or (rider_id is null and status = 'requested')
  );

-- Customer can create deliveries
create policy "Customer can create delivery"
  on public.deliveries for insert
  with check (auth.uid() = customer_id);

-- Customer can cancel their own delivery
create policy "Customer can cancel delivery"
  on public.deliveries for update
  using (auth.uid() = customer_id and status = 'requested');

-- Rider can update status of their delivery
create policy "Rider can update delivery status"
  on public.deliveries for update
  using (auth.uid() = rider_id);

-- Rider can accept an unassigned delivery (sets rider_id)
create policy "Rider can accept delivery"
  on public.deliveries for update
  using (rider_id is null and status = 'requested');

-- ============================================================
-- TRACKING LOGS
-- ============================================================
create table if not exists public.tracking_logs (
  id          uuid primary key default gen_random_uuid(),
  delivery_id uuid not null references public.deliveries(id) on delete cascade,
  rider_id    uuid not null references public.profiles(id),
  latitude    double precision not null,
  longitude   double precision not null,
  recorded_at timestamptz not null default now()
);

alter table public.tracking_logs enable row level security;

create policy "Delivery participants can read tracking"
  on public.tracking_logs for select
  using (
    auth.uid() = rider_id
    or exists (
      select 1 from public.deliveries d
      where d.id = delivery_id and d.customer_id = auth.uid()
    )
  );

create policy "Rider can insert tracking logs"
  on public.tracking_logs for insert
  with check (auth.uid() = rider_id);

-- ============================================================
-- PROOFS
-- ============================================================
create table if not exists public.proofs (
  id          uuid primary key default gen_random_uuid(),
  delivery_id uuid not null references public.deliveries(id) on delete cascade,
  type        text not null check (type in ('pickup', 'delivery')),
  photo_url   text not null,
  created_at  timestamptz not null default now()
);

alter table public.proofs enable row level security;

create policy "Delivery participants can view proofs"
  on public.proofs for select
  using (
    exists (
      select 1 from public.deliveries d
      where d.id = delivery_id
        and (d.customer_id = auth.uid() or d.rider_id = auth.uid())
    )
  );

create policy "Authenticated can insert proofs"
  on public.proofs for insert
  with check (auth.role() = 'authenticated');

-- ============================================================
-- REALTIME
-- Enable Realtime on these tables in Supabase Dashboard →
-- Database → Replication → select: riders, deliveries
-- ============================================================
