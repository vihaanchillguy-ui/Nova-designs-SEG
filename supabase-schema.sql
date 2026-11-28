-- Studio Link database setup for Supabase
create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 username text not null default 'New member' check (char_length(username) between 1 and 32),
 org text not null check (org in ('SEG','Nova Designs')),
 rank text not null default 'Member',
 role text not null default 'member' check (role in ('member','admin')),
 created_at timestamptz not null default now()
);
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $
begin
 insert into public.profiles(id,username,org) values (
  new.id,
  coalesce(nullif(left(new.raw_user_meta_data->>'username',32),''),'New member'),
  case when new.raw_user_meta_data->>'org'='Nova Designs' then 'Nova Designs' else 'SEG' end
 ) on conflict (id) do nothing;
 return new;
end; $;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

create table if not exists public.messages (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.profiles(id) on delete cascade,
 username text not null,
 org text not null default 'shared' check (org in ('shared','SEG','Nova Designs')),
 body text not null default '',
 file_url text,
 file_name text,
 created_at timestamptz not null default now(),
 constraint message_has_content check (char_length(body)>0 or file_url is not null)
);
create index if not exists messages_created_at_idx on public.messages(created_at desc);
alter table public.profiles enable row level security;
alter table public.messages enable row level security;
drop policy if exists "Profiles visible to signed-in users" on public.profiles;
create policy "Profiles visible to signed-in users" on public.profiles for select to authenticated using (true);
drop policy if exists "Members update own username" on public.profiles;
create policy "Members update own username" on public.profiles for update to authenticated using (id=auth.uid()) with check (id=auth.uid() and role=(select p.role from public.profiles p where p.id=auth.uid()) and org=(select p.org from public.profiles p where p.id=auth.uid()) and rank=(select p.rank from public.profiles p where p.id=auth.uid()));
drop policy if exists "Org admins update own team" on public.profiles;
create policy "Org admins update own team" on public.profiles for update to authenticated using (exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='admin' and me.org=profiles.org)) with check (exists(select 1 from public.profiles me where me.id=auth.uid() and me.role='admin' and me.org=profiles.org));
drop policy if exists "Signed-in users read messages" on public.messages;
create policy "Signed-in users read messages" on public.messages for select to authenticated using (true);
drop policy if exists "Users post as themselves" on public.messages;
create policy "Users post as themselves" on public.messages for insert to authenticated with check (user_id=auth.uid() and exists(select 1 from public.profiles p where p.id=auth.uid() and p.username=messages.username));
-- Create the storage bucket named shared-files in Supabase Storage and keep it private.
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types)
values ('shared-files','shared-files',false,20971520,array['image/png','image/jpeg','image/gif','image/webp','application/pdf','text/plain','application/zip','application/vnd.openxmlformats-officedocument.wordprocessingml.document','application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'])
on conflict (id) do nothing;
drop policy if exists "Authenticated users upload shared files" on storage.objects;
create policy "Authenticated users upload shared files" on storage.objects for insert to authenticated with check (bucket_id='shared-files' and (storage.foldername(name))[1] in ('SEG','Nova Designs'));
drop policy if exists "Authenticated users read shared files" on storage.objects;
create policy "Authenticated users read shared files" on storage.objects for select to authenticated using (bucket_id='shared-files');
create or replace function public.protect_profile_permissions() returns trigger language plpgsql as $
begin
 if auth.role() <> 'service_role' and (new.org <> old.org or new.role <> old.role) then
  raise exception 'Organisation and role changes require trusted administration';
 end if;
 return new;
end; $;
drop trigger if exists protect_profile_permissions_trigger on public.profiles;
create trigger protect_profile_permissions_trigger before update on public.profiles for each row execute procedure public.protect_profile_permissions();

-- After both operations leads have registered, promote their accounts using their actual auth UUIDs:
-- update public.profiles set role='admin', rank='Operations Lead' where id='SEG_LEAD_AUTH_USER_UUID' and org='SEG';
-- update public.profiles set role='admin', rank='Operations Lead' where id='NOVA_LEAD_AUTH_USER_UUID' and org='Nova Designs';
-- IMPORTANT: run the two promotion statements only after replacing placeholders with the correct UUIDs.
-- Never put service-role keys or passwords in this repository.
