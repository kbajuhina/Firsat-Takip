-- Fırsat Takip: Supabase veritabanı + admin/ekip erişimi
-- Önce Supabase Authentication > Users bölümünden yönetici hesabını oluşturun.
-- Aşağıdaki dkbajuhina@gmail.com ifadesini yönetici e-postasıyla değiştirin.

create table if not exists public.app_users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null,
  role text not null default 'member' check (role in ('admin','member')),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.docs (
  col text not null check (col in ('opps','companies','contacts','actions')),
  id text not null,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now(),
  primary key (col,id)
);

create index if not exists docs_col_id_idx on public.docs (col,id);

alter table public.app_users enable row level security;
alter table public.docs enable row level security;

create or replace function public.is_ft_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.app_users
    where id = auth.uid() and active = true and role = 'admin'
  );
$$;

create or replace function public.is_ft_active_user()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.app_users
    where id = auth.uid() and active = true and role in ('admin','member')
  );
$$;

revoke all on function public.is_ft_admin() from public;
revoke all on function public.is_ft_active_user() from public;
grant execute on function public.is_ft_admin() to authenticated;
grant execute on function public.is_ft_active_user() to authenticated;

grant select, insert, update, delete on public.app_users to authenticated;
grant select, insert, update, delete on public.docs to authenticated;

-- Kullanıcı yalnızca kendi profilini okuyabilir; yöneticiler tüm kullanıcıları yönetebilir.
drop policy if exists "app_users_read_self_or_admin" on public.app_users;
create policy "app_users_read_self_or_admin" on public.app_users
for select to authenticated
using (id = auth.uid() or public.is_ft_admin());

drop policy if exists "app_users_admin_insert" on public.app_users;
create policy "app_users_admin_insert" on public.app_users
for insert to authenticated
with check (public.is_ft_admin());

drop policy if exists "app_users_admin_update" on public.app_users;
create policy "app_users_admin_update" on public.app_users
for update to authenticated
using (public.is_ft_admin())
with check (public.is_ft_admin());

drop policy if exists "app_users_admin_delete" on public.app_users;
create policy "app_users_admin_delete" on public.app_users
for delete to authenticated
using (public.is_ft_admin());

-- Fırsat, firma, kişi ve aksiyon kayıtları onaylı ekip üyeleri arasında ortaktır.
drop policy if exists "docs_active_team_access" on public.docs;
create policy "docs_active_team_access" on public.docs
for all to authenticated
using (public.is_ft_active_user())
with check (public.is_ft_active_user());

-- İlk yönetici hesabını tanımla. E-posta adresini gerçek adresle değiştir.
insert into public.app_users (id,email,role,active)
select id,email,'admin',true
from auth.users
where lower(email) = lower('dkbajuhina@gmail.com')
on conflict (id) do update
set email = excluded.email, role = 'admin', active = true;

-- Realtime aboneliği için docs tablosunu Supabase Realtime yayınına ekle.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'docs'
  ) then
    alter publication supabase_realtime add table public.docs;
  end if;
end $$;
