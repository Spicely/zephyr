class MenuItem {
  final String label;
  final String key;
  final String icon;
  final String activeIcon;

  const MenuItem({
    required this.label,
    required this.key,
    required this.icon,
    required this.activeIcon,
  });

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
    label: json['label']?.toString() ?? '',
    key: json['key']?.toString() ?? '',
    icon: json['icon']?.toString() ?? '',
    activeIcon: json['activeIcon']?.toString() ?? '',
  );
}

typedef MenuItemModel = MenuItem;
