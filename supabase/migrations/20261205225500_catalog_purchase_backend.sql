-- Applied directly to Supabase project svnhtntphdbmcyshrcgk.
-- Generated from the verified SQL implementation; keep in source control.
alter table public.profiles
  add column if not exists referred_by uuid references public.profiles(id) on delete set null,
  add column if not exists reseller_markup numeric(7,2) not null default 0,
  add column if not exists earned_total numeric(14,2) not null default 0;
alter table public.profiles drop constraint if exists profiles_reseller_markup_range;
alter table public.profiles add constraint profiles_reseller_markup_range check (reseller_markup >= 0 and reseller_markup <= 100);
alter table public.profiles drop constraint if exists profiles_earned_total_nonnegative;
alter table public.profiles add constraint profiles_earned_total_nonnegative check (earned_total >= 0);
alter table public.orders
  add column if not exists request_key uuid,
  add column if not exists referral_user_id uuid references public.profiles(id) on delete set null,
  add column if not exists referral_profit numeric(14,2) not null default 0,
  add column if not exists order_code text;
create unique index if not exists orders_user_request_key_uidx
  on public.orders(user_id, request_key) where request_key is not null;

create or replace function public.server_create_catalog_purchase(
  p_user_id uuid, p_product_id text, p_quantity integer, p_request_key uuid
) returns jsonb language plpgsql security definer set search_path = ''
as $$
declare
  v_product public.catalog_products%rowtype;
  v_buyer public.profiles%rowtype;
  v_referrer public.profiles%rowtype;
  v_settings jsonb;
  v_reseller_on boolean := true;
  v_max_markup numeric := 30;
  v_markup numeric := 0;
  v_base numeric(14,2);
  v_unit numeric(14,2);
  v_total numeric(14,2);
  v_profit numeric(14,2) := 0;
  v_balance numeric(14,2);
  v_order_id uuid;
  v_order_code text;
  v_existing public.orders%rowtype;
  v_item jsonb;
  v_wallet record;
begin
  if p_user_id is null or p_product_id is null or length(p_product_id) < 1
     or p_quantity is null or p_quantity < 1 or p_quantity > 1000 or p_request_key is null then
    raise exception 'Invalid purchase request' using errcode = '22023';
  end if;
  perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text || ':' || p_request_key::text, 0));
  select * into v_existing from public.orders where user_id = p_user_id and request_key = p_request_key;
  if found then
    return jsonb_build_object('ok',true,'duplicate',true,'order_id',v_existing.id,
      'order_code',v_existing.order_code,'total',v_existing.total,'status',v_existing.status);
  end if;
  select * into v_buyer from public.profiles where id = p_user_id;
  if not found then raise exception 'Buyer profile not found' using errcode = 'P0002'; end if;
  select * into v_product from public.catalog_products where id = p_product_id and is_active = true for update;
  if not found then raise exception 'Product unavailable' using errcode = 'P0002'; end if;
  if coalesce((v_product.data->>'stock')::integer,0) < p_quantity then
    raise exception 'Insufficient stock' using errcode = '22023';
  end if;
  v_base := round(coalesce((v_product.data->>'price')::numeric,0),2);
  if v_base <= 0 then raise exception 'Invalid product price' using errcode = '22023'; end if;
  select value into v_settings from public.marketplace_settings where key = 'reseller_settings';
  if v_settings is not null then
    v_reseller_on := coalesce((v_settings->>'resellerOn')::boolean,true);
    v_max_markup := coalesce((v_settings->>'resMax')::numeric,30);
  end if;
  if v_max_markup < 0 or v_max_markup > 100 then
    raise exception 'Invalid marketplace markup settings' using errcode = '22023';
  end if;
  if v_buyer.referred_by is not null then
    select * into v_referrer from public.profiles where id = v_buyer.referred_by;
    if found and v_reseller_on then
      v_markup := least(greatest(coalesce(v_referrer.reseller_markup,0),0),v_max_markup);
      if v_markup > 0 then v_profit := round(v_base * (v_markup / 100) * p_quantity,2); end if;
    else v_referrer := null;
    end if;
  end if;
  v_unit := round(v_base * (1 + v_markup / 100),2);
  v_total := round(v_unit * p_quantity,2);
  for v_wallet in
    select wa.user_id,wa.balance from public.wallet_accounts wa
    where wa.user_id = p_user_id or (v_referrer.id is not null and wa.user_id = v_referrer.id)
    order by wa.user_id for update
  loop
    if v_wallet.user_id = p_user_id then v_balance := v_wallet.balance; end if;
  end loop;
  if v_balance is null then raise exception 'Wallet not found' using errcode = 'P0002'; end if;
  if v_balance < v_total then raise exception 'Insufficient wallet balance' using errcode = '22023'; end if;
  update public.wallet_accounts set balance = balance - v_total,updated_at = now() where user_id = p_user_id;
  insert into public.wallet_transactions(user_id,amount,transaction_type,status,reference,description)
  values(p_user_id,-v_total,'purchase_debit','completed',p_request_key::text,'Catalogue purchase ' || p_product_id);
  update public.catalog_products set data = jsonb_set(
    jsonb_set(data,'{stock}',to_jsonb(coalesce((data->>'stock')::integer,0)-p_quantity)),
    '{sold}',to_jsonb(coalesce((data->>'sold')::integer,0)+p_quantity)
  ),updated_at = now() where id = p_product_id;
  if v_referrer.id is not null and v_profit > 0 then
    update public.wallet_accounts set balance = balance + v_profit,updated_at = now() where user_id = v_referrer.id;
    update public.profiles set earned_total = earned_total + v_profit,updated_at = now() where id = v_referrer.id;
    insert into public.wallet_transactions(user_id,amount,transaction_type,status,reference,description)
    values(v_referrer.id,v_profit,'referral_markup_credit','completed',p_request_key::text,'Referral markup from purchase ' || p_product_id);
  end if;
  v_order_id := gen_random_uuid();
  v_order_code := 'WM' || upper(substr(replace(v_order_id::text,'-',''),1,12));
  v_item := jsonb_build_object('product_id',p_product_id,'name',coalesce(v_product.data->'name',to_jsonb(p_product_id)),
    'quantity',p_quantity,'unit_price',v_unit,'official_unit_price',v_base,'line_total',v_total,'referral_profit',v_profit);
  insert into public.orders(id,user_id,items,subtotal,total,currency,status,request_key,referral_user_id,referral_profit,order_code)
  values(v_order_id,p_user_id,jsonb_build_array(v_item),round(v_base*p_quantity,2),v_total,'USD','processing',
    p_request_key,v_referrer.id,v_profit,v_order_code);
  return jsonb_build_object('ok',true,'duplicate',false,'order_id',v_order_id,'order_code',v_order_code,
    'total',v_total,'unit_price',v_unit,'status','processing');
end;
$$;
revoke all on function public.server_create_catalog_purchase(uuid,text,integer,uuid) from public,anon,authenticated;
grant execute on function public.server_create_catalog_purchase(uuid,text,integer,uuid) to service_role;
