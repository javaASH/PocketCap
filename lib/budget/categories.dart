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
