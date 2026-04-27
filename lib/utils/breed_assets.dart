// 품종 + 털색 변형별 스프라이트 경로 매핑.
// base 색상은 기존 경로, 변형 색상은 {breed}_{colorId} 경로 사용.
class BreedAssets {
  static const _breeds = [
    'golden_retriever', 'husky', 'greyhound', 'corgi',
    'border_collie', 'dalmatian', 'beagle', 'pug',
  ];

  static const _hasIdleSet = {
    'golden_retriever', 'husky', 'greyhound', 'corgi',
    'border_collie', 'dalmatian', 'beagle', 'pug',
  };

  // 기존 캐릭터의 기본 색상 (별도 경로 없이 base 폴더 사용)
  static const _baseColorId = {
    'golden_retriever': 'gold',
    'husky': 'gray_white',
    'greyhound': 'blue',
    'corgi': 'red_white',
    'border_collie': 'black_white',
    'dalmatian': 'black_spots',
    'beagle': 'tricolor',
    'pug': 'fawn',
  };

  // 온보딩 한글 색상 → colorId
  static const _colorMap = <String, Map<String, String>>{
    'golden_retriever': {'크림': 'cream', '골드': 'gold', '다크골드': 'dark_gold'},
    'husky': {'블랙&화이트': 'black_white', '그레이&화이트': 'gray_white', '브라운&화이트': 'brown_white', '순백': 'pure_white'},
    'greyhound': {'블랙': 'black', '화이트': 'white', '블루': 'blue', '브린들': 'brindle', '황갈색': 'fawn'},
    'corgi': {'레드&화이트': 'red_white', '세이블&화이트': 'sable_white', '트라이컬러': 'tricolor'},
    'border_collie': {'블랙&화이트': 'black_white', '브라운&화이트': 'brown_white', '블루멀': 'blue_merle'},
    'dalmatian': {'블랙스팟': 'black_spots', '브라운스팟': 'brown_spots'},
    'beagle': {'트라이컬러': 'tricolor', '레드&화이트': 'red_white', '레몬&화이트': 'lemon_white'},
    'pug': {'황갈색': 'fawn', '블랙': 'black'},
  };

  // 에셋 다운로드 완료된 색상 변형 (크레딧 충전 후 나머지 추가 예정)
  static const _availableVariants = <String, Set<String>>{
    'golden_retriever': {'dark_gold'}, // cream: 처리 중, 추후 추가
    'husky': {'black_white', 'brown_white', 'pure_white'},
    'greyhound': {'black', 'white'}, // brindle/fawn: 크레딧 부족
    // 나머지: corgi, border_collie, dalmatian, beagle, pug → 크레딧 충전 후
  };

  // 한글 색상 → colorId 변환
  static String? toColorId(String breed, String colorKorean) =>
      _colorMap[breed]?[colorKorean];

  // base 색상인지 확인 (기존 sprite 경로 사용)
  static bool _isBase(String breed, String colorId) =>
      _baseColorId[breed] == colorId;

  // variant 에셋 존재 여부
  static bool _hasVariant(String breed, String colorId) =>
      _availableVariants[breed]?.contains(colorId) ?? false;

  static String _variantDir(String breed, String colorId) =>
      'assets/sprites/${breed}_$colorId';

  static List<String> runningFrames(String breed, {String? colorId}) {
    final b = _breeds.contains(breed) ? breed : 'golden_retriever';
    if (colorId != null && !_isBase(b, colorId) && _hasVariant(b, colorId)) {
      return List.generate(
        6,
        (i) => '${_variantDir(b, colorId)}/running/frame_${i.toString().padLeft(3, '0')}.png',
      );
    }
    return List.generate(
      6,
      (i) => 'assets/sprites/$b/running/frame_${i.toString().padLeft(3, '0')}.png',
    );
  }

  static List<String> idleFrames(String breed, {String? colorId}) {
    final b = _breeds.contains(breed) ? breed : 'golden_retriever';
    if (colorId != null && !_isBase(b, colorId) && _hasVariant(b, colorId)) {
      return List.generate(
        8,
        (i) => '${_variantDir(b, colorId)}/idle/frame_${i.toString().padLeft(3, '0')}.png',
      );
    }
    if (_hasIdleSet.contains(b)) {
      return List.generate(
        8,
        (i) => 'assets/sprites/$b/idle/frame_${i.toString().padLeft(3, '0')}.png',
      );
    }
    return runningFrames(b);
  }
}
