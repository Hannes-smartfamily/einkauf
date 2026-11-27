-- =====================================================================
-- Einkauf – Datenbank für Supabase
-- So geht's: Supabase → SQL Editor → "New query" → alles einfügen → "Run".
-- Das Skript kann gefahrlos mehrmals ausgeführt werden (auch bei Updates).
-- =====================================================================

create table if not exists households (
  id         uuid primary key default gen_random_uuid(),
  code       text unique not null,
  name       text not null default 'Unser Haushalt',
  settings   jsonb not null default '{"minSplit":3,"brand":"alt"}',
  created_at timestamptz not null default now()
);

create table if not exists members (
  household  uuid not null references households(id) on delete cascade,
  name       text not null,
  joined_at  timestamptz not null default now(),
  primary key (household, name)
);

create table if not exists items (
  id         uuid primary key default gen_random_uuid(),
  household  uuid not null references households(id) on delete cascade,
  name       text not null,
  qty        text not null default '',
  status     text not null default 'list' check (status in ('list', 'recent')),
  pref       text not null default 'alt',          -- alt | exact | cheap
  added_by   text,
  updated_at timestamptz not null default now()
);
create index if not exists items_household_idx on items (household);
alter table items add column if not exists ean text;   -- Strichcode (EAN) für genaue Produktsuche

create table if not exists purchases (
  id         bigint generated always as identity primary key,
  household  uuid not null references households(id) on delete cascade,
  name       text not null,
  buyer      text,
  bought_at  timestamptz not null default now()
);
create index if not exists purchases_household_idx on purchases (household, bought_at);

create table if not exists reports (
  id         bigint generated always as identity primary key,
  household  uuid not null references households(id) on delete cascade,
  report     jsonb not null,
  created_at timestamptz not null default now()
);

create table if not exists recipes (
  id         uuid primary key default gen_random_uuid(),
  household  uuid not null references households(id) on delete cascade,
  name       text not null,
  items      jsonb not null default '[]',          -- [{"name":"Suppenfleisch","qty":"600 g"}, ...]
  updated_at timestamptz not null default now()
);
create unique index if not exists recipes_name_idx on recipes (household, lower(name));

-- Niemand darf direkt auf die Tabellen zugreifen. Zugriff nur über die
-- Funktionen unten, und nur mit dem richtigen Haushalts-Code.
alter table households enable row level security;
alter table members    enable row level security;
alter table items      enable row level security;
alter table purchases  enable row level security;
alter table reports    enable row level security;
alter table recipes    enable row level security;

-- ---------- interne Hilfe: Code -> Haushalt ----------
create or replace function _hh(p_code text) returns uuid
language plpgsql stable security definer set search_path = public as $$
declare v uuid;
begin
  select id into v from households where code = trim(p_code);
  if v is null then raise exception 'Unbekannter Haushalts-Code'; end if;
  return v;
end $$;

-- ---------- Haushalt anlegen / beitreten ----------
create or replace function create_household(p_name text, p_member text) returns json
language plpgsql security definer set search_path = public as $$
declare v uuid; v_code text := substr(replace(gen_random_uuid()::text, '-', ''), 1, 12);
begin
  insert into households (code, name) values (v_code, coalesce(nullif(trim(p_name), ''), 'Unser Haushalt')) returning id into v;
  insert into members (household, name) values (v, trim(p_member)) on conflict do nothing;
  return json_build_object('code', v_code);
end $$;

create or replace function join_household(p_code text, p_member text) returns json
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  insert into members (household, name) values (v, trim(p_member)) on conflict do nothing;
  return json_build_object('code', trim(p_code));
end $$;

-- ---------- alles laden ----------
create or replace function get_state(p_code text) returns json
language plpgsql stable security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  return json_build_object(
    'household', (select json_build_object('name', name, 'settings', settings) from households where id = v),
    'items',     coalesce((select json_agg(i order by i.updated_at desc) from
                   (select id, name, qty, status, pref, added_by, updated_at, ean from items where household = v) i), '[]'::json),
    'purchases', coalesce((select json_agg(p) from
                   (select name, buyer as "by", bought_at from purchases
                     where household = v and bought_at > now() - interval '400 days') p), '[]'::json),
    'members',   coalesce((select json_agg(m order by m.joined_at) from
                   (select name, joined_at from members where household = v) m), '[]'::json),
    'report',    (select report from reports where household = v order by created_at desc limit 1),
    'recipes',   coalesce((select json_agg(r order by lower(r.name)) from
                   (select id, name, items from recipes where household = v) r), '[]'::json)
  );
end $$;

-- ---------- Artikel ----------
create or replace function upsert_item(p_code text, p_id uuid, p_name text, p_qty text, p_status text, p_pref text, p_by text) returns void
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  insert into items as it (id, household, name, qty, status, pref, added_by, updated_at)
  values (p_id, v, trim(p_name), coalesce(p_qty, ''), p_status, coalesce(p_pref, 'alt'), p_by, now())
  on conflict (id) do update set
    name = excluded.name, qty = excluded.qty, status = excluded.status, pref = excluded.pref,
    added_by = case when it.status <> 'list' and excluded.status = 'list' then excluded.added_by else it.added_by end,
    updated_at = now()
  where it.household = v;
end $$;

create or replace function buy_items(p_code text, p_ids uuid[], p_by text) returns void
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  insert into purchases (household, name, buyer)
    select v, name, p_by from items where household = v and id = any(p_ids) and status = 'list';
  update items set status = 'recent', updated_at = now() where household = v and id = any(p_ids);
end $$;

create or replace function delete_item(p_code text, p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  delete from items where household = v and id = p_id;
end $$;

-- ---------- interne Hilfe: einen Artikel auf die Liste setzen ----------
create or replace function _add_one(v uuid, p_name text, p_qty text, p_by text) returns text
language plpgsql security definer set search_path = public as $$
declare n text := trim(p_name); q text := coalesce(trim(p_qty), '');
begin
  if n = '' then return null; end if;
  n := upper(left(n, 1)) || substr(n, 2);
  update items set status = 'list', qty = case when q <> '' then q else qty end, added_by = p_by, updated_at = now()
    where household = v and lower(name) = lower(n);
  if not found then
    insert into items (household, name, qty, status, added_by) values (v, n, q, 'list', p_by);
  end if;
  return n;
end $$;

-- ---------- mehrere Artikel auf einmal (z. B. aus einem Rezept) ----------
create or replace function add_items(p_code text, p_items jsonb, p_by text) returns void
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code); it jsonb;
begin
  for it in select * from jsonb_array_elements(coalesce(p_items, '[]'::jsonb)) loop
    perform _add_one(v, it->>'name', it->>'qty', p_by);
  end loop;
end $$;

-- ---------- Strichcode gescannt ----------
-- Bekannter Code -> Artikel wieder auf die Liste. Sonst mit p_name anlegen (Name kommt aus Open Food Facts
-- oder einmalig vom Menschen) und den Code merken. Gibt den Artikelnamen zurück, oder null wenn unbekannt.
create or replace function add_scanned(p_code text, p_ean text, p_name text, p_by text) returns text
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code); n text;
begin
  update items set status = 'list', added_by = p_by, updated_at = now()
    where household = v and ean = p_ean returning name into n;
  if n is not null then return n; end if;
  if coalesce(trim(p_name), '') = '' then return null; end if;
  n := _add_one(v, p_name, '', p_by);
  update items set ean = p_ean where household = v and lower(name) = lower(n);
  return n;
end $$;

-- ---------- Rezepte ----------
create or replace function save_recipe(p_code text, p_id uuid, p_name text, p_items jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  delete from recipes where household = v and lower(name) = lower(trim(p_name)) and id <> p_id;
  insert into recipes as r (id, household, name, items, updated_at) values (p_id, v, trim(p_name), coalesce(p_items, '[]'), now())
  on conflict (id) do update set name = excluded.name, items = excluded.items, updated_at = now() where r.household = v;
end $$;

create or replace function delete_recipe(p_code text, p_id uuid) returns void
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  delete from recipes where household = v and id = p_id;
end $$;

-- ---------- Text hinzufügen (App-Eingabe UND Siri) ----------
-- "2 Milch, Brot und Eier." -> drei Artikel. "Rindsuppe" -> alle Zutaten des Rezepts.
-- Gibt einen Satz zurück, den Siri vorliest.
create or replace function add_text(p_code text, p_text text, p_by text default 'Siri') returns text
language plpgsql security definer set search_path = public as $$
declare
  v uuid := _hh(p_code);
  part text; m text[]; n text; q text; done text[] := '{}'; rec record; it jsonb; cnt int;
begin
  for part in
    select trim(x) from regexp_split_to_table(regexp_replace(coalesce(p_text, ''), '[.!?]+\s*$', ''),
      '\s*(?:,|;|\n|\s+und\s+|\s+&\s+|\s+sowie\s+)\s*', 'i') as x
  loop
    continue when part = '';
    -- Rezept? ("Rindsuppe", "Rezept Rindsuppe", "Zutaten für Rindsuppe")
    select * into rec from recipes where household = v and
      lower(name) = lower(regexp_replace(part, '^(?:das\s+)?(?:rezept|zutaten)(?:\s+für)?\s+', '', 'i')) limit 1;
    if found then
      cnt := 0;
      for it in select * from jsonb_array_elements(rec.items) loop
        perform _add_one(v, it->>'name', it->>'qty', p_by); cnt := cnt + 1;
      end loop;
      done := done || (rec.name || ' (' || cnt || ' Zutaten)');
      continue;
    end if;
    m := regexp_match(part, '^(\d+[.,]?\d*\s*(?:x|×|stk\.?|stück|kg|g|l|ml|pkg\.?|packungen?|flaschen?|dosen?|bund|becher|gläser|glas|netz|stangen?)?)\s+(.+)$', 'i');
    if m is null then n := part; q := ''; else q := m[1]; n := m[2]; end if;
    done := done || _add_one(v, n, q, p_by);
  end loop;
  if array_length(done, 1) is null then return 'Ich habe nichts verstanden.'; end if;
  return 'Auf der Liste: ' || array_to_string(done, ', ');
end $$;

-- ---------- Einstellungen & Preisvergleich ----------
create or replace function save_settings(p_code text, p_settings jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  update households set settings = p_settings where id = v;
end $$;

create or replace function save_report(p_code text, p_report jsonb) returns void
language plpgsql security definer set search_path = public as $$
declare v uuid := _hh(p_code);
begin
  insert into reports (household, report) values (v, p_report);
  delete from reports where household = v and id not in
    (select id from reports where household = v order by created_at desc limit 12);
end $$;

-- ---------- Rechte: nur die Funktionen sind von außen erreichbar ----------
revoke all on function _hh(text) from public, anon, authenticated;
revoke all on function _add_one(uuid, text, text, text) from public, anon, authenticated;
grant execute on function create_household(text, text), join_household(text, text), get_state(text),
  upsert_item(text, uuid, text, text, text, text, text), buy_items(text, uuid[], text), delete_item(text, uuid),
  add_text(text, text, text), add_items(text, jsonb, text), add_scanned(text, text, text, text), save_recipe(text, uuid, text, jsonb), delete_recipe(text, uuid),
  save_settings(text, jsonb), save_report(text, jsonb)
  to anon, authenticated;
