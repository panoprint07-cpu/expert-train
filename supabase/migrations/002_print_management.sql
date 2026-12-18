-- PANORAMA PRINT management modules
-- Run this file once in Supabase SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.inventory_items (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null,
  category text not null default 'عام',
  unit text not null default 'قطعة',
  quantity numeric(14,3) not null default 0,
  min_quantity numeric(14,3) not null default 0,
  unit_cost numeric(14,2) not null default 0,
  color text,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.inventory_movements (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  item_id uuid not null references public.inventory_items(id) on delete cascade,
  movement_type text not null check (movement_type in ('in','out','adjust')),
  quantity numeric(14,3) not null check (quantity > 0),
  unit_cost numeric(14,2) not null default 0,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  expense_date date not null default current_date,
  category text not null default 'عام',
  description text not null,
  amount numeric(14,2) not null check (amount > 0),
  created_at timestamptz not null default now()
);

create table if not exists public.print_payments (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  order_id text,
  customer_name text,
  payment_type text not null default 'income' check (payment_type in ('income','refund')),
  amount numeric(14,2) not null check (amount > 0),
  payment_date date not null default current_date,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.print_documents (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  doc_type text not null check (doc_type in ('devis','facture')),
  doc_number text not null,
  order_id text,
  customer_name text not null,
  customer_phone text,
  description text not null,
  quantity numeric(14,3) not null default 1,
  unit_price numeric(14,2) not null default 0,
  total numeric(14,2) not null default 0,
  doc_date date not null default current_date,
  notes text,
  created_at timestamptz not null default now(),
  unique(owner_id, doc_number)
);

create table if not exists public.service_prices (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  service_name text not null,
  unit text not null default 'قطعة',
  sale_price numeric(14,2) not null default 0,
  estimated_cost numeric(14,2) not null default 0,
  updated_at timestamptz not null default now(),
  unique(owner_id, service_name)
);

alter table public.inventory_items enable row level security;
alter table public.inventory_movements enable row level security;
alter table public.expenses enable row level security;
alter table public.print_payments enable row level security;
alter table public.print_documents enable row level security;
alter table public.service_prices enable row level security;

do $$
declare t text;
begin
  foreach t in array array['inventory_items','inventory_movements','expenses','print_payments','print_documents','service_prices']
  loop
    execute format('drop policy if exists %I on public.%I', t || '_owner_all', t);
    execute format('create policy %I on public.%I for all to authenticated using (owner_id = auth.uid()) with check (owner_id = auth.uid())', t || '_owner_all', t);
  end loop;
end $$;

create index if not exists inventory_items_owner_idx on public.inventory_items(owner_id);
create index if not exists inventory_movements_item_idx on public.inventory_movements(owner_id,item_id,created_at desc);
create index if not exists expenses_owner_date_idx on public.expenses(owner_id,expense_date desc);
create index if not exists payments_owner_date_idx on public.print_payments(owner_id,payment_date desc);
create index if not exists documents_owner_date_idx on public.print_documents(owner_id,doc_date desc);
create index if not exists service_prices_owner_idx on public.service_prices(owner_id);
