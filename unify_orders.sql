-- PANORAMA PRINT: unify order status across public website, admin dashboard and management app.
-- Run once in Supabase SQL Editor for project vtyyrzexxlujzywlhcme.
-- Existing orders are preserved. Legacy order_status values are migrated into orders.status.
alter table public.orders
  add column if not exists status text not null default 'new';

do $$
begin
  if to_regclass('public.order_status') is not null then
    update public.orders o
    set status = case
      when lower(trim(s.status)) in ('جديدة','جديد','nouvelle','new') then 'new'
      when lower(trim(s.status)) in ('مؤكد','confirmée','confirmed') then 'confirmed'
      when lower(trim(s.status)) in ('قيد الإنجاز','en cours','in_progress') then 'in_progress'
      when lower(trim(s.status)) in ('جاهزة','جاهز','prête','ready') then 'ready'
      when lower(trim(s.status)) in ('تم التسليم','livrée','delivered') then 'delivered'
      when lower(trim(s.status)) in ('ملغاة','ملغي','annulée','cancelled') then 'cancelled'
      else o.status
    end
    from public.order_status s
    where s.order_id::text = o.id::text;
  end if;
end $$;

update public.orders
set status = 'new'
where status is null or trim(status) = '';

alter table public.orders alter column status set default 'new';

-- RLS policies are intentionally unchanged. Keep existing admin-only read/update/delete
-- permissions and the public INSERT policy on public.orders.
