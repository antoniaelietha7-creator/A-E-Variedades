-- E & A Variedades — configuração inicial do Supabase
-- Execute este script no Supabase > SQL Editor > New query.

create extension if not exists pgcrypto;

create table if not exists public.products (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  category text not null,
  price numeric(12,2) not null check (price >= 0),
  image_url text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.admin_users (
  user_id uuid primary key references auth.users(id) on delete cascade,
  created_at timestamptz not null default now()
);

alter table public.products enable row level security;
alter table public.admin_users enable row level security;

-- Qualquer visitante pode consultar somente produtos ativos.
drop policy if exists "Public can view active products" on public.products;
create policy "Public can view active products"
on public.products for select to anon, authenticated
using (active = true or exists (
  select 1 from public.admin_users a where a.user_id = auth.uid()
));

-- Somente usuários explicitamente cadastrados em admin_users podem gerenciar produtos.
drop policy if exists "Admins can insert products" on public.products;
create policy "Admins can insert products"
on public.products for insert to authenticated
with check (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

drop policy if exists "Admins can update products" on public.products;
create policy "Admins can update products"
on public.products for update to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = auth.uid()))
with check (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

drop policy if exists "Admins can delete products" on public.products;
create policy "Admins can delete products"
on public.products for delete to authenticated
using (exists (select 1 from public.admin_users a where a.user_id = auth.uid()));

-- O administrador só consegue consultar o próprio registro.
drop policy if exists "Admins can view own admin record" on public.admin_users;
create policy "Admins can view own admin record"
on public.admin_users for select to authenticated
using (user_id = auth.uid());

-- Bucket público para exibir fotos no catálogo.
insert into storage.buckets (id, name, public)
values ('product-images', 'product-images', true)
on conflict (id) do update set public = true;

-- Visitantes podem visualizar imagens; somente administradores podem enviar, alterar ou apagar.
drop policy if exists "Public can view product images" on storage.objects;
create policy "Public can view product images"
on storage.objects for select to anon, authenticated
using (bucket_id = 'product-images');

drop policy if exists "Admins can upload product images" on storage.objects;
create policy "Admins can upload product images"
on storage.objects for insert to authenticated
with check (bucket_id = 'product-images' and exists (
  select 1 from public.admin_users a where a.user_id = auth.uid()
));

drop policy if exists "Admins can update product images" on storage.objects;
create policy "Admins can update product images"
on storage.objects for update to authenticated
using (bucket_id = 'product-images' and exists (
  select 1 from public.admin_users a where a.user_id = auth.uid()
))
with check (bucket_id = 'product-images' and exists (
  select 1 from public.admin_users a where a.user_id = auth.uid()
));

drop policy if exists "Admins can delete product images" on storage.objects;
create policy "Admins can delete product images"
on storage.objects for delete to authenticated
using (bucket_id = 'product-images' and exists (
  select 1 from public.admin_users a where a.user_id = auth.uid()
));

-- Cadastro inicial dos nove produtos que já estavam no catálogo.
insert into public.products (name, category, price, image_url, active)
select v.name, v.category, v.price, v.image_url, true
from (values
 ('Tênis Olympikus Original - Anyway 2','Calçados',180.00,'images/produto-01.jpg'),
 ('Câmera Panorama Wi-Fi','Eletrônicos',130.00,'images/produto-02.jpg'),
 ('Câmera IP Inteligente Wi-Fi HD','Eletrônicos',150.00,'images/produto-03.jpg'),
 ('Micro Retífica Titanium Turbo','Ferramentas',299.99,'images/produto-04.jpg'),
 ('Mochila feminina em couro ecológico','Bolsas e mochilas',100.00,'images/produto-05.jpg'),
 ('Garrafa térmica 1 litro','Casa e utilidades',40.00,'images/produto-06.jpg'),
 ('Mochila espaçosa e resistente','Bolsas e mochilas',60.00,'images/produto-07.jpg'),
 ('Mouse Pad Gamer Exboom','Eletrônicos',50.00,'images/produto-08.jpg'),
 ('Omeleteira elétrica Lenoxx Gourmet Inox','Eletrodomésticos',199.99,'images/produto-09.jpg')
) as v(name, category, price, image_url)
where not exists (select 1 from public.products);

-- IMPORTANTE: depois de criar o usuário administrador no Supabase Auth,
-- copie o UUID dele em Authentication > Users e execute esta linha separadamente:
-- insert into public.admin_users (user_id) values ('COLE-AQUI-O-UUID-DO-USUARIO');
