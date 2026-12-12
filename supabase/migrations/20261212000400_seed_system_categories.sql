-- T10: seed shared system categories (user_id null, read-only for clients).
-- IDs are fixed (UUIDv5) so the app can seed the same rows locally.
-- Idempotent: re-running updates names, icons and colours in place.
insert into public.categories (id, user_id, name, type, icon, color, is_default) values
  ('1453d32b-bcc0-5c64-b44d-474ec117d6f8', null, 'Food', 'expense', 'restaurant', '#E57373', true),
  ('72ce88ad-8492-5b71-ab92-c10e8c392b2e', null, 'Transport', 'expense', 'directions_bus', '#64B5F6', true),
  ('7be37ea5-b723-5f87-9605-4177102e86a8', null, 'Shopping', 'expense', 'shopping_bag', '#BA68C8', true),
  ('65c2a553-1d1b-5e1c-a3a3-95aa6718ec35', null, 'Bills', 'expense', 'receipt_long', '#FFB74D', true),
  ('51a2e8eb-c91d-5f77-acf5-2d6c2ef9d41d', null, 'Health', 'expense', 'local_hospital', '#4DB6AC', true),
  ('9f7be5a9-aeeb-5e84-9f09-ba2b092641a0', null, 'Entertainment', 'expense', 'movie', '#F06292', true),
  ('c2691fa8-8f53-51b0-bb97-e6121e73498f', null, 'Education', 'expense', 'school', '#7986CB', true),
  ('4216f15a-6784-5db3-a77b-00de51c07540', null, 'Other', 'expense', 'more_horiz', '#90A4AE', true),
  ('72cb9899-ec67-5d77-be49-99bd3b11e79e', null, 'Salary', 'income', 'payments', '#81C784', true),
  ('0968eed0-3386-558b-9a3c-cc3e2a713cf8', null, 'Freelance', 'income', 'work', '#4FC3F7', true),
  ('175bc124-8235-5aa9-b738-95fb0ce6e99e', null, 'Gift', 'income', 'card_giftcard', '#FFD54F', true),
  ('c1770c85-01f1-5b12-b6e9-afba77805fe4', null, 'Other income', 'income', 'add_circle', '#A1887F', true)
on conflict (id) do update set
  name = excluded.name, type = excluded.type, icon = excluded.icon,
  color = excluded.color, is_default = true, is_active = true;
