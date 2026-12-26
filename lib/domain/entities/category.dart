class Category {
  final String id;
  final String name;
  final String iconName;
  final int bgColorHex;
  final String? imageUrl;
  final bool isShortcut;

  const Category({
    required this.id,
    required this.name,
    required this.iconName,
    required this.bgColorHex,
    this.imageUrl,
    this.isShortcut = false,
  });
}
