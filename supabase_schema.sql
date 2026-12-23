begin;
do $$
declare t text;
begin
 foreach t in array array['purchases','sales','due_payments','expenses','wallets','settings'] loop
 execute format('create table if not exists public.%I (
 user_id uuid references auth.users(id) on delete cascade not null default auth.uid(),
 id text not null, data jsonb not null check(jsonb_typeof(data)=''object''),
 primary key(user_id,id))',t);
 execute format('alter table public.%I enable row level security',t);
 execute format('revoke all on public.%I from anon, public',t);
 execute format('grant select, insert, update, delete on public.%I to authenticated',t);
 execute format('drop policy if exists own_records on public.%I',t);
 execute format('create policy own_records on public.%I for all to authenticated using (auth.uid()=user_id) with check (auth.uid()=user_id)',t);
 end loop;
 if exists(select from pg_publication where pubname='supabase_realtime')
 and not exists(select from pg_publication_tables where pubname='supabase_realtime' and schemaname='public' and tablename='settings') then
 alter publication supabase_realtime add table public.settings;
 end if;
end $$;

-- Serialize per account. One revision event covers the entire transaction.
create or replace function public.ledger(expected integer default null, snapshot jsonb default null)
returns jsonb language plpgsql security invoker set search_path='' as $$
declare uid uuid:=auth.uid(); rev integer; result jsonb; t text; items jsonb;
begin
 if uid is null then raise exception 'Sign in first'; end if;
 perform pg_advisory_xact_lock(hashtextextended(uid::text,0));
 select data into result from public.settings where user_id=uid and id='main';
 rev:=coalesce((result->>'revision')::integer,0);
 if snapshot is not null then
 if expected is distinct from rev then raise exception 'Ledger changed. Refresh before saving.'; end if;
 result:=snapshot->'settings'||jsonb_build_object('revision',rev+1);
 insert into public.settings(id,data) values('main',result)
 on conflict(user_id,id) do update set data=excluded.data;
 end if;
 result:=jsonb_build_object('settings',coalesce(result,'{}'));
 foreach t in array array['purchases','sales','due_payments','expenses','wallets'] loop
 if snapshot is not null then
 if jsonb_typeof(snapshot->t) is distinct from 'array' then raise exception 'Invalid ledger'; end if;
 execute format('delete from public.%I where user_id=$1',t) using uid;
 execute format('insert into public.%I(id,data) select x->>''id'',x from jsonb_array_elements($1) x',t) using snapshot->t;
 end if;
 execute format('select coalesce(jsonb_agg(data order by id),''[]'') from public.%I where user_id=$1',t) into items using uid;
 result:=result||jsonb_build_object(t,items);
 end loop;
 return result;
end $$;
revoke execute on function public.ledger(integer,jsonb) from public,anon;
grant execute on function public.ledger(integer,jsonb) to authenticated;
commit;
