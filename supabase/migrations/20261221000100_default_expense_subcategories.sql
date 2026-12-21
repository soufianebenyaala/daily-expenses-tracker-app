-- Default expense hierarchy: 5 root categories, 18 subcategories and 30
-- items, all shared system rows (user_id null, type expense, is_default,
-- is_active).
--
-- Additive and non-destructive:
-- * No row is deleted. Ids of existing rows never change, so transactions
--   and budgets keep their category.
-- * Reuse: the existing "Bills" system category (65c2a553-...) becomes
--   "Household Bills" and holds the household bill subcategories, instead of
--   adding a second bills root. Its id, type and colour are unchanged.
--   "Food" and the other original categories stay as they are.
-- * Ids are fixed (UUIDv5 of the key path, see lib/core/database/seed_data.dart)
--   because the app seeds the same rows locally and sync never pulls system
--   rows: device and server must agree on every built-in id.
--
-- Idempotent: rows are matched by their fixed id; re-running only brings
-- name, icon, colour and parent back to these values. Parents are inserted
-- in an earlier statement than their children. The update is limited to
-- system rows, so a user row can never be overwritten.
--
-- Duplicate prevention: built-in names are unique per type and parent among
-- live system rows (new partial index). A manually created duplicate would
-- make this migration fail instead of silently adding a second copy. User
-- categories are not affected by the index (they keep their own sibling
-- index), so different users can still use the same names.
--
-- RLS is unchanged: authenticated users already read system and own rows and
-- can only write rows with their own user_id; the hierarchy trigger already
-- allows user subcategories under system parents and blocks cross-user
-- parents, type mismatches and cycles.

create unique index if not exists categories_unique_default_sibling_name
  on public.categories (
    type,
    coalesce(parent_id, '00000000-0000-0000-0000-000000000000'::uuid),
    lower(trim(name))
  )
  where user_id is null and deleted_at is null;

-- Root categories
insert into public.categories
  (id, name, parent_id, icon, color, user_id, type, is_default, is_active)
select v.id, v.name, v.parent_id, v.icon, v.color, null, 'expense', true, true
from (values
  ('5b19c037-73fb-5fdb-95ee-6db77ca30190'::uuid, 'Food & Groceries', null::uuid, 'shopping_basket', '#AED581'),
  ('3c1568a1-2008-56b3-98d4-82cb4dad7b00'::uuid, 'Fast Food & Snacks', null::uuid, 'lunch_dining', '#FF8A65'),
  ('9bae48b2-0b02-5827-b15a-87c326ed1f6d'::uuid, 'Drinks', null::uuid, 'local_drink', '#4DD0E1'),
  ('13c0e089-4aac-592f-98c6-1a0fda73da57'::uuid, 'Restaurants & Traditional Food', null::uuid, 'restaurant_menu', '#9575CD'),
  ('65c2a553-1d1b-5e1c-a3a3-95aa6718ec35'::uuid, 'Household Bills', null::uuid, 'home', '#FFB74D')
) as v(id, name, parent_id, icon, color)
on conflict (id) do update set
  name = excluded.name, parent_id = excluded.parent_id,
  icon = excluded.icon, color = excluded.color,
  is_default = true, is_active = true
where public.categories.user_id is null
  and public.categories.type = 'expense';

-- Subcategories
insert into public.categories
  (id, name, parent_id, icon, color, user_id, type, is_default, is_active)
select v.id, v.name, v.parent_id, v.icon, v.color, null, 'expense', true, true
from (values
  ('9514004e-ca53-5a9c-809e-996e53785bec'::uuid, 'Vegetables', '5b19c037-73fb-5fdb-95ee-6db77ca30190'::uuid, 'eco', '#AED581'),
  ('62ae76f3-5df7-5252-8fb9-1c8effb92295'::uuid, 'Fruits', '5b19c037-73fb-5fdb-95ee-6db77ca30190'::uuid, 'local_florist', '#AED581'),
  ('a920d2a2-3772-512c-8c20-6c3ccc3c439b'::uuid, 'Dry Fruits', '5b19c037-73fb-5fdb-95ee-6db77ca30190'::uuid, 'grain', '#AED581'),
  ('19e1aeef-66aa-58bd-97f4-f57094522c56'::uuid, 'Meat & Poultry', '5b19c037-73fb-5fdb-95ee-6db77ca30190'::uuid, 'set_meal', '#AED581'),
  ('7bed1f44-1f76-56c5-9714-3b256002b380'::uuid, 'Bakery', '5b19c037-73fb-5fdb-95ee-6db77ca30190'::uuid, 'bakery_dining', '#AED581'),
  ('b2410c61-323c-56e9-bd50-05193004156b'::uuid, 'Other Groceries', '5b19c037-73fb-5fdb-95ee-6db77ca30190'::uuid, 'shopping_bag', '#AED581'),
  ('d7e1647c-77c8-57fd-ad09-70c4affbd9de'::uuid, 'Sweet Snacks', '3c1568a1-2008-56b3-98d4-82cb4dad7b00'::uuid, 'cake', '#FF8A65'),
  ('285576ae-348a-50cc-86db-a81a8190ac6d'::uuid, 'Sandwiches', '3c1568a1-2008-56b3-98d4-82cb4dad7b00'::uuid, 'breakfast_dining', '#FF8A65'),
  ('f277e942-98bc-5a5b-8f5a-19d362fdcd55'::uuid, 'Local Snacks', '3c1568a1-2008-56b3-98d4-82cb4dad7b00'::uuid, 'tapas', '#FF8A65'),
  ('b0722072-0e1c-5b6e-84ec-51fbea1bada5'::uuid, 'Coffee', '9bae48b2-0b02-5827-b15a-87c326ed1f6d'::uuid, 'coffee', '#4DD0E1'),
  ('3c95e164-d446-5e6f-8f05-ce1330779096'::uuid, 'Tea', '9bae48b2-0b02-5827-b15a-87c326ed1f6d'::uuid, 'emoji_food_beverage', '#4DD0E1'),
  ('8cf414b1-cd66-5d4b-8697-04b6fd46f60f'::uuid, 'Water', '9bae48b2-0b02-5827-b15a-87c326ed1f6d'::uuid, 'water_drop', '#4DD0E1'),
  ('be11a671-b267-5d7d-9440-bcdae2ac566f'::uuid, 'Grilled Chicken', '13c0e089-4aac-592f-98c6-1a0fda73da57'::uuid, 'outdoor_grill', '#9575CD'),
  ('190b5ff5-58bb-5f1e-a47e-b62a9b06d802'::uuid, 'Tunisian Dishes', '13c0e089-4aac-592f-98c6-1a0fda73da57'::uuid, 'soup_kitchen', '#9575CD'),
  ('3207cb9b-c4d6-51e5-a569-e96a9bb86f89'::uuid, 'House Rent', '65c2a553-1d1b-5e1c-a3a3-95aa6718ec35'::uuid, 'key', '#FFB74D'),
  ('a1d894c4-3512-5d36-ad6d-bdd6bbc70977'::uuid, 'Electricity Bill', '65c2a553-1d1b-5e1c-a3a3-95aa6718ec35'::uuid, 'bolt', '#FFB74D'),
  ('bfd036e1-597a-5d28-8a78-fb24eef2085a'::uuid, 'Water Bill', '65c2a553-1d1b-5e1c-a3a3-95aa6718ec35'::uuid, 'water_drop', '#FFB74D'),
  ('2783f600-e077-5333-8cc8-312d4e358642'::uuid, 'Internet Bill', '65c2a553-1d1b-5e1c-a3a3-95aa6718ec35'::uuid, 'wifi', '#FFB74D')
) as v(id, name, parent_id, icon, color)
on conflict (id) do update set
  name = excluded.name, parent_id = excluded.parent_id,
  icon = excluded.icon, color = excluded.color,
  is_default = true, is_active = true
where public.categories.user_id is null
  and public.categories.type = 'expense';

-- Items (third level)
insert into public.categories
  (id, name, parent_id, icon, color, user_id, type, is_default, is_active)
select v.id, v.name, v.parent_id, v.icon, v.color, null, 'expense', true, true
from (values
  ('b5a6ffa9-a05c-55c4-a701-dc4ff1062b51'::uuid, 'Tomato', '9514004e-ca53-5a9c-809e-996e53785bec'::uuid, 'eco', '#AED581'),
  ('6d2aeeec-4f0e-5e42-a1c2-7e9a1e2c6110'::uuid, 'Potato', '9514004e-ca53-5a9c-809e-996e53785bec'::uuid, 'eco', '#AED581'),
  ('07783cc1-2054-5107-80d0-82fad0a8b724'::uuid, 'Onion', '9514004e-ca53-5a9c-809e-996e53785bec'::uuid, 'eco', '#AED581'),
  ('6a2e8492-cb79-54cf-9a79-c0001b0007d6'::uuid, 'Pepper', '9514004e-ca53-5a9c-809e-996e53785bec'::uuid, 'eco', '#AED581'),
  ('7e2447d3-651f-5750-9bdc-078d779e74d8'::uuid, 'Apple', '62ae76f3-5df7-5252-8fb9-1c8effb92295'::uuid, 'local_florist', '#AED581'),
  ('b1ba1a22-9c02-5554-95de-ff049b417844'::uuid, 'Banana', '62ae76f3-5df7-5252-8fb9-1c8effb92295'::uuid, 'local_florist', '#AED581'),
  ('0aff91a2-3ca9-58cb-87ec-fe49392a76bf'::uuid, 'Orange', '62ae76f3-5df7-5252-8fb9-1c8effb92295'::uuid, 'local_florist', '#AED581'),
  ('9d9af3d2-e5d8-5090-864e-f9f26209e819'::uuid, 'Dates', '62ae76f3-5df7-5252-8fb9-1c8effb92295'::uuid, 'local_florist', '#AED581'),
  ('aab96d8f-1f71-5294-a887-9d19e64d1f58'::uuid, 'Almonds', 'a920d2a2-3772-512c-8c20-6c3ccc3c439b'::uuid, 'grain', '#AED581'),
  ('bfb39270-1128-5430-915c-1e9a86bc184b'::uuid, 'Walnuts', 'a920d2a2-3772-512c-8c20-6c3ccc3c439b'::uuid, 'grain', '#AED581'),
  ('101581fd-46b5-54c5-abf0-54cae9947f43'::uuid, 'Pistachios', 'a920d2a2-3772-512c-8c20-6c3ccc3c439b'::uuid, 'grain', '#AED581'),
  ('ce18a0b4-57ae-5778-a6b0-81b77d0ea30d'::uuid, 'Peanuts', 'a920d2a2-3772-512c-8c20-6c3ccc3c439b'::uuid, 'grain', '#AED581'),
  ('426d9220-8cb2-5f4e-b81b-f8c4098db1cb'::uuid, 'Raisins', 'a920d2a2-3772-512c-8c20-6c3ccc3c439b'::uuid, 'grain', '#AED581'),
  ('27bc7b4b-732b-5f03-b864-0b9458e4835e'::uuid, 'Escalope', '19e1aeef-66aa-58bd-97f4-f57094522c56'::uuid, 'set_meal', '#AED581'),
  ('9846166c-c540-59bd-addf-38b9fe7b925b'::uuid, 'Chicken', '19e1aeef-66aa-58bd-97f4-f57094522c56'::uuid, 'set_meal', '#AED581'),
  ('b3949a50-83b3-5a45-a480-60b8d0d229a6'::uuid, 'Bread', '7bed1f44-1f76-56c5-9714-3b256002b380'::uuid, 'bakery_dining', '#AED581'),
  ('3e5160da-8cfd-58e9-8525-fbce8d26313e'::uuid, 'Eggs', 'b2410c61-323c-56e9-bd50-05193004156b'::uuid, 'egg', '#AED581'),
  ('09dc0a1f-ff9d-58d4-b391-17b960810bd2'::uuid, 'Gaufre', 'd7e1647c-77c8-57fd-ad09-70c4affbd9de'::uuid, 'cake', '#FF8A65'),
  ('872289c5-5b1e-5c26-86e2-1324f6e6edd2'::uuid, 'Crêpes', 'd7e1647c-77c8-57fd-ad09-70c4affbd9de'::uuid, 'cake', '#FF8A65'),
  ('ec21a258-893a-5a4e-9221-9076fbca16f4'::uuid, 'Cookies', 'd7e1647c-77c8-57fd-ad09-70c4affbd9de'::uuid, 'cookie', '#FF8A65'),
  ('30d80881-d0be-5c2e-92cc-34704e058d4d'::uuid, 'Tuna Sandwich', '285576ae-348a-50cc-86db-a81a8190ac6d'::uuid, 'breakfast_dining', '#FF8A65'),
  ('064a5fef-30ad-5fde-b7cc-fe2fc2c091b9'::uuid, 'Sandwich Ayari', '285576ae-348a-50cc-86db-a81a8190ac6d'::uuid, 'breakfast_dining', '#FF8A65'),
  ('7f964939-4d13-5401-be10-57daa9e090e4'::uuid, 'Jwajim', 'f277e942-98bc-5a5b-8f5a-19d362fdcd55'::uuid, 'tapas', '#FF8A65'),
  ('08ea53e6-02f1-52fa-9ece-bdb7b80ecf61'::uuid, 'Direct Coffee', 'b0722072-0e1c-5b6e-84ec-51fbea1bada5'::uuid, 'coffee', '#4DD0E1'),
  ('4f917f25-e491-5145-a0d7-e88929ece404'::uuid, 'Espresso', 'b0722072-0e1c-5b6e-84ec-51fbea1bada5'::uuid, 'coffee', '#4DD0E1'),
  ('aba20801-12ae-5f39-809b-e3e15db18724'::uuid, 'Thé', '3c95e164-d446-5e6f-8f05-ce1330779096'::uuid, 'emoji_food_beverage', '#4DD0E1'),
  ('7d245227-2ad8-51ce-87b6-8f1bb61255cf'::uuid, 'Bottled Water', '8cf414b1-cd66-5d4b-8697-04b6fd46f60f'::uuid, 'water_drop', '#4DD0E1'),
  ('4d44ee48-e6a9-5428-9a63-3f5b6e37795f'::uuid, 'Quarter Chicken', 'be11a671-b267-5d7d-9440-bcdae2ac566f'::uuid, 'outdoor_grill', '#9575CD'),
  ('22a0abc2-f6af-5483-99c6-bc3310e5e5c1'::uuid, 'Ojja Escalope', '190b5ff5-58bb-5f1e-a47e-b62a9b06d802'::uuid, 'soup_kitchen', '#9575CD'),
  ('ab3277ff-9dfb-5610-9003-af7cfb7bb29a'::uuid, 'Plat Tunisien', '190b5ff5-58bb-5f1e-a47e-b62a9b06d802'::uuid, 'soup_kitchen', '#9575CD')
) as v(id, name, parent_id, icon, color)
on conflict (id) do update set
  name = excluded.name, parent_id = excluded.parent_id,
  icon = excluded.icon, color = excluded.color,
  is_default = true, is_active = true
where public.categories.user_id is null
  and public.categories.type = 'expense';
