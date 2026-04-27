import 'package:flutter/material.dart';
import '../models/profile.dart';
import '../models/shop_item.dart';
import '../services/storage_service.dart';
import '../utils/breed_assets.dart';
import '../widgets/dog_sprite_widget.dart';

const _kBg = Color(0xFF0f1923);
const _kCard = Color(0xFF1c2a3a);
const _kYellow = Color(0xFFf0c040);
const _kGrey = Color(0xFF6b7a8d);

class ShopScreen extends StatefulWidget {
  final Profile profile;

  const ShopScreen({super.key, required this.profile});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late Profile _profile;

  @override
  void initState() {
    super.initState();
    _profile = widget.profile;
    // 최신 프로필 로드 (포인트 반영)
    StorageService.loadProfile().then((p) {
      if (p != null && mounted) setState(() => _profile = p);
    });
  }

  Future<void> _buy(ShopItem item) async {
    if (_profile.ownedItems.contains(item.id)) return;
    if (_profile.points < item.price) {
      _showSnack('포인트가 부족해요! (${_profile.points}pt / ${item.price}pt 필요)');
      return;
    }
    final ok = await StorageService.buyItem(item.id, item.price);
    if (!ok) return;
    final updated = await StorageService.loadProfile();
    if (mounted && updated != null) {
      setState(() => _profile = updated);
      _showSnack('${item.name} 구매 완료! 🎉');
    }
  }

  Future<void> _toggleEquip(ShopItem item) async {
    if (!_profile.ownedItems.contains(item.id)) return;

    final currentlyEquipped = _profile.equippedItems[item.slot] == item.id;
    await StorageService.equipItem(item.slot, currentlyEquipped ? null : item.id);
    final updated = await StorageService.loadProfile();
    if (mounted && updated != null) setState(() => _profile = updated);
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: _kCard,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorId = BreedAssets.toColorId(_profile.breed, _profile.color);
    final idleFrames = BreedAssets.idleFrames(_profile.breed, colorId: colorId);

    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            // 헤더
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.pop(context, _profile),
                    child: const Text('← 돌아가기',
                        style: TextStyle(
                            color: _kYellow,
                            fontSize: 15,
                            fontWeight: FontWeight.w600)),
                  ),
                  const Expanded(
                    child: Text('강아지 샵 🛍️',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                  ),
                  // 포인트
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _kYellow.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: _kYellow.withValues(alpha: 0.5), width: 1),
                    ),
                    child: Text(
                      '${_profile.points} pt',
                      style: const TextStyle(
                          color: _kYellow,
                          fontSize: 13,
                          fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: _kCard, height: 1),
            // 강아지 미리보기
            Container(
              color: const Color(0xFF111d27),
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(
                children: [
                  DogSpriteWidget(
                    frames: idleFrames,
                    fps: 6,
                    size: 120,
                    equippedItems: _profile.equippedItems,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _profile.dogName.isNotEmpty
                        ? _profile.dogName
                        : '강아지',
                    style: const TextStyle(
                        color: _kYellow,
                        fontSize: 14,
                        fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '장착 중: ${_equippedSummary()}',
                    style: const TextStyle(color: _kGrey, fontSize: 12),
                  ),
                ],
              ),
            ),
            const Divider(color: _kCard, height: 1),
            // 아이템 목록
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.1,
                ),
                itemCount: ShopItems.all.length,
                itemBuilder: (_, i) => _ItemCard(
                  item: ShopItems.all[i],
                  owned: _profile.ownedItems.contains(ShopItems.all[i].id),
                  equipped: _profile.equippedItems[ShopItems.all[i].slot] ==
                      ShopItems.all[i].id,
                  canAfford: _profile.points >= ShopItems.all[i].price,
                  onBuy: () => _buy(ShopItems.all[i]),
                  onEquip: () => _toggleEquip(ShopItems.all[i]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _equippedSummary() {
    final items = _profile.equippedItems.values
        .map((id) => ShopItems.findById(id)?.emoji ?? '')
        .where((e) => e.isNotEmpty)
        .join(' ');
    return items.isEmpty ? '없음' : items;
  }
}

class _ItemCard extends StatelessWidget {
  final ShopItem item;
  final bool owned;
  final bool equipped;
  final bool canAfford;
  final VoidCallback onBuy;
  final VoidCallback onEquip;

  const _ItemCard({
    required this.item,
    required this.owned,
    required this.equipped,
    required this.canAfford,
    required this.onBuy,
    required this.onEquip,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: owned ? onEquip : (canAfford ? onBuy : null),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: equipped
              ? _kYellow.withValues(alpha: 0.12)
              : _kCard,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: equipped
                ? _kYellow
                : owned
                    ? const Color(0xFF4caf50)
                    : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(item.emoji, style: const TextStyle(fontSize: 36)),
            const SizedBox(height: 8),
            Text(item.name,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            if (owned)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: equipped
                      ? _kYellow
                      : const Color(0xFF4caf50),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  equipped ? '장착 중 ✓' : '장착하기',
                  style: TextStyle(
                      color: equipped ? _kBg : Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700),
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${item.price} pt',
                    style: TextStyle(
                        color: canAfford ? _kYellow : _kGrey,
                        fontSize: 13,
                        fontWeight: FontWeight.w700),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
