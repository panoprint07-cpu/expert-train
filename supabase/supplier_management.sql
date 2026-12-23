-- PANORAMA GESTION: supplier accounts and atomic inventory purchase registration
create table if not exists public.suppliers (
 id uuid primary key default gen_random_uuid(),
 name text not null,
 phone text,
 address text,
 notes text,
 created_at timestamptz not null default now()
);
create table if not exists public.supplier_purchases (
 id uuid primary key default gen_random_uuid(),
 supplier_id uuid references public.suppliers(id) on delete set null,
 item_id uuid not null references public.inventory_items(id) on delete restrict,
 item_name text not null,
 quantity numeric(12,2) not null check (quantity > 0),
 total_amount numeric(12,2) not null check (total_amount > 0),
 paid_amount numeric(12,2) not null default 0 check (paid_amount >= 0 and paid_amount <= total_amount),
 purchase_date date not null default current_date,
 notes text,
 created_at timestamptz not null default now()
);
create table if not exists public.supplier_payments (
 id uuid primary key default gen_random_uuid(),
 supplier_id uuid not null references public.suppliers(id) on delete restrict,
 amount numeric(12,2) not null check (amount > 0),
 payment_date date not null default current_date,
 notes text,
 created_at timestamptz not null default now()
);
alter table public.suppliers enable row level security;
alter table public.supplier_purchases enable row level security;
alter table public.supplier_payments enable row level security;
drop policy if exists "suppliers_authenticated_all" on public.suppliers;
create policy "suppliers_authenticated_all" on public.suppliers for all to authenticated using (true) with check (true);
drop policy if exists "supplier_purchases_authenticated_all" on public.supplier_purchases;
create policy "supplier_purchases_authenticated_all" on public.supplier_purchases for all to authenticated using (true) with check (true);
drop policy if exists "supplier_payments_authenticated_all" on public.supplier_payments;
create policy "supplier_payments_authenticated_all" on public.supplier_payments for all to authenticated using (true) with check (true);
grant select, insert, update, delete on public.suppliers, public.supplier_purchases, public.supplier_payments to authenticated;
create or replace function public.register_inventory_purchase(
 p_item_id uuid,
 p_supplier_id uuid,
 p_quantity numeric,
 p_total_amount numeric,
 p_paid_amount numeric,
 p_purchase_date date,
 p_notes text default null
) returns uuid
language plpgsql
security invoker
set search_path = ''
as $$
declare
 v_item public.inventory_items%rowtype;
 v_new_quantity numeric;
 v_new_cost numeric;
 v_purchase_id uuid;
 v_detail text;
begin
 if auth.uid() is null then raise exception 'Authentication required'; end if;
 if p_quantity is null or p_quantity <= 0 or p_total_amount is null or p_total_amount <= 0
    or p_paid_amount is null or p_paid_amount < 0 or p_paid_amount > p_total_amount then
   raise exception 'Invalid purchase quantity or amounts';
 end if;
 select * into v_item from public.inventory_items where id = p_item_id for update;
 if not found then raise exception 'Inventory item not found'; end if;
 if p_supplier_id is not null and not exists(select 1 from public.suppliers where id=p_supplier_id) then
   raise exception 'Supplier not found';
 end if;
 v_new_quantity := coalesce(v_item.quantity,0) + p_quantity;
 v_new_cost := ((coalesce(v_item.quantity,0)*coalesce(v_item.unit_cost,0))+p_total_amount)/v_new_quantity;
 v_detail := concat('شراء مواد | المورد: ',coalesce((select name from public.suppliers where id=p_supplier_id),'غير محدد'),
   ' | الكمية: ',p_quantity,' ',coalesce(v_item.unit,''),' | ملاحظات: ',coalesce(p_notes,''));
 insert into public.supplier_purchases(supplier_id,item_id,item_name,quantity,total_amount,paid_amount,purchase_date,notes)
 values(p_supplier_id,p_item_id,v_item.name,p_quantity,p_total_amount,p_paid_amount,coalesce(p_purchase_date,current_date),p_notes)
 returning id into v_purchase_id;
 insert into public.business_expenses(title,category,amount,expense_date,notes)
 values('شراء مواد — '||v_item.name,'Matières premières',p_total_amount,coalesce(p_purchase_date,current_date),v_detail);
 insert into public.stock_movements(item_id,movement_type,quantity,note)
 values(p_item_id,'دخول',p_quantity,v_detail);
 update public.inventory_items
 set quantity=v_new_quantity,unit_cost=v_new_cost,updated_at=now()
 where id=p_item_id;
 return v_purchase_id;
end;
$$;
revoke execute on function public.register_inventory_purchase(uuid,uuid,numeric,numeric,numeric,date,text) from public, anon;
grant execute on function public.register_inventory_purchase(uuid,uuid,numeric,numeric,numeric,date,text) to authenticated;
