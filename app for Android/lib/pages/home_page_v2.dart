import 'package:flutter/material.dart';
import 'placeholder_page.dart';
import 'history_page.dart';
import 'story_create_page.dart';
import 'parent_center_page.dart';
import 'home_page.dart';
import '../theme.dart';

class HomePageV2 extends StatefulWidget {
  final String username;
  const HomePageV2({super.key, this.username = 'Sarah Hessy'});
  @override
  State<HomePageV2> createState() => _HomePageState();
}

class _HomePageState extends State<HomePageV2> with TickerProviderStateMixin {
  int _tabIndex = 0;
  int _selectedAnimal = 0; // 0=dog, 1=cat
  int _selectedType = 0; // 0=古代, 1=奥特曼
  bool _lateNightShown = false;
  String _ageGenderLabel = '7岁+/男';

  late AnimationController _pulseController;
  late AnimationController _bounceController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _bounceAnimation;

  String _greeting() {
    final h = DateTime.now().toLocal().hour;
    if (h >= 5 && h < 12) return '早上好';
    if (h >= 12 && h < 18) return '下午好';
    return '晚上好';
  }

  String _greetingEmoji() {
    final h = DateTime.now().toLocal().hour;
    if (h >= 5 && h < 12) return '🌅';
    if (h >= 12 && h < 18) return '☀️';
    return '🌙';
  }

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.05,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    _bounceAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.elasticOut,
    ));

    _bounceController.forward();
    StoryHistory.instance.loadForUser(widget.username);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = DateTime.now().toLocal().hour;
      if ((h >= 22 || h < 5) && !_lateNightShown) {
        _lateNightShown = true;
        _showLateNightDialog();
      }
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  Future<void> _showAgeGenderDialog() async {
    final initialAge = _ageGenderLabel.startsWith('2-6') ? '2-6岁' : '7岁+';
    final initialGender = _ageGenderLabel.contains('女') ? '女' : '男';

    final result = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        String tempAge = initialAge;
        String tempGender = initialGender;
        return StatefulBuilder(
          builder: (context, setS) {
            Widget choiceCard({
              required bool selected,
              required String text,
              required String emoji,
              required VoidCallback onTap,
            }) {
              return GestureDetector(
                onTap: onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: selected ? kPrimaryGradient : null,
                    color: selected ? null : kSurfaceLight,
                    borderRadius: kRadiusMedium,
                    border: Border.all(
                      color: selected ? Colors.transparent : kBorderLight,
                      width: selected ? 0 : 1,
                    ),
                    boxShadow: selected ? kShadowSmall : null,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(emoji, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Text(
                        text,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected ? Colors.white : kTextPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                width: 320,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: kCardBg,
                  borderRadius: kRadiusXLarge,
                  boxShadow: kShadowLarge,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: kWarmGradient,
                            borderRadius: kRadiusMedium,
                          ),
                          child: const Center(
                            child: Text('👶', style: TextStyle(fontSize: 24)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('选择孩子信息', style: kHeadingSmall),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: kSurfaceLight,
                              borderRadius: kRadiusSmall,
                            ),
                            child: const Icon(Icons.close_rounded, color: kTextSecondary, size: 20),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text('年龄段', style: kLabelMedium),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: choiceCard(selected: tempAge == '2-6岁', text: '2-6岁', emoji: '🧒', onTap: () => setS(() => tempAge = '2-6岁'))),
                      const SizedBox(width: 12),
                      Expanded(child: choiceCard(selected: tempAge == '7岁+', text: '7岁+', emoji: '👦', onTap: () => setS(() => tempAge = '7岁+'))),
                    ]),
                    const SizedBox(height: 20),
                    Text('性别', style: kLabelMedium),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: choiceCard(selected: tempGender == '男', text: '男孩', emoji: '👦', onTap: () => setS(() => tempGender = '男'))),
                      const SizedBox(width: 12),
                      Expanded(child: choiceCard(selected: tempGender == '女', text: '女孩', emoji: '👧', onTap: () => setS(() => tempGender = '女'))),
                    ]),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      height: 52,
                      decoration: BoxDecoration(
                        gradient: kPrimaryGradient,
                        borderRadius: kRadiusMedium,
                        boxShadow: kShadowMedium,
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(borderRadius: kRadiusMedium),
                        ),
                        onPressed: () => Navigator.pop(context, {'age': tempAge, 'gender': tempGender}),
                        child: const Text('确定', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result == null) return;
    setState(() => _ageGenderLabel = '${result['age']}/${result['gender']}');
    if (result['age'] == '2-6岁' && mounted) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomePage()));
    }
  }

  void _showLateNightDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) {
        return Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            width: 300,
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: kCardBg,
              borderRadius: kRadiusXLarge,
              boxShadow: kShadowLarge,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    gradient: kSunsetGradient,
                    borderRadius: kRadiusLarge,
                    boxShadow: kShadowMedium,
                  ),
                  child: const Center(
                    child: Text('🌙', style: TextStyle(fontSize: 32)),
                  ),
                ),
                const SizedBox(height: 20),
                Text('夜深了', style: kHeadingMedium),
                const SizedBox(height: 8),
                Text(
                  '时间已经很晚了，\n记得早点休息哦~',
                  textAlign: TextAlign.center,
                  style: kBodyMedium.copyWith(color: kTextSecondary, height: 1.6),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: kPrimaryGradient,
                    borderRadius: kRadiusMedium,
                    boxShadow: kShadowMedium,
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(borderRadius: kRadiusMedium),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('知道了', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: IndexedStack(
        index: _tabIndex,
        children: [
          _buildHomeTab(),
          StoryCreatePage(
            onBack: () => setState(() => _tabIndex = 1),
            animalAsset: _selectedAnimal == 0 ? 'assets/dog.png' : 'assets/cat.png',
            animalName: _selectedAnimal == 0 ? '小豆豆' : '小咪咪',
            storyType: _selectedType == 0 ? '古代' : '奥特曼',
          ),
          const ParentCenterPage(),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: kPrimary.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _navItem('🏠', '主页', 0),
                _navItem('📖', '故事', 1),
                _navItem('👤', '我的', 2),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(String emoji, String label, int idx) {
    final active = _tabIndex == idx;
    return GestureDetector(
      onTap: () => setState(() => _tabIndex = idx),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: active ? kPrimaryGradient : null,
          color: active ? null : Colors.transparent,
          borderRadius: kRadiusLarge,
          boxShadow: active ? kShadowSmall : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: active
                  ? Text(
                      emoji,
                      key: ValueKey('$emoji-selected'),
                      style: const TextStyle(fontSize: 20),
                    )
                  : Icon(
                      _getIconForTab(idx),
                      key: ValueKey('$idx-unselected'),
                      size: 22,
                      color: kTextSecondary,
                    ),
            ),
            if (active) ...[
              const SizedBox(width: 8),
              AnimatedOpacity(
                opacity: active ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  IconData _getIconForTab(int idx) {
    switch (idx) {
      case 0:
        return Icons.home_rounded;
      case 1:
        return Icons.auto_stories_rounded;
      case 2:
        return Icons.person_rounded;
      default:
        return Icons.home_rounded;
    }
  }

  Widget _buildHomeTab() {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 顶部栏
            _buildHeader(),
            const SizedBox(height: 24),

            // 欢迎卡片
            _buildWelcomeCard(),
            const SizedBox(height: 28),

            // 选择伙伴
            _buildSectionTitle('选择伙伴', '🎭'),
            const SizedBox(height: 16),
            _buildAnimalSelector(),
            const SizedBox(height: 28),

            // 选择故事类型
            _buildSectionTitle('故事类型', '📚'),
            const SizedBox(height: 16),
            _buildTypeSelector(),
            const SizedBox(height: 32),

            // 开始按钮
            _buildStartButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: _showAgeGenderDialog,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: kCardBg,
                  borderRadius: kRadiusLarge,
                  border: Border.all(color: kBorderLight),
                  boxShadow: kShadowSmall,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        gradient: kWarmGradient,
                        borderRadius: kRadiusMedium,
                      ),
                      child: ClipRRect(
                        borderRadius: kRadiusMedium,
                        child: Image.asset(
                          'assets/child_avatar.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Center(
                            child: Text('👶', style: TextStyle(fontSize: 20)),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('孩子信息', style: kLabelSmall),
                          const SizedBox(height: 2),
                          Text(_ageGenderLabel, style: kLabelLarge),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: kPrimaryLight,
                        borderRadius: kRadiusSmall,
                      ),
                      child: const Icon(Icons.chevron_right_rounded, color: kPrimary, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_greetingEmoji(), style: const TextStyle(fontSize: 16)),
                  const SizedBox(width: 4),
                  Text(_greeting(), style: kBodySmall.copyWith(color: kTextSecondary)),
                ],
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryPage())),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    gradient: kPrimaryGradient,
                    borderRadius: kRadiusMedium,
                    boxShadow: kShadowSmall,
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.history_rounded, color: Colors.white, size: 16),
                      SizedBox(width: 4),
                      Text('历史', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeCard() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: kSunsetGradient,
          borderRadius: kRadiusLarge,
          boxShadow: kShadowMedium,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('✨', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '今天想听什么故事？',
                    style: kHeadingSmall.copyWith(color: Colors.white),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '选择一个喜欢的小伙伴，开始奇妙的冒险吧！',
              style: kBodyMedium.copyWith(color: Colors.white.withOpacity(0.9)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String emoji) {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: kAccentLight,
              borderRadius: kRadiusMedium,
              border: Border.all(color: kAccent.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 4),
                Text(title, style: kLabelMedium.copyWith(color: kSecondary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimalSelector() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Row(
        children: [
          Expanded(child: _animalCard('dog.png', '小豆豆', '🐶', 0)),
          const SizedBox(width: 14),
          Expanded(child: _animalCard('cat.png', '小咪咪', '🐱', 1)),
        ],
      ),
    );
  }

  Widget _animalCard(String file, String name, String emoji, int idx) {
    final selected = _selectedAnimal == idx;
    return GestureDetector(
      onTap: () => setState(() => _selectedAnimal = idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: selected ? kPrimaryGradient : null,
          color: selected ? null : kCardBg,
          borderRadius: kRadiusLarge,
          border: Border.all(
            color: selected ? Colors.transparent : kBorderLight,
            width: selected ? 0 : 1,
          ),
          boxShadow: selected ? kShadowMedium : kShadowSmall,
        ),
        child: Column(
          children: [
            Container(
              height: 100,
              decoration: BoxDecoration(
                color: selected ? Colors.white.withOpacity(0.2) : kSurfaceLight,
                borderRadius: kRadiusMedium,
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: selected
                      ? Text(emoji, key: ValueKey('$emoji-selected'), style: const TextStyle(fontSize: 50))
                      : Image.asset(
                          'assets/$file',
                          key: ValueKey(file),
                          height: 80,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Text(emoji, style: const TextStyle(fontSize: 40)),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              selected ? '$name  ✓' : name,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: selected ? Colors.white : kTextPrimary,
                fontSize: 15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeSelector() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Row(
        children: [
          Expanded(child: _typeCard('古代', '古代.png', '🏰', 0)),
          const SizedBox(width: 14),
          Expanded(child: _typeCard('奥特曼', 'ultraman.png', '🦸', 1)),
        ],
      ),
    );
  }

  Widget _typeCard(String title, String file, String emoji, int idx) {
    final selected = _selectedType == idx;
    return GestureDetector(
      onTap: () => setState(() => _selectedType = idx),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: selected ? kSunsetGradient : null,
          color: selected ? null : kCardBg,
          borderRadius: kRadiusLarge,
          border: Border.all(
            color: selected ? Colors.transparent : kBorderLight,
            width: selected ? 0 : 1,
          ),
          boxShadow: selected ? kShadowMedium : kShadowSmall,
        ),
        child: Column(
          children: [
            Container(
              height: 120,
              decoration: BoxDecoration(
                color: selected ? Colors.white.withOpacity(0.2) : kSurfaceLight,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
              ),
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: selected
                      ? Text(emoji, key: ValueKey('$emoji-selected'), style: const TextStyle(fontSize: 50))
                      : Image.asset(
                          'assets/$file',
                          key: ValueKey(file),
                          height: 90,
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => Text(emoji, style: const TextStyle(fontSize: 40)),
                        ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                selected ? '$title  ✓' : title,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: selected ? Colors.white : kTextPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStartButton() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: AnimatedBuilder(
        listenable: _pulseController,
        builder: (context, child) {
          return Transform.scale(
            scale: 1.0 + (_pulseAnimation.value - 1.0) * 0.5,
            child: Container(
              width: double.infinity,
              height: 60,
              decoration: BoxDecoration(
                gradient: kSunsetGradient,
                borderRadius: kRadiusLarge,
                boxShadow: kShadowLarge,
              ),
              child: ElevatedButton(
                onPressed: () => setState(() => _tabIndex = 1),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(borderRadius: kRadiusLarge),
                  textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('🚀'),
                    SizedBox(width: 8),
                    Text('开始讲故事'),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class AnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext context, Widget? child) builder;
  final Widget? child;

  const AnimatedBuilder({
    super.key,
    required super.listenable,
    required this.builder,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    return builder(context, child);
  }
}
