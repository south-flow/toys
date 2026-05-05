import 'package:flutter/material.dart';
import 'main_shell.dart';
import 'parent_center_page.dart';
import 'home_page_v2.dart';
import 'history_page.dart';
import '../theme.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return MainShell(
      home: const HomeContent(),
      parentCenter: const ParentCenterPage(),
    );
  }
}

class HomeContent extends StatefulWidget {
  const HomeContent({Key? key}) : super(key: key);

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent> with TickerProviderStateMixin {
  int _selectedAiIndex = 0;
  String _childAgeGenderSubtitle = '年龄/性别';

  late AnimationController _pulseController;
  late AnimationController _slideController;
  late Animation<double> _pulseAnimation;
  late Animation<Offset> _slideAnimation;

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

  static const List<_AiChoice> _aiChoices = [
    _AiChoice('小熊猫', 'assets/xiongmao.png', '🐼'),
    _AiChoice('小猫咪', 'assets/ai2.png', '🐱'),
    _AiChoice('奥特曼', 'assets/aoteman.png', '🦸'),
    _AiChoice('海绵宝宝', 'assets/haimian.png', '🧽'),
  ];

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    _slideController = AnimationController(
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

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.easeOutCubic,
    ));

    _slideController.forward();
    StoryHistory.instance.loadForUser('Sarah Hessy');
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _slideController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 顶部栏：问候 + 操作入口
              _buildHeader(),
              const SizedBox(height: 24),

              // 欢迎卡片
              _buildWelcomeCard(),
              const SizedBox(height: 32),

              // 主标题区
              _buildSectionTitle(),
              const SizedBox(height: 20),

              // AI 角色选择
              _buildAiSelector(),
              const SizedBox(height: 24),

              // 选中角色大图
              _buildSelectedPreview(),
              const SizedBox(height: 24),

              // 快捷功能
              _buildQuickActions(),
              const SizedBox(height: 32),

              // 开始按钮
              _buildStartButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SlideTransition(
      position: _slideAnimation,
      child: Row(
        children: [
          // 左：孩子信息
          Expanded(
            child: GestureDetector(
              onTap: _showChildAgeGenderDialog,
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
                          Text(
                            '孩子信息',
                            style: kLabelSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _childAgeGenderSubtitle,
                            style: kLabelLarge,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: kPrimaryLight,
                        borderRadius: kRadiusSmall,
                      ),
                      child: const Icon(
                        Icons.chevron_right_rounded,
                        color: kPrimary,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // 右：问候 + 历史
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _greetingEmoji(),
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _greeting(),
                    style: kBodySmall.copyWith(color: kTextSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const HistoryPage()),
                ),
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
                      Text(
                        '历史',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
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
    return SlideTransition(
      position: _slideAnimation,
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
                const Text(
                  '✨',
                  style: TextStyle(fontSize: 24),
                ),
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
              style: kBodyMedium.copyWith(
                color: Colors.white.withOpacity(0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle() {
    return SlideTransition(
      position: _slideAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                    const Text('🎭', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text(
                      '选择伙伴',
                      style: kLabelMedium.copyWith(color: kSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '选择你的小伙伴',
            style: kHeadingMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '选一个喜欢的角色，开始讲故事吧',
            style: kBodyMedium.copyWith(color: kTextSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildAiSelector() {
    return SlideTransition(
      position: _slideAnimation,
      child: SizedBox(
        height: 100,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _aiChoices.length,
          separatorBuilder: (_, __) => const SizedBox(width: 12),
          itemBuilder: (context, index) {
            final selected = index == _selectedAiIndex;
            return GestureDetector(
              onTap: () => setState(() => _selectedAiIndex = index),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                width: 80,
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
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      width: selected ? 50 : 40,
                      height: selected ? 50 : 40,
                      decoration: BoxDecoration(
                        color: selected ? Colors.white.withOpacity(0.2) : kSurfaceLight,
                        borderRadius: kRadiusMedium,
                      ),
                      child: Center(
                        child: Text(
                          _aiChoices[index].emoji,
                          style: TextStyle(fontSize: selected ? 28 : 24),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _aiChoices[index].name,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: selected ? Colors.white : kTextSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSelectedPreview() {
    return SlideTransition(
      position: _slideAnimation,
      child: AnimatedBuilder(
        listenable: _pulseController,
        builder: (context, child) {
          return Transform.scale(
            scale: _pulseAnimation.value,
            child: Container(
              width: double.infinity,
              height: 220,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    kPrimaryLight,
                    kSecondaryLight,
                    kAccentLight,
                  ],
                ),
                borderRadius: kRadiusXLarge,
                border: Border.all(color: kBorderLight),
                boxShadow: kShadowLarge,
              ),
              child: Stack(
                children: [
                  // 装饰元素
                  Positioned(
                    top: 20,
                    left: 20,
                    child: Text(
                      '✨',
                      style: TextStyle(
                        fontSize: 20,
                        color: kAccent.withOpacity(0.6),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 30,
                    right: 30,
                    child: Text(
                      '⭐',
                      style: TextStyle(
                        fontSize: 16,
                        color: kPrimary.withOpacity(0.6),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 25,
                    left: 30,
                    child: Text(
                      '💫',
                      style: TextStyle(
                        fontSize: 18,
                        color: kSecondary.withOpacity(0.6),
                      ),
                    ),
                  ),

                  // 主图
                  Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: Container(
                        key: ValueKey(_aiChoices[_selectedAiIndex].assetPath),
                        width: 160,
                        height: 160,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.9),
                          borderRadius: kRadiusXLarge,
                          boxShadow: kShadowMedium,
                        ),
                        child: ClipRRect(
                          borderRadius: kRadiusXLarge,
                          child: Image.asset(
                            _aiChoices[_selectedAiIndex].assetPath,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => Center(
                              child: Text(
                                _aiChoices[_selectedAiIndex].emoji,
                                style: const TextStyle(fontSize: 80),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 角色名字
                  Positioned(
                    bottom: 20,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: kRadiusLarge,
                          boxShadow: kShadowSmall,
                        ),
                        child: Text(
                          _aiChoices[_selectedAiIndex].name,
                          style: kLabelLarge.copyWith(color: kPrimary),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickActions() {
    return SlideTransition(
      position: _slideAnimation,
      child: Row(
        children: [
          Expanded(
            child: _buildQuickActionCard(
              icon: '📖',
              title: '故事模式',
              subtitle: '听精彩故事',
              gradient: kWarmGradient,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _buildQuickActionCard(
              icon: '🎮',
              title: '互动模式',
              subtitle: '和玩具聊天',
              gradient: kSkyGradient,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard({
    required String icon,
    required String title,
    required String subtitle,
    required LinearGradient gradient,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: kRadiusLarge,
        boxShadow: kShadowSmall,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 12),
          Text(
            title,
            style: kLabelLarge.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: kBodySmall.copyWith(
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStartButton() {
    return SlideTransition(
      position: _slideAnimation,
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
                onPressed: () {
                  final shell = MainShell.of(context);
                  final assets = [
                    'assets/xiongmao.png',
                    'assets/ai2.png',
                    'assets/aoteman.png',
                    'assets/haimian.png',
                  ];
                  final names = ['花花熊猫', '小咪咪', '奥特曼', '海绵宝宝'];
                  shell?.setAnimal(assets[_selectedAiIndex], names[_selectedAiIndex]);
                  shell?.switchToTab(1);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: kRadiusLarge,
                  ),
                  textStyle: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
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

  Future<void> _showChildAgeGenderDialog() async {
    final initialAge = _childAgeGenderSubtitle.startsWith('2-6')
        ? '2-6岁'
        : (_childAgeGenderSubtitle.startsWith('7') ? '7岁+' : '2-6岁');
    final initialGender = _childAgeGenderSubtitle.contains('女') ? '女' : '男';

    final result = await showDialog<Map<String, String>>(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        String tempAge = initialAge;
        String tempGender = initialGender;
        return StatefulBuilder(
          builder: (context, setState) {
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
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
                          child: Text(
                            '选择孩子信息',
                            style: kHeadingSmall,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: kSurfaceLight,
                              borderRadius: kRadiusSmall,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              color: kTextSecondary,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Text(
                      '年龄段',
                      style: kLabelMedium,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: choiceCard(
                            selected: tempAge == '2-6岁',
                            text: '2-6岁',
                            emoji: '🧒',
                            onTap: () => setState(() => tempAge = '2-6岁'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: choiceCard(
                            selected: tempAge == '7岁+',
                            text: '7岁+',
                            emoji: '👦',
                            onTap: () => setState(() => tempAge = '7岁+'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text(
                      '性别',
                      style: kLabelMedium,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: choiceCard(
                            selected: tempGender == '男',
                            text: '男孩',
                            emoji: '👦',
                            onTap: () => setState(() => tempGender = '男'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: choiceCard(
                            selected: tempGender == '女',
                            text: '女孩',
                            emoji: '👧',
                            onTap: () => setState(() => tempGender = '女'),
                          ),
                        ),
                      ],
                    ),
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
                          shape: RoundedRectangleBorder(
                            borderRadius: kRadiusMedium,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(context, {
                            'age': tempAge,
                            'gender': tempGender,
                          });
                        },
                        child: const Text(
                          '确定',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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
    setState(() {
      _childAgeGenderSubtitle = '${result['age']}/${result['gender']}';
    });
    if (result['age'] == '7岁+') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => const HomePageV2(),
        ),
      );
    }
  }
}

class _AiChoice {
  final String name;
  final String assetPath;
  final String emoji;
  const _AiChoice(this.name, this.assetPath, this.emoji);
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
