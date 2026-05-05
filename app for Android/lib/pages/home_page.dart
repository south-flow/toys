import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'main_shell.dart';
import 'parent_center_page.dart';
import 'home_page_v2.dart';
import 'history_page.dart';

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

class _HomeContentState extends State<HomeContent>
    with TickerProviderStateMixin {
  int _selectedAiIndex = 0;
  String _childAgeGenderSubtitle = '年龄/性别';
  late AnimationController _shimmerController;
  late final PageController _aiPageController;
  late AnimationController _aiSparkleController;

  String _greeting() {
    final h = DateTime.now().toLocal().hour;
    if (h >= 5 && h < 12) return 'Good morning,';
    if (h >= 12 && h < 18) return 'Good afternoon,';
    return 'Good night,';
  }

  static const List<_AiChoice> _aiChoices = [
    _AiChoice('小熊猫', 'assets/xiongmao.png'),
    _AiChoice('小猫咪', 'assets/ai2.png'),
    _AiChoice('奥特曼', 'assets/aoteman.png'),
    _AiChoice('海绵宝宝', 'assets/haimian.png'),
  ];

  @override
  void initState() {
    super.initState();
    StoryHistory.instance.loadForUser('Sarah Hessy');
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();

    _aiPageController = PageController(
      initialPage: _selectedAiIndex,
      viewportFraction: 0.52,
    );
    _aiSparkleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    _aiPageController.dispose();
    _aiSparkleController.dispose();
    super.dispose();
  }

  void goToPlaceholder(BuildContext context, String title) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            title: Text(
              title,
              style: const TextStyle(color: Colors.deepPurple),
            ),
            backgroundColor: Colors.deepPurple,
          ),
          body: Center(
            child: Text(
              '$title 页面，功能待补充',
              style: const TextStyle(fontSize: 22),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0EAFF),
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFEDE0FF),
                    Color(0xFFF8D6F0),
                    Color(0xFFFFE4F4),
                    Color(0xFFDFF0FF),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  stops: [0.0, 0.35, 0.65, 1.0],
                ),
              ),
            ),
          ),
          const Positioned.fill(child: _CloudBubbleLayer()),
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 20,
                      horizontal: 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 58,
                            child: _GlassCard(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE8D8FF), Color(0xFFC8DAFF)],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                              borderRadius: 28,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(28),
                                onTap: _showChildAgeGenderDialog,
                                child: _ChildInfoButton(
                                  subtitle: _childAgeGenderSubtitle,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 92,
                          child: Text(
                            _greeting(),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF6B56A5),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: SizedBox(
                            height: 58,
                            child: GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const HistoryPage()),
                              ),
                              child: const _GlassCard(
                                gradient: LinearGradient(
                                  colors: [Color(0xFFE8D8FF), Color(0xFFC8DAFF)],
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                ),
                                borderRadius: 28,
                                child: _HistoryButton(),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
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
                    child: _CloudStartButton(
                      shimmerController: _shimmerController,
                    ),
                  ),
                  const SizedBox(height: 26),
                  SizedBox(
                    height: 62,
                    child: PageView.builder(
                      controller: _aiPageController,
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _aiChoices.length,
                      onPageChanged: (i) {
                        setState(() => _selectedAiIndex = i);
                        _aiSparkleController.forward(from: 0);
                      },
                      itemBuilder: (context, index) {
                        final selected = index == _selectedAiIndex;
                        return Center(
                          child: _AiMiniChoiceButton(
                            choiceIndex: index,
                            name: _aiChoices[index].name,
                            isSelected: selected,
                            shimmerController: _shimmerController,
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    height: 280,
                    child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        const Positioned(
                          right: -18,
                          top: 20,
                          child: _GoldStar(size: 72),
                        ),
                        AnimatedBuilder(
                          animation: _aiSparkleController,
                          builder: (context, child) {
                            final progress = _aiSparkleController.value;
                            final pulse = math.sin(math.pi * progress);
                            final scale = 0.85 + pulse * 0.35;
                            return IgnorePointer(
                              child: Opacity(
                                opacity: pulse,
                                child: Stack(
                                  children: [
                                    Positioned(
                                      left: 18,
                                      top: 18,
                                      child: Transform.scale(
                                        scale: scale,
                                        child: _GoldStar(size: 26),
                                      ),
                                    ),
                                    Positioned(
                                      right: 42,
                                      top: 48,
                                      child: Transform.scale(
                                        scale: scale,
                                        child: _GoldStar(size: 18),
                                      ),
                                    ),
                                    Positioned(
                                      left: 60,
                                      bottom: 110,
                                      child: Transform.scale(
                                        scale: scale,
                                        child: _GoldStar(size: 22),
                                      ),
                                    ),
                                    Positioned(
                                      right: 12,
                                      bottom: 80,
                                      child: Transform.scale(
                                        scale: scale,
                                        child: _GoldStar(size: 16),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: Transform.translate(
                            offset: const Offset(0, 26),
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 320),
                              transitionBuilder:
                                  (Widget child, Animation<double> animation) {
                                    final sTween = Tween<double>(
                                      begin: 0.92,
                                      end: 1.0,
                                    ).animate(animation);
                                    return ScaleTransition(
                                      scale: sTween,
                                      child: FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      ),
                                    );
                                  },
                              child: Image.asset(
                                key: ValueKey<String>(
                                  _aiChoices[_selectedAiIndex].assetPath,
                                ),
                                _aiChoices[_selectedAiIndex].assetPath,
                                width: 320,
                                height: 245,
                                fit: BoxFit.contain,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 44),
                ],
              ),
            ),
          ),
        ],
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
              required VoidCallback onTap,
            }) {
              return InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(22),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: selected
                        ? const LinearGradient(
                            colors: [Color(0xFFFED6E3), Color(0xFFD0AEFF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : const LinearGradient(
                            colors: [Color(0xFFEDE0FF), Color(0xFFCFE4FF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: Colors.white.withOpacity(selected ? 0.9 : 0.6),
                      width: selected ? 1.8 : 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.purple.withOpacity(
                          selected ? 0.16 : 0.10,
                        ),
                        blurRadius: selected ? 14 : 10,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: selected
                          ? const Color(0xFF5A2DA0)
                          : const Color(0xFF7B4CBF),
                    ),
                  ),
                ),
              );
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              child: Center(
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 360,
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFD7C8FF), Color(0xFFCFE4FF)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.80),
                          width: 1.6,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.purple.withOpacity(0.18),
                            blurRadius: 26,
                            offset: const Offset(0, 18),
                          ),
                          BoxShadow(
                            color: Colors.white.withOpacity(0.55),
                            blurRadius: 12,
                            offset: const Offset(-2, -2),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.child_care_rounded,
                                color: Color(0xFF5A2DA0),
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                '选择孩子信息',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF5A2DA0),
                                ),
                              ),
                              const Spacer(),
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(
                                  Icons.close_rounded,
                                  color: Color(0xFF7B4CBF),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            '年龄段',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF7B4CBF),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: choiceCard(
                                  selected: tempAge == '2-6岁',
                                  text: '2-6岁',
                                  onTap: () {
                                    setState(() => tempAge = '2-6岁');
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: choiceCard(
                                  selected: tempAge == '7岁+',
                                  text: '7岁+',
                                  onTap: () {
                                    setState(() => tempAge = '7岁+');
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            '性别',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF7B4CBF),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: choiceCard(
                                  selected: tempGender == '男',
                                  text: '男',
                                  onTap: () {
                                    setState(() => tempGender = '男');
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: choiceCard(
                                  selected: tempGender == '女',
                                  text: '女',
                                  onTap: () {
                                    setState(() => tempGender = '女');
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(22),
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFED6E3),
                                    Color(0xFFD0AEFF),
                                    Color(0xFFCFE4FF),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.85),
                                  width: 1.6,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.purple.withOpacity(0.20),
                                    blurRadius: 18,
                                    offset: const Offset(0, 10),
                                  ),
                                  BoxShadow(
                                    color: Colors.white.withOpacity(0.6),
                                    blurRadius: 12,
                                    offset: const Offset(-2, -2),
                                  ),
                                ],
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(22),
                                onTap: () {
                                  Navigator.pop(context, {
                                    'age': tempAge,
                                    'gender': tempGender,
                                  });
                                },
                                child: const Center(
                                  child: Text(
                                    '确定',
                                    style: TextStyle(
                                      color: Color(0xFF5A2DA0),
                                      fontSize: 18,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Positioned(
                      right: -10,
                      top: -12,
                      child: _GoldStar(size: 28),
                    ),
                    const Positioned(
                      left: -8,
                      bottom: -14,
                      child: _GoldStar(size: 18),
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

// 以下子组件为原样保留

class _ChildInfoButton extends StatelessWidget {
  final String subtitle;
  const _ChildInfoButton({required this.subtitle});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFD4AAFF), Color(0xFFAAC4FF)],
            ),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(color: Colors.purple.withOpacity(0.18), blurRadius: 8),
            ],
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/child_avatar.png',
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) =>
                  const Icon(Icons.child_care, color: Colors.white, size: 22),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                '修改年龄性别',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF5A2DA0),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 10, color: Color(0xFF7B4CBF)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.chevron_right, color: Color(0xFF7B4CBF), size: 16),
      ],
    );
  }
}

class _HistoryButton extends StatelessWidget {
  const _HistoryButton();
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFFD4AAFF), Color(0xFFAAC4FF)],
            ),
            border: Border.all(color: Colors.white, width: 2),
            boxShadow: [
              BoxShadow(color: Colors.purple.withOpacity(0.18), blurRadius: 8),
            ],
          ),
          child: Image.asset(
            'assets/camera.png',
            color: Colors.white,
            errorBuilder: (_, __, ___) =>
                const Icon(Icons.camera_alt, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Text(
                '查看历史记录',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF5A2DA0),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '拍摄/故事',
                style: TextStyle(fontSize: 10, color: Color(0xFF7B4CBF)),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        const Icon(Icons.chevron_right, color: Color(0xFF7B4CBF), size: 16),
      ],
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final LinearGradient gradient;
  final double borderRadius;

  const _GlassCard({
    required this.child,
    required this.gradient,
    this.borderRadius = 24,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              gradient: gradient,
              borderRadius: BorderRadius.circular(borderRadius),
              border: Border.all(
                color: Colors.white.withOpacity(0.75),
                width: 1.5,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withOpacity(0.12),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.55),
                  blurRadius: 8,
                  offset: const Offset(-2, -2),
                ),
              ],
            ),
            child: child,
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ShimmerOverlayPainter(shimmerValue: 0.36),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CloudBubbleLayer extends StatelessWidget {
  const _CloudBubbleLayer();
  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _BubblePainter());
  }
}

class _BubblePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..style = PaintingStyle.fill;
    final rng = math.Random(202);
    for (int i = 0; i < 14; i++) {
      final x = rng.nextDouble() * size.width;
      final y = size.height * (0.58 + rng.nextDouble() * 0.40);
      final r = 28 + rng.nextDouble() * 78;
      final base = (i % 3 == 0)
          ? const Color(0xFFE8D8FF)
          : (i % 3 == 1)
          ? const Color(0xFFF5D6F8)
          : const Color(0xFFDCEEFF);
      paint.color = base.withOpacity(0.34 + rng.nextDouble() * 0.12);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: r * 1.25, height: r),
        paint,
      );
    }

    final sparkPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withOpacity(0.22);
    for (int i = 0; i < 22; i++) {
      final x = rng.nextDouble() * size.width;
      final y = size.height * rng.nextDouble();
      final rr = 0.6 + rng.nextDouble() * 1.6;
      canvas.drawCircle(Offset(x, y), rr, sparkPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

class _CloudStartButton extends StatelessWidget {
  final AnimationController shimmerController;
  const _CloudStartButton({required this.shimmerController});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shimmerController,
      builder: (_, __) {
        const double scale = 1.45;
        final double w = 300 * scale;
        final double h = 165 * scale;
        final double star1Size = 22 * scale;
        final double star2Size = 15 * scale;
        final double star3Size = 18 * scale;
        final double star1Top = 22 * scale;
        final double star1Left = 44 * scale;
        final double star2Top = 14 * scale;
        final double star2Right = 40 * scale;
        final double star3Bottom = 24 * scale;
        final double star3Right = 50 * scale;
        final double moonTop = 18 * scale;
        final double moonRight = 62 * scale;
        final double moonSize = 24 * scale;
        final double fontSize = 50 * scale;
        final double letterSpacing = 4 * scale;

        return SizedBox(
          width: w,
          height: h,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              CustomPaint(
                size: Size(w, h),
                painter: _CloudPainter(shimmerValue: shimmerController.value),
              ),
              Positioned(
                top: star1Top,
                left: star1Left,
                child: _GoldStar(size: star1Size),
              ),
              Positioned(
                top: star2Top,
                right: star2Right,
                child: _GoldStar(size: star2Size),
              ),
              Positioned(
                bottom: star3Bottom,
                right: star3Right,
                child: _GoldStar(size: star3Size),
              ),
              Positioned(
                top: moonTop,
                right: moonRight,
                child: Image.asset(
                  'assets/moon.png',
                  width: moonSize,
                  height: moonSize,
                  color: const Color(0xFFFFD700),
                  errorBuilder: (_, __, ___) => const Icon(
                    Icons.nightlight_round,
                    color: Color(0xFFFFD700),
                    size: 20,
                  ),
                ),
              ),
              Text(
                '开始',
                style: TextStyle(
                  color: const Color(0xFF5A2DA0),
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: letterSpacing,
                  shadows: [
                    Shadow(
                      color: Colors.white70,
                      blurRadius: 8 * scale,
                      offset: Offset(0, 2 * scale),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CloudPainter extends CustomPainter {
  final double shimmerValue;
  _CloudPainter({required this.shimmerValue});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final gradientPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFE4CEFF),
          Color(0xFFCCABFF),
          Color(0xFFDDB8FF),
          Color(0xFFBBD4FF),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final path = _buildCloudPath(w, h);

    canvas.drawShadow(path, const Color(0xFFAA88DD), 18, true);
    canvas.drawPath(path, gradientPaint);

    final shimmerPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.38),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
        begin: Alignment(-1.0 + shimmerValue * 2.5, -0.3),
        end: Alignment(-0.2 + shimmerValue * 2.5, 0.3),
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(path, shimmerPaint);

    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white.withOpacity(0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final sparkPaint = Paint()..color = Colors.white.withOpacity(0.7);
    final rng = math.Random(42);
    for (int i = 0; i < 18; i++) {
      final px = rng.nextDouble() * w;
      final py = rng.nextDouble() * h;
      canvas.drawCircle(
        Offset(px, py),
        rng.nextDouble() * 2.2 + 0.5,
        sparkPaint,
      );
    }
  }

  Path _buildCloudPath(double w, double h) {
    final path = Path();
    final cx = w / 2;
    final cy = h * 0.60;

    path.addOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: w * 0.88,
        height: h * 0.60,
      ),
    );
    path.addOval(
      Rect.fromCenter(
        center: Offset(cx - w * 0.22, cy - h * 0.18),
        width: w * 0.36,
        height: h * 0.36,
      ),
    );
    path.addOval(
      Rect.fromCenter(
        center: Offset(cx, cy - h * 0.25),
        width: w * 0.44,
        height: h * 0.42,
      ),
    );
    path.addOval(
      Rect.fromCenter(
        center: Offset(cx + w * 0.22, cy - h * 0.14),
        width: w * 0.34,
        height: h * 0.32,
      ),
    );

    return path;
  }

  @override
  bool shouldRepaint(_CloudPainter old) => old.shimmerValue != shimmerValue;
}

class _GoldStar extends StatelessWidget {
  final double size;
  const _GoldStar({required this.size});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/star.png',
      width: size,
      height: size,
      color: const Color(0xFFFFD700),
      errorBuilder: (_, __, ___) => Icon(
        Icons.star,
        color: const Color(0xFFFFD700),
        size: size,
        shadows: const [Shadow(color: Color(0xFFFFAA00), blurRadius: 6)],
      ),
    );
  }
}

class _AiChoice {
  final String name;
  final String assetPath;
  const _AiChoice(this.name, this.assetPath);
}

class _AiMiniChoiceButton extends StatelessWidget {
  final int choiceIndex;
  final String name;
  final bool isSelected;
  final AnimationController shimmerController;

  const _AiMiniChoiceButton({
    required this.choiceIndex,
    required this.name,
    required this.isSelected,
    required this.shimmerController,
  });

  LinearGradient _gradientForIndex(int index) {
    switch (index) {
      case 0:
        return const LinearGradient(
          colors: [Color(0xFFD0AEFF), Color(0xFFC0EEFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 1:
        return const LinearGradient(
          colors: [Color(0xFFFFB8E8), Color(0xFFD0AEFF), Color(0xFFC0EEFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 2:
        return const LinearGradient(
          colors: [Color(0xFFB3F3FF), Color(0xFFD0AEFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      case 3:
        return const LinearGradient(
          colors: [Color(0xFFFFE1F2), Color(0xFFCFE4FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
      default:
        return const LinearGradient(
          colors: [Color(0xFFEDE0FF), Color(0xFFCFE4FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    const double width = 150;
    const double height = 58;
    const double radius = 30;

    return AnimatedBuilder(
      animation: shimmerController,
      builder: (context, _) {
        return Transform.scale(
          scale: isSelected ? 1.05 : 1.0,
          child: Container(
            width: width,
            height: height,
            decoration: BoxDecoration(
              gradient: _gradientForIndex(choiceIndex),
              borderRadius: BorderRadius.circular(radius),
              border: Border.all(
                color: Colors.white.withOpacity(isSelected ? 0.92 : 0.65),
                width: isSelected ? 2.0 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.purple.withOpacity(isSelected ? 0.18 : 0.10),
                  blurRadius: isSelected ? 18 : 12,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.45),
                  blurRadius: 10,
                  offset: const Offset(-3, -3),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(radius),
                  child: CustomPaint(
                    size: const Size(width, height),
                    painter: _ShimmerOverlayPainter(
                      shimmerValue: shimmerController.value,
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF5A2DA0),
                        shadows: [
                          Shadow(
                            color: Colors.white70,
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (isSelected)
                  const Positioned(
                    right: 16,
                    top: 12,
                    child: _GoldStar(size: 16),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ShimmerOverlayPainter extends CustomPainter {
  final double shimmerValue;
  _ShimmerOverlayPainter({required this.shimmerValue});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..shader = LinearGradient(
        colors: [
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.30),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
        begin: Alignment(-1.5 + shimmerValue * 3, -0.5),
        end: Alignment(-0.5 + shimmerValue * 3, 0.5),
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    final sparkPaint = Paint()..color = Colors.white.withOpacity(0.55);
    final rng = math.Random(7);
    for (int i = 0; i < 12; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.8 + 0.4,
        sparkPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_ShimmerOverlayPainter old) =>
      old.shimmerValue != shimmerValue;
}
