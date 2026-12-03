-- Atelier Market foundation: PostgreSQL + Supabase Auth.
-- Apply with: supabase db push
create extension if not exists pgcrypto;

create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to anon, authenticated;

do $$ begin create type public.account_role as enum ('buyer','seller','owner'); exception when duplicate_object then null; end $$;
do $$ begin create type public.account_status as enum ('active','banned'); exception when duplicate_object then null; end $$;
do $$ begin create type public.product_condition as enum ('mint','excellent','good','fair'); exception when duplicate_object then null; end $$;
do $$ begin create type public.product_status as enum ('draft','active','archived'); exception when duplicate_object then null; end $$;
do $$ begin create type public.order_status as enum ('paid','processing','shipped','delivered','cancelled'); exception when duplicate_object then null; end $$;
do $$ begin create type public.fulfillment_status as enum ('processing','shipped','delivered','cancelled'); exception when duplicate_object then null; end $$;
do $$ begin create type public.payment_status as enum ('simulated_paid','simulated_declined'); exception when duplicate_object then null; end $$;

create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 email text unique not null,
 display_name text not null check (char_length(display_name) between 2 and 60),
 avatar_url text,
 bio text check (bio is null or char_length(bio)<=300),
 role public.account_role not null default 'buyer',
 status public.account_status not null default 'active',
 default_address jsonb,
 created_at timestamptz not null default now()
);
create table if not exists public.shops (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid unique references public.profiles(id) on delete set null,
 name text not null unique check (char_length(name) between 3 and 40),
 slug text not null unique,
 tagline text not null default '' check (char_length(tagline)<=80),
 description text not null default '' check (char_length(description)<=1200),
 logo_url text, banner_url text, accent_color text not null default '#A9722F',
 location text not null default '',
 dispatch_window text not null default 'Ships in 2–3 business days',
 returns_policy text not null default '',
 is_demo boolean not null default false,
 created_at timestamptz not null default now()
);
create table if not exists public.categories (
 id uuid primary key default gen_random_uuid(),
 name text not null unique, slug text not null unique, description text not null default '',
 image_url text, sort_order integer not null default 0, is_active boolean not null default true
);
create table if not exists public.products (
 id uuid primary key default gen_random_uuid(),
 shop_id uuid not null references public.shops(id),
 seller_id uuid references public.profiles(id) on delete set null,
 title text not null check (char_length(title) between 3 and 100),
 slug text not null unique,
 description text not null default '',
 price_cents integer not null check (price_cents>0),
 compare_at_price_cents integer check (compare_at_price_cents is null or compare_at_price_cents>price_cents),
 currency text not null default 'USD' check (currency='USD'),
 category_id uuid references public.categories(id),
 tags text[] not null default '{}',
 brand text,
 condition public.product_condition not null default 'good',
 year_estimate integer check (year_estimate is null or year_estimate between 1900 and 2100),
 included_accessories text,
 stock integer not null default 0 check (stock>=0),
 images text[] not null default '{}',
 status public.product_status not null default 'draft',
 is_featured boolean not null default false,
 free_shipping boolean not null default false,
 rating_avg numeric(2,1) not null default 0,
 review_count integer not null default 0,
 created_at timestamptz not null default now(),
 updated_at timestamptz not null default now(),
 check (cardinality(tags)<=8), check (cardinality(images)<=6)
);
create table if not exists public.orders (
 id uuid primary key default gen_random_uuid(),
 order_number text not null unique,
 buyer_id uuid not null references public.profiles(id),
 status public.order_status not null default 'paid',
 subtotal_cents integer not null check (subtotal_cents>=0),
 shipping_cents integer not null check (shipping_cents>=0),
 total_cents integer not null check (total_cents>=0),
 currency text not null default 'USD',
 shipping_address jsonb not null,
 note text,
 payment_status public.payment_status not null,
 card_last4 text,
 placed_at timestamptz not null default now()
);
create table if not exists public.order_items (
 id uuid primary key default gen_random_uuid(),
 order_id uuid not null references public.orders(id) on delete cascade,
 product_id uuid references public.products(id) on delete set null,
 seller_id uuid references public.profiles(id) on delete set null,
 shop_id uuid not null references public.shops(id),
 title_snapshot text not null,
 image_snapshot text,
 unit_price_cents integer not null check (unit_price_cents>=0),
 quantity integer not null check (quantity>0),
 fulfillment_status public.fulfillment_status not null default 'processing',
 reviewed boolean not null default false
);
create table if not exists public.cart_items (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 product_id uuid not null references public.products(id) on delete cascade,
 quantity integer not null check (quantity>0),
 created_at timestamptz not null default now(),
 unique(user_id,product_id)
);
create table if not exists public.wishlist_items (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 product_id uuid not null references public.products(id) on delete cascade,
 created_at timestamptz not null default now(),
 unique(user_id,product_id)
);
create table if not exists public.reviews (
 id uuid primary key default gen_random_uuid(),
 product_id uuid not null references public.products(id) on delete cascade,
 order_item_id uuid not null references public.order_items(id) on delete cascade,
 buyer_id uuid not null references public.profiles(id),
 author_name text not null,
 rating integer not null check (rating between 1 and 5),
 title text not null check (char_length(title)<=80),
 body text not null check (char_length(body)<=1200),
 seller_reply text check (seller_reply is null or char_length(seller_reply)<=500),
 seller_replied_at timestamptz,
 created_at timestamptz not null default now(),
 unique(product_id,buyer_id,order_item_id)
);
create table if not exists public.platform_settings (
 id boolean primary key default true check(id),
 site_name text not null default 'Atelier Market',
 logo_url text, favicon_url text, accent_color text not null default '#A9722F',
 accent_dark_color text not null default '#C99455',
 hero_eyebrow text not null default 'Curated vintage gear',
 hero_title text not null default 'Gear with a past. Ready for its next frame.',
 hero_subtitle text not null default '',
 hero_image_url text,
 primary_cta_label text not null default 'Browse the collection',
 primary_cta_href text not null default '/browse',
 secondary_cta_label text not null default 'Open a shop',
 secondary_cta_href text not null default '/sell',
 announcement_text text not null default '',
 announcement_enabled boolean not null default false,
 featured_product_ids uuid[] not null default '{}',
 section_visibility jsonb not null default '{"featured":true,"recommended":true,"newArrivals":true,"shopSpotlight":true,"newsletter":true}'::jsonb,
 free_shipping_threshold_cents integer not null default 25000,
 flat_shipping_cents integer not null default 1200,
 currency_rates jsonb not null default '{"EUR":0.92,"GBP":0.79}'::jsonb,
 enabled_currencies text[] not null default array['USD','EUR','GBP'],
 support_email text not null default '',
 default_returns_policy text not null default '',
 updated_at timestamptz not null default now()
);
insert into public.platform_settings(id) values(true) on conflict(id) do nothing;

create or replace function private.is_owner() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles where id=auth.uid() and role='owner' and status='active')
$$;
create or replace function private.is_active_user() returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles where id=auth.uid() and status='active')
$$;
revoke all on function private.is_owner() from public;
revoke all on function private.is_active_user() from public;
grant execute on function private.is_owner() to anon, authenticated;
grant execute on function private.is_active_user() to authenticated;
create or replace function private.handle_new_user() returns trigger language plpgsql security definer set search_path='' as $$
declare assigned_role public.account_role := 'buyer';
 v_display_name text;
begin
 perform pg_advisory_xact_lock(78192341);
 if not exists(select 1 from public.profiles where role='owner') then assigned_role := 'owner'; end if;
 v_display_name := left(trim(coalesce(nullif(new.raw_user_meta_data->>'display_name',''),split_part(new.email,'@',1))),60);
 if char_length(v_display_name)<2 then v_display_name := 'Atelier member'; end if;
 insert into public.profiles(id,email,display_name,role)
 values(new.id,new.email,v_display_name,assigned_role);
 return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure private.handle_new_user();

alter table public.profiles enable row level security;
alter table public.shops enable row level security;
alter table public.categories enable row level security;
alter table public.products enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.cart_items enable row level security;
alter table public.wishlist_items enable row level security;
alter table public.reviews enable row level security;
alter table public.platform_settings enable row level security;

drop policy if exists "profiles public safe read" on public.profiles;
create policy "profiles read own or owner" on public.profiles for select using (id=auth.uid() or private.is_owner());
create policy "profiles update own" on public.profiles for update using (id=auth.uid() and private.is_active_user()) with check (id=auth.uid() and private.is_active_user());
revoke update on public.profiles from authenticated;
grant update(display_name,avatar_url,bio,default_address) on public.profiles to authenticated;

create policy "shops public read" on public.shops for select using (true);
create policy "shops owner insert" on public.shops for insert with check (owner_id=auth.uid() and private.is_active_user());
create policy "shops owner update" on public.shops for update using (owner_id=auth.uid() or private.is_owner()) with check (owner_id=auth.uid() or private.is_owner());

create policy "active categories public read" on public.categories for select using (is_active or private.is_owner());
create policy "owner manages categories" on public.categories for all using (private.is_owner()) with check (private.is_owner());

create policy "active products public read" on public.products for select using (status='active' or seller_id=auth.uid() or private.is_owner());
create policy "seller manages own products" on public.products for all using (seller_id=auth.uid() or private.is_owner()) with check ((seller_id=auth.uid() and exists(select 1 from public.shops s where s.id=shop_id and s.owner_id=auth.uid())) or private.is_owner());

create or replace function private.is_seller_order(p_order_id uuid) returns boolean
language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.order_items where order_id=p_order_id and seller_id=auth.uid())
$$;
revoke all on function private.is_seller_order(uuid) from public;
grant execute on function private.is_seller_order(uuid) to authenticated;
create policy "buyer seller owner read orders" on public.orders for select using (
 buyer_id=auth.uid() or private.is_owner() or private.is_seller_order(id)
);
create policy "buyer reads own order items" on public.order_items for select using (
 private.is_owner() or seller_id=auth.uid() or exists(select 1 from public.orders o where o.id=order_id and o.buyer_id=auth.uid())
);
create policy "seller updates own fulfillment" on public.order_items for update using (seller_id=auth.uid() or private.is_owner()) with check (seller_id=auth.uid() or private.is_owner());

create policy "cart own rows" on public.cart_items for all using (user_id=auth.uid() and private.is_active_user()) with check (user_id=auth.uid() and private.is_active_user());
create policy "wishlist own rows" on public.wishlist_items for all using (user_id=auth.uid() and private.is_active_user()) with check (user_id=auth.uid() and private.is_active_user());

create policy "reviews public read" on public.reviews for select using (true);
create policy "verified buyer creates review" on public.reviews for insert with check (
 buyer_id=auth.uid() and exists(select 1 from public.order_items oi join public.orders o on o.id=oi.order_id
 where oi.id=public.reviews.order_item_id and oi.product_id=public.reviews.product_id and oi.seller_id is not null
 and o.buyer_id=auth.uid() and oi.fulfillment_status='delivered' and oi.reviewed=false)
);
create policy "seller replies to own product reviews" on public.reviews for update using (
 exists(select 1 from public.products p join public.shops s on s.id=p.shop_id where p.id=product_id and s.owner_id=auth.uid())
) with check (
 exists(select 1 from public.products p join public.shops s on s.id=p.shop_id where p.id=product_id and s.owner_id=auth.uid())
);

create policy "settings public read" on public.platform_settings for select using (true);
create policy "owner updates settings" on public.platform_settings for update using (private.is_owner()) with check (private.is_owner());

-- Explicit Data API grants: newer Supabase projects do not automatically expose
-- newly created public-schema tables. RLS remains the row-level authorization layer.
grant usage on schema public to anon, authenticated;
grant select on public.shops, public.categories, public.products, public.reviews, public.platform_settings to anon, authenticated;
grant select on public.profiles to authenticated;
grant update(display_name,avatar_url,bio,default_address) on public.profiles to authenticated;
grant insert,update,delete on public.shops to authenticated;
grant insert,update,delete on public.products to authenticated;
grant select on public.orders, public.order_items to authenticated;
grant update(fulfillment_status) on public.order_items to authenticated;
grant select,insert,update,delete on public.cart_items, public.wishlist_items to authenticated;
grant insert on public.reviews to authenticated;
grant update(seller_reply,seller_replied_at) on public.reviews to authenticated;
grant insert,update,delete on public.categories to authenticated;
grant update on public.platform_settings to authenticated;

create index if not exists products_category_status_idx on public.products(category_id,status);
create index if not exists products_shop_status_idx on public.products(shop_id,status);
create index if not exists orders_buyer_placed_idx on public.orders(buyer_id,placed_at desc);
create index if not exists order_items_seller_idx on public.order_items(seller_id);
create index if not exists reviews_product_created_idx on public.reviews(product_id,created_at desc);

-- Atomic simulated checkout. Prices, shipping and stock are calculated server-side.
create sequence if not exists public.atelier_order_number_seq start 1042;
create or replace function public.create_market_order(
 p_shipping_address jsonb,
 p_items jsonb,
 p_note text default null,
 p_card_last4 text default null
) returns jsonb
language plpgsql
security definer
set search_path=''
as $$
declare
 v_order_id uuid := gen_random_uuid();
 v_order_number text;
 v_subtotal integer := 0;
 v_shipping integer := 0;
 v_total integer := 0;
 v_threshold integer;
 v_flat_shipping integer;
 v_item jsonb;
 v_product public.products%rowtype;
 v_qty integer;
begin
 if auth.uid() is null or not private.is_active_user() then
   raise exception 'An active signed-in account is required';
 end if;
 if p_items is null or jsonb_typeof(p_items) is distinct from 'array' or jsonb_array_length(p_items)=0 then
   raise exception 'Your cart is empty';
 end if;
 if exists(select 1 from jsonb_array_elements(p_items) item group by item->>'product_id' having count(*)>1) then
   raise exception 'Duplicate products must be combined into one cart line';
 end if;
 if p_shipping_address is null or jsonb_typeof(p_shipping_address) <> 'object' then
   raise exception 'A valid shipping address is required';
 end if;

 for v_item in select value from jsonb_array_elements(p_items)
 loop
   v_qty := (v_item->>'quantity')::integer;
   if v_qty is null or v_qty < 1 then raise exception 'Invalid quantity'; end if;
   select * into v_product from public.products
     where id=(v_item->>'product_id')::uuid and status='active' for update;
   if not found then raise exception 'A listing is no longer available'; end if;
   if v_product.stock < v_qty then raise exception 'Insufficient stock for %',v_product.title; end if;
   v_subtotal := v_subtotal + (v_product.price_cents*v_qty);
 end loop;

 select free_shipping_threshold_cents,flat_shipping_cents
 into v_threshold,v_flat_shipping from public.platform_settings where id=true;
 v_shipping := case when v_subtotal >= coalesce(v_threshold,25000) then 0 else coalesce(v_flat_shipping,1200) end;
 v_total := v_subtotal+v_shipping;
 v_order_number := 'AM-'||lpad(nextval('public.atelier_order_number_seq')::text,4,'0');

 insert into public.orders(id,order_number,buyer_id,status,subtotal_cents,shipping_cents,total_cents,
   shipping_address,note,payment_status,card_last4)
 values(v_order_id,v_order_number,auth.uid(),'paid',v_subtotal,v_shipping,v_total,
   p_shipping_address,p_note,'simulated_paid',right(coalesce(p_card_last4,''),4));

 for v_item in select value from jsonb_array_elements(p_items)
 loop
   v_qty := (v_item->>'quantity')::integer;
   select * into v_product from public.products
     where id=(v_item->>'product_id')::uuid and status='active' for update;
   insert into public.order_items(order_id,product_id,seller_id,shop_id,title_snapshot,image_snapshot,
     unit_price_cents,quantity,fulfillment_status)
   values(v_order_id,v_product.id,v_product.seller_id,v_product.shop_id,v_product.title,
     v_product.images[1],v_product.price_cents,v_qty,'processing');
   update public.products set stock=stock-v_qty,updated_at=now() where id=v_product.id;
 end loop;
 delete from public.cart_items where user_id=auth.uid();
 return jsonb_build_object('id',v_order_id,'order_number',v_order_number,
   'subtotal_cents',v_subtotal,'shipping_cents',v_shipping,'total_cents',v_total);
end $$;
revoke all on function public.create_market_order(jsonb,jsonb,text,text) from public;
grant execute on function public.create_market_order(jsonb,jsonb,text,text) to authenticated;

-- A shop owner is promoted to seller without allowing clients to write role fields.
create or replace function private.promote_shop_owner() returns trigger
language plpgsql security definer set search_path='' as $$
begin
 update public.profiles set role='seller' where id=new.owner_id and role='buyer';
 return new;
end $$;
drop trigger if exists on_shop_created_promote_owner on public.shops;
create trigger on_shop_created_promote_owner after insert on public.shops
for each row when (new.owner_id is not null) execute procedure private.promote_shop_owner();

-- Owner-only role and ban management; an owner cannot lock themselves out.
create or replace function public.admin_set_profile_access(
 p_profile_id uuid, p_role public.account_role, p_status public.account_status
) returns void language plpgsql security definer set search_path='' as $$
begin
 if not private.is_owner() then raise exception 'Owner access required'; end if;
 if p_profile_id=auth.uid() and (p_role<>'owner' or p_status<>'active') then
   raise exception 'You cannot demote or ban your own account';
 end if;
 update public.profiles set role=p_role,status=p_status where id=p_profile_id;
 if not found then raise exception 'Profile not found'; end if;
end $$;
revoke all on function public.admin_set_profile_access(uuid,public.account_role,public.account_status) from public;
grant execute on function public.admin_set_profile_access(uuid,public.account_role,public.account_status) to authenticated;
