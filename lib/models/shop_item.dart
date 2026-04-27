class ShopItem {
  final String id;
  final String name;
  final String emoji;
  final int price;
  final String slot;
  // 스프라이트 크기 대비 오버레이 위치 (0.0 ~ 1.0)
  final double offsetTop;
  final double offsetLeft;
  final double emojiScale; // size * scale = fontSize

  const ShopItem({
    required this.id,
    required this.name,
    required this.emoji,
    required this.price,
    required this.slot,
    required this.offsetTop,
    required this.offsetLeft,
    this.emojiScale = 0.28,
  });
}

class ShopItems {
  static const all = [
    ShopItem(
      id: 'sunglasses',
      name: '선글라스',
      emoji: '🕶️',
      price: 30,
      slot: 'face',
      offsetTop: 0.20,
      offsetLeft: 0.28,
      emojiScale: 0.26,
    ),
    ShopItem(
      id: 'crown',
      name: '왕관',
      emoji: '👑',
      price: 50,
      slot: 'head',
      offsetTop: 0.02,
      offsetLeft: 0.28,
      emojiScale: 0.30,
    ),
    ShopItem(
      id: 'cap',
      name: '런닝 캡',
      emoji: '🧢',
      price: 25,
      slot: 'head',
      offsetTop: 0.04,
      offsetLeft: 0.28,
      emojiScale: 0.30,
    ),
    ShopItem(
      id: 'vest',
      name: '러닝 조끼',
      emoji: '🦺',
      price: 40,
      slot: 'body',
      offsetTop: 0.48,
      offsetLeft: 0.30,
      emojiScale: 0.28,
    ),
    ShopItem(
      id: 'bandana',
      name: '반다나',
      emoji: '🎀',
      price: 20,
      slot: 'neck',
      offsetTop: 0.38,
      offsetLeft: 0.30,
      emojiScale: 0.22,
    ),
    ShopItem(
      id: 'medal',
      name: '금메달',
      emoji: '🏅',
      price: 80,
      slot: 'body',
      offsetTop: 0.50,
      offsetLeft: 0.56,
      emojiScale: 0.24,
    ),
    ShopItem(
      id: 'bone',
      name: '뼈다귀',
      emoji: '🦴',
      price: 15,
      slot: 'mouth',
      offsetTop: 0.30,
      offsetLeft: 0.52,
      emojiScale: 0.20,
    ),
    ShopItem(
      id: 'star',
      name: '별빛 오라',
      emoji: '⭐',
      price: 100,
      slot: 'aura',
      offsetTop: -0.05,
      offsetLeft: 0.66,
      emojiScale: 0.22,
    ),
  ];

  static ShopItem? findById(String id) {
    try {
      return all.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }

  static List<ShopItem> bySlot(String slot) =>
      all.where((item) => item.slot == slot).toList();
}
