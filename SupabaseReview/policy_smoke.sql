-- Dedicated NestSwarm project only. Synthetic fixtures inside rollback.
-- No actual auth email or payment request is made.
begin;
insert into auth.users
(id, instance_id, aud, role, email, raw_app_meta_data, raw_user_meta_data, email_confirmed_at, is_anonymous, created_at, updated_at)
values
('ea8435ad-e170-44d8-a3dd-b3e6c7126fa1','00000000-0000-0000-0000-000000000000','authenticated','authenticated','nest-fixture-a@example.invalid','{}','{"display_name":"TestBee","online_xp":99999,"online_nectar":99999}',now(),false,now(),now()),
('ea8435ad-e170-44d8-a3dd-b3e6c7126fa2','00000000-0000-0000-0000-000000000000','authenticated','authenticated','nest-fixture-b@example.invalid','{}','{"display_name":"Invalid Name!"}',null,false,now(),now());
do $$
begin
  if not exists (select 1 from public.player_profiles where id='ea8435ad-e170-44d8-a3dd-b3e6c7126fa1' and display_name='TestBee' and online_xp=0 and online_nectar=0) then raise exception 'profile trigger failure'; end if;
  if not exists (select 1 from public.player_profiles where id='ea8435ad-e170-44d8-a3dd-b3e6c7126fa2' and display_name='Player_ea8435ad') then raise exception 'unsafe display metadata'; end if;
end $$;
set local role authenticated;
select set_config('request.jwt.claim.sub','ea8435ad-e170-44d8-a3dd-b3e6c7126fa1',true);
do $$
begin
  if (select count(*) from public.player_profiles) <> 1 then raise exception 'verified self-only read failed'; end if;
  if exists (select 1 from public.player_profiles where id='ea8435ad-e170-44d8-a3dd-b3e6c7126fa2') then raise exception 'cross-user row leaked'; end if;
  begin
    update public.player_profiles set online_nectar=999 where id='ea8435ad-e170-44d8-a3dd-b3e6c7126fa1';
    raise exception 'client update was allowed';
  exception when insufficient_privilege then null; end;
  begin
    insert into public.player_profiles(id,display_name) values ('ea8435ad-e170-44d8-a3dd-b3e6c7126fa1','Hacker');
    raise exception 'client insert was allowed';
  exception when insufficient_privilege then null; end;
  begin
    delete from public.player_profiles where id='ea8435ad-e170-44d8-a3dd-b3e6c7126fa1';
    raise exception 'client delete was allowed';
  exception when insufficient_privilege then null; end;
  begin
    perform 1 from nest_private.economy_events;
    raise exception 'private ledger read was allowed';
  exception when insufficient_privilege then null; end;
  begin
    insert into nest_private.economy_events(player_id,source_kind,source_id,xp_delta,nectar_delta)
    values ('ea8435ad-e170-44d8-a3dd-b3e6c7126fa1','verified_match','fake',1000,100);
    raise exception 'client fake result allowed';
  exception when insufficient_privilege then null; end;
  begin
    perform 1 from nest_private.verified_purchases;
    raise exception 'private purchase read was allowed';
  exception when insufficient_privilege then null; end;
end $$;
select set_config('request.jwt.claim.sub','ea8435ad-e170-44d8-a3dd-b3e6c7126fa2',true);
do $$ begin
  if (select count(*) from public.player_profiles) <> 0 then raise exception 'unverified user read profile'; end if;
end $$;
reset role;
set local role anon;
do $$ begin
  begin
    perform 1 from public.player_profiles;
    raise exception 'anon profile read allowed';
  exception when insufficient_privilege then null; end;
end $$;
reset role;
set local role service_role;
do $$ begin
  insert into nest_private.economy_events(player_id,source_kind,source_id,xp_delta)
  values ('ea8435ad-e170-44d8-a3dd-b3e6c7126fa1','verified_match','test-only',50);
  begin
    insert into nest_private.economy_events(player_id,source_kind,source_id,xp_delta)
    values ('ea8435ad-e170-44d8-a3dd-b3e6c7126fa1','verified_match','test-only',50);
    raise exception 'duplicate trusted event allowed';
  exception when unique_violation then null; end;
  update public.player_profiles set online_xp=50 where id='ea8435ad-e170-44d8-a3dd-b3e6c7126fa1';
  if not exists(select 1 from public.player_profiles where id='ea8435ad-e170-44d8-a3dd-b3e6c7126fa1' and online_xp=50) then raise exception 'trusted balance update failed'; end if;
end $$;
reset role;
rollback;
select 'PASS' as policy_tests, 
not exists(select 1 from auth.users where id in ('ea8435ad-e170-44d8-a3dd-b3e6c7126fa1','ea8435ad-e170-44d8-a3dd-b3e6c7126fa2')) as synthetic_users_rolled_back,
not exists(select 1 from nest_private.economy_events where source_id='test-only') as synthetic_ledger_rolled_back;
