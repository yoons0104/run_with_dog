// 품종별 스프라이트 프레임 경로 매핑.
// idle이 없는 품종은 running 프레임을 대신 사용.
class BreedAssets {
  static const _breeds = [
    'golden_retriever',
    'husky',
    'greyhound',
    'corgi',
    'border_collie',
    'dalmatian',
    'beagle',
    'pug',
  ];

  // idle 에셋이 실제로 존재하는 품종 (모든 8마리 완료)
  static const _hasIdleSet = {
    'golden_retriever',
    'husky',
    'greyhound',
    'corgi',
    'border_collie',
    'dalmatian',
    'beagle',
    'pug',
  };

  static List<String> runningFrames(String breed) {
    final b = _breeds.contains(breed) ? breed : 'golden_retriever';
    return List.generate(
      6,
      (i) => 'assets/sprites/$b/running/frame_${i.toString().padLeft(3, '0')}.png',
    );
  }

  static List<String> idleFrames(String breed) {
    final b = _breeds.contains(breed) ? breed : 'golden_retriever';
    if (_hasIdleSet.contains(b)) {
      return List.generate(
        8,
        (i) => 'assets/sprites/$b/idle/frame_${i.toString().padLeft(3, '0')}.png',
      );
    }
    // idle 없으면 running으로 대체
    return runningFrames(b);
  }
}
