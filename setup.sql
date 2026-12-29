create table trees(id uuid primary key default gen_random_uuid(),
  secret uuid not null default gen_random_uuid(),
  owner text not null check(char_length(owner) between 1 and 24));
create table letters(id bigint generated always as identity primary key,
  tree uuid not null references trees on delete cascade,
  name text not null check(char_length(name) between 1 and 24),
  body text not null check(char_length(body) between 1 and 140));
alter table trees enable row level security;
alter table letters enable row level security;

create function new_tree(p_owner text) returns json
language sql security definer set search_path=public as $$
  insert into trees(owner) values(p_owner)
  returning json_build_object('id',id,'secret',secret) $$;

create function add_letter(p_tree uuid,p_name text,p_body text) returns void
language sql security definer set search_path=public as $$
  insert into letters(tree,name,body) values(p_tree,p_name,p_body) $$;

create function get_tree(p_tree uuid,p_secret uuid default null) returns json
language sql security definer set search_path=public as $$
  select json_build_object('owner',t.owner,'mine',coalesce(t.secret=p_secret,false),
    'letters',coalesce((select json_agg(json_build_object(
      'name',case when t.secret=p_secret then l.name end,
      'body',case when t.secret=p_secret and now()>='2026-12-31 00:00+08' then l.body end
    ) order by l.id) from letters l where l.tree=t.id),'[]'::json))
  from trees t where t.id=p_tree $$;
  notify pgrst, 'reload schema';
