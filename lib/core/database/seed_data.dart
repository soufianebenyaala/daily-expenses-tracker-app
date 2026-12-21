/// Shared system categories. IDs and values must match
/// `supabase/migrations/20261212000100_seed_system_categories.sql`.
///
/// Built-in subcategories are supported: give them the [parentId] of another
/// system category (and list the parent first).
class SystemCategory {
  const SystemCategory(
    this.id,
    this.name,
    this.type,
    this.icon,
    this.color, {
    this.parentId,
  });

  final String id;
  final String name;
  final String type;
  final String icon;
  final String color;
  final String? parentId;
}

const systemCategories = <SystemCategory>[
  SystemCategory(
    '1453d32b-bcc0-5c64-b44d-474ec117d6f8',
    'Food',
    'expense',
    'restaurant',
    '#E57373',
  ),
  SystemCategory(
    '72ce88ad-8492-5b71-ab92-c10e8c392b2e',
    'Transport',
    'expense',
    'directions_bus',
    '#64B5F6',
  ),
  SystemCategory(
    '7be37ea5-b723-5f87-9605-4177102e86a8',
    'Shopping',
    'expense',
    'shopping_bag',
    '#BA68C8',
  ),
  SystemCategory(
    '65c2a553-1d1b-5e1c-a3a3-95aa6718ec35',
    'Bills',
    'expense',
    'receipt_long',
    '#FFB74D',
  ),
  SystemCategory(
    '51a2e8eb-c91d-5f77-acf5-2d6c2ef9d41d',
    'Health',
    'expense',
    'local_hospital',
    '#4DB6AC',
  ),
  SystemCategory(
    '9f7be5a9-aeeb-5e84-9f09-ba2b092641a0',
    'Entertainment',
    'expense',
    'movie',
    '#F06292',
  ),
  SystemCategory(
    'c2691fa8-8f53-51b0-bb97-e6121e73498f',
    'Education',
    'expense',
    'school',
    '#7986CB',
  ),
  SystemCategory(
    '4216f15a-6784-5db3-a77b-00de51c07540',
    'Other',
    'expense',
    'more_horiz',
    '#90A4AE',
  ),
  SystemCategory(
    '72cb9899-ec67-5d77-be49-99bd3b11e79e',
    'Salary',
    'income',
    'payments',
    '#81C784',
  ),
  SystemCategory(
    '0968eed0-3386-558b-9a3c-cc3e2a713cf8',
    'Freelance',
    'income',
    'work',
    '#4FC3F7',
  ),
  SystemCategory(
    '175bc124-8235-5aa9-b738-95fb0ce6e99e',
    'Gift',
    'income',
    'card_giftcard',
    '#FFD54F',
  ),
  SystemCategory(
    'c1770c85-01f1-5b12-b6e9-afba77805fe4',
    'Other income',
    'income',
    'add_circle',
    '#A1887F',
  ),
];
