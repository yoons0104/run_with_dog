import 'package:flutter/material.dart';
import '../models/profile.dart';
import '../services/storage_service.dart';
import 'running_screen.dart';

const _kBg = Color(0xFF0f1923);
const _kCard = Color(0xFF1c2a3a);
const _kYellow = Color(0xFFf0c040);
const _kGrey = Color(0xFF6b7a8d);

const _dogs = [
  {'breed': 'golden_retriever', 'name': '골든 리트리버', 'emoji': '🐕', 'colors': ['크림', '골드', '다크골드']},
  {'breed': 'husky', 'name': '허스키', 'emoji': '🐺', 'colors': ['블랙&화이트', '그레이&화이트', '브라운&화이트', '순백']},
  {'breed': 'greyhound', 'name': '그레이하운드', 'emoji': '🐩', 'colors': ['블랙', '화이트', '블루', '브린들', '황갈색']},
  {'breed': 'corgi', 'name': '코기', 'emoji': '🦊', 'colors': ['레드&화이트', '세이블&화이트', '트라이컬러']},
  {'breed': 'border_collie', 'name': '보더콜리', 'emoji': '🐾', 'colors': ['블랙&화이트', '브라운&화이트', '블루멀']},
  {'breed': 'dalmatian', 'name': '달마시안', 'emoji': '⬛', 'colors': ['블랙스팟', '브라운스팟']},
  {'breed': 'beagle', 'name': '비글', 'emoji': '👂', 'colors': ['트라이컬러', '레드&화이트', '레몬&화이트']},
  {'breed': 'pug', 'name': '퍼그', 'emoji': '😤', 'colors': ['황갈색', '블랙']},
];

const _difficulties = [
  {'id': 'walk', 'label': '산책 모드', 'emoji': '🚶', 'desc': '편안하게 걷기\n부담 없는 일상 운동', 'color': 0xFF4caf50},
  {'id': 'jog', 'label': '조깅 모드', 'emoji': '🏃', 'desc': '적당한 페이스\n규칙적인 러닝', 'color': 0xFFff9800},
  {'id': 'sprint', 'label': '스프린트 모드', 'emoji': '⚡', 'desc': '고강도 인터벌\n한계에 도전', 'color': 0xFFe94560},
];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 1;
  String _userName = '';
  String _breed = '';
  String _dogName = '';
  String _color = '';
  String _difficulty = '';
  double _weight = 65.0;

  Future<void> _done() async {
    final profile = Profile(
      userName: _userName,
      breed: _breed,
      dogName: _dogName,
      color: _color,
      difficulty: _difficulty,
      weight: _weight,
    );
    await StorageService.saveProfile(profile);
    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => RunningScreen(profile: profile)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: SafeArea(
        child: Column(
          children: [
            _ProgressBar(step: _step),
            Expanded(
              child: _stepWidget(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stepWidget() {
    switch (_step) {
      case 1:
        return _StepName(
          value: _userName,
          onChange: (v) => setState(() => _userName = v),
          onNext: () => setState(() => _step = 2),
        );
      case 2:
        return _StepBreed(
          value: _breed,
          onChange: (v) => setState(() { _breed = v; _color = ''; }),
          onNext: () => setState(() => _step = 3),
          onBack: () => setState(() => _step = 1),
        );
      case 3:
        return _StepDogDetail(
          breed: _breed,
          dogName: _dogName,
          color: _color,
          onNameChange: (v) => setState(() => _dogName = v),
          onColorChange: (v) => setState(() => _color = v),
          onNext: () => setState(() => _step = 4),
          onBack: () => setState(() => _step = 2),
        );
      case 4:
        return _StepDifficulty(
          value: _difficulty,
          weight: _weight,
          onChange: (v) => setState(() => _difficulty = v),
          onWeightChange: (v) => setState(() => _weight = v),
          onDone: _done,
          onBack: () => setState(() => _step = 3),
        );
      default:
        return const SizedBox.shrink();
    }
  }
}

class _ProgressBar extends StatelessWidget {
  final int step;
  const _ProgressBar({required this.step});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: step / 4,
              backgroundColor: const Color(0xFF1c2a3a),
              color: _kYellow,
              minHeight: 4,
            ),
          ),
        ),
        Text(
          'STEP $step / 4',
          style: const TextStyle(color: _kGrey, fontSize: 11, letterSpacing: 2),
        ),
      ],
    );
  }
}

class _StepName extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChange;
  final VoidCallback onNext;

  const _StepName({required this.value, required this.onChange, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          const Text('👤', textAlign: TextAlign.center, style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text('반가워요!', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('이름을 알려주세요', textAlign: TextAlign.center,
              style: TextStyle(color: _kGrey, fontSize: 15)),
          const SizedBox(height: 32),
          TextField(
            autofocus: true,
            maxLength: 12,
            style: const TextStyle(color: Colors.white, fontSize: 18),
            decoration: const InputDecoration(
              hintText: '닉네임 입력',
              hintStyle: TextStyle(color: _kGrey),
              counterStyle: TextStyle(color: _kGrey),
              filled: true,
              fillColor: _kCard,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                borderSide: BorderSide.none,
              ),
              contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            ),
            onChanged: onChange,
          ),
          const Spacer(),
          _NextButton(label: '다음 →', enabled: value.trim().isNotEmpty, onTap: onNext),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StepBreed extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChange;
  final VoidCallback onNext;
  final VoidCallback onBack;

  const _StepBreed({required this.value, required this.onChange, required this.onNext, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          const Text('🐕', textAlign: TextAlign.center, style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text('같이 달릴 친구', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('강아지 종류를 선택해주세요', textAlign: TextAlign.center,
              style: TextStyle(color: _kGrey, fontSize: 15)),
          const SizedBox(height: 20),
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.4,
              ),
              itemCount: _dogs.length,
              itemBuilder: (_, i) {
                final dog = _dogs[i];
                final selected = value == dog['breed'];
                return GestureDetector(
                  onTap: () => onChange(dog['breed'] as String),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color: _kCard,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? _kYellow : Colors.transparent,
                        width: 2,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(dog['emoji'] as String, style: const TextStyle(fontSize: 32)),
                        const SizedBox(height: 6),
                        Text(
                          dog['name'] as String,
                          style: TextStyle(
                            color: selected ? _kYellow : _kGrey,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          _NavRow(
            onBack: onBack,
            onNext: onNext,
            nextEnabled: value.isNotEmpty,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StepDogDetail extends StatelessWidget {
  final String breed;
  final String dogName;
  final String color;
  final ValueChanged<String> onNameChange;
  final ValueChanged<String> onColorChange;
  final VoidCallback onNext;
  final VoidCallback onBack;

  const _StepDogDetail({
    required this.breed, required this.dogName, required this.color,
    required this.onNameChange, required this.onColorChange,
    required this.onNext, required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final dog = _dogs.firstWhere((d) => d['breed'] == breed);
    final colors = dog['colors'] as List;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  Text(dog['emoji'] as String, textAlign: TextAlign.center, style: const TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(dog['name'] as String, textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text('강아지 정보를 입력해주세요', textAlign: TextAlign.center,
                      style: TextStyle(color: _kGrey, fontSize: 15)),
                  const SizedBox(height: 24),
                  const Text('강아지 이름', style: TextStyle(color: _kGrey, fontSize: 13, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  TextField(
                    maxLength: 10,
                    style: const TextStyle(color: Colors.white, fontSize: 18),
                    decoration: const InputDecoration(
                      hintText: '예: 뭉치, 코코, 보리',
                      hintStyle: TextStyle(color: _kGrey),
                      counterStyle: TextStyle(color: _kGrey),
                      filled: true,
                      fillColor: _kCard,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(14)),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    ),
                    onChanged: onNameChange,
                  ),
                  const SizedBox(height: 8),
                  const Text('털 색깔', style: TextStyle(color: _kGrey, fontSize: 13, letterSpacing: 1)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: colors.map((c) {
                      final selected = color == c;
                      return GestureDetector(
                        onTap: () => onColorChange(c.toString()),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: _kCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: selected ? _kYellow : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            c as String,
                            style: TextStyle(
                              color: selected ? _kYellow : _kGrey,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          _NavRow(
            onBack: onBack,
            onNext: onNext,
            nextEnabled: dogName.trim().isNotEmpty && color.isNotEmpty,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _StepDifficulty extends StatelessWidget {
  final String value;
  final double weight;
  final ValueChanged<String> onChange;
  final ValueChanged<double> onWeightChange;
  final VoidCallback onDone;
  final VoidCallback onBack;

  const _StepDifficulty({
    required this.value,
    required this.weight,
    required this.onChange,
    required this.onWeightChange,
    required this.onDone,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 24),
          const Text('🏅', textAlign: TextAlign.center, style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          const Text('러닝 난이도', textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('어떤 페이스로 달릴까요?', textAlign: TextAlign.center,
              style: TextStyle(color: _kGrey, fontSize: 15)),
          const SizedBox(height: 24),
          ...(_difficulties.map((d) {
            final selected = value == d['id'];
            final color = Color(d['color'] as int);
            return GestureDetector(
              onTap: () => onChange(d['id'] as String),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _kCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? color : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: Row(
                  children: [
                    Text(d['emoji'] as String, style: const TextStyle(fontSize: 32)),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d['label'] as String,
                            style: TextStyle(
                              color: selected ? color : Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            d['desc'] as String,
                            style: const TextStyle(color: _kGrey, fontSize: 13, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                        child: const Icon(Icons.check, color: Colors.white, size: 16),
                      ),
                  ],
                ),
              ),
            );
          })),
          const SizedBox(height: 20),
          // 체중 입력
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            decoration: BoxDecoration(
              color: _kCard,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                const Text('⚖️', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                const Text('체중',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
                const Text('  (칼로리 계산용)',
                    style: TextStyle(color: _kGrey, fontSize: 12)),
                const Spacer(),
                GestureDetector(
                  onTap: () => onWeightChange(
                      (weight - 1).clamp(30.0, 200.0)),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0f1923),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: const Text('−',
                        style: TextStyle(
                            color: _kYellow,
                            fontSize: 20,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
                SizedBox(
                  width: 56,
                  child: Text(
                    '${weight.round()} kg',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700),
                  ),
                ),
                GestureDetector(
                  onTap: () => onWeightChange(
                      (weight + 1).clamp(30.0, 200.0)),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0f1923),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: const Text('+',
                        style: TextStyle(
                            color: _kYellow,
                            fontSize: 20,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          _NavRow(
            onBack: onBack,
            onNext: onDone,
            nextEnabled: value.isNotEmpty,
            nextLabel: '시작! 🐾',
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _NextButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _NextButton({required this.label, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedOpacity(
        opacity: enabled ? 1.0 : 0.35,
        duration: const Duration(milliseconds: 150),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: _kYellow,
            borderRadius: BorderRadius.circular(32),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              color: _kBg,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _NavRow extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;
  final bool nextEnabled;
  final String nextLabel;

  const _NavRow({
    required this.onBack,
    required this.onNext,
    required this.nextEnabled,
    this.nextLabel = '다음 →',
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: onBack,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 16),
              decoration: BoxDecoration(
                color: _kCard,
                borderRadius: BorderRadius.circular(32),
              ),
              alignment: Alignment.center,
              child: const Text('← 이전',
                  style: TextStyle(color: _kGrey, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _NextButton(label: nextLabel, enabled: nextEnabled, onTap: onNext),
        ),
      ],
    );
  }
}
