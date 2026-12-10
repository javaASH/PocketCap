class Category {
  const Category(this.id, this.label, this.icon);
  final String id;
  final String label;
  final String icon;
}

const categories = [
  Category('coffee', 'Coffee', '☕'),
  Category('food', 'Food', '🍛'),
  Category('commute', 'Commute', '🚕'),
  Category('movies', 'Movies', '🎬'),
  Category('shopping', 'Shopping', '🛍️'),
  Category('other', 'Other', '✏️'),
  Category('groceries', 'Groceries', '🧺'),
  Category('bills', 'Bills', '💡'),
  Category('health', 'Health', '💊'),
];

const defaultDailyCategories = {'coffee', 'food', 'commute', 'movies', 'shopping', 'other'};

/// Icon given to tags the user makes themselves.
const customTagIcon = '🏷️';

Map<String, Object> categoryToJson(Category c) => {'id': c.id, 'label': c.label, 'icon': c.icon};

Category categoryFromJson(Map<String, dynamic> j) => Category(j['id'] as String, j['label'] as String, j['icon'] as String);

/// A new user-made tag. The id comes from the label and never collides with [existing].
Category newCustomCategory(String label, Iterable<Category> existing) {
  final clean = label.trim().replaceAll(RegExp(r'\s+'), ' ');
  final base = 'c_${clean.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_')}';
  final taken = {for (final c in existing) c.id};
  var id = base;
  for (var i = 2; taken.contains(id); i++) {
    id = '$base$i';
  }
  return Category(id, clean, customTagIcon);
}
