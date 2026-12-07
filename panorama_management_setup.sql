-- PANORAMA PRINT: جداول إضافية للتسيير
-- نفّذ هذا الملف مرة واحدة في Supabase > SQL Editor.
create table if not exists public.service_prices (
  id uuid primary key default gen_random_uuid(),
  service_id text not null unique,
  service_name text not null,
  unit_price numeric(12,2) not null default 0 check (unit_price >= 0),
  updated_at timestamptz not null default now()
);

create table if not exists public.order_status (
  id uuid primary key default gen_random_uuid(),
  order_id text not null unique,
  status text not null default 'جديدة',
  notes text,
  updated_at timestamptz not null default now()
);

create table if not exists public.order_payments (
  id uuid primary key default gen_random_uuid(),
  order_id text not null,
  amount numeric(12,2) not null check (amount > 0),
  payment_date date not null default current_date,
  note text,
  created_at timestamptz not null default now()
);

create table if not exists public.business_expenses (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  category text not null default 'عام',
  amount numeric(12,2) not null check (amount > 0),
  expense_date date not null default current_date,
  notes text,
  created_at timestamptz not null default now()
);

create table if not exists public.inventory_items (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null default 'عام',
  unit text not null default 'قطعة',
  quantity numeric(12,2) not null default 0,
  min_quantity numeric(12,2) not null default 0,
  unit_cost numeric(12,2) not null default 0,
  updated_at timestamptz not null default now()
);

create table if not exists public.stock_movements (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.inventory_items(id) on delete cascade,
  movement_type text not null check (movement_type in ('دخول','خروج')),
  quantity numeric(12,2) not null check (quantity > 0),
  note text,
  created_at timestamptz not null default now()
);

alter table public.service_prices enable row level security;
alter table public.order_status enable row level security;
alter table public.order_payments enable row level security;
alter table public.business_expenses enable row level security;
alter table public.inventory_items enable row level security;
alter table public.stock_movements enable row level security;

drop policy if exists "admin manage service prices" on public.service_prices;
create policy "admin manage service prices" on public.service_prices for all to authenticated using (true) with check (true);

drop policy if exists "admin manage order status" on public.order_status;
create policy "admin manage order status" on public.order_status for all to authenticated using (true) with check (true);

drop policy if exists "admin manage order payments" on public.order_payments;
create policy "admin manage order payments" on public.order_payments for all to authenticated using (true) with check (true);

drop policy if exists "admin manage business expenses" on public.business_expenses;
create policy "admin manage business expenses" on public.business_expenses for all to authenticated using (true) with check (true);

drop policy if exists "admin manage inventory items" on public.inventory_items;
create policy "admin manage inventory items" on public.inventory_items for all to authenticated using (true) with check (true);

drop policy if exists "admin manage stock movements" on public.stock_movements;
create policy "admin manage stock movements" on public.stock_movements for all to authenticated using (true) with check (true);
