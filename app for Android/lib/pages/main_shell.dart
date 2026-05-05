import 'package:flutter/material.dart';
import 'story_create_page.dart';

class MainShell extends StatefulWidget {
  final Widget home;
  final Widget parentCenter;

  const MainShell({
    super.key,
    required this.home,
    required this.parentCenter,
  });

  static _MainShellState? of(BuildContext context) =>
      context.findAncestorStateOfType<_MainShellState>();

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  bool _lateNightShown = false;
  String _animalAsset = 'assets/xiongmao.png';
  String _animalName = '花花熊猫';

  void switchToTab(int index) {
    setState(() => _selectedIndex = index);
  }

  void setAnimal(String asset, String name) {
    setState(() {
      _animalAsset = asset;
      _animalName = name;
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final hour = DateTime.now().toLocal().hour;
      if (hour >= 22 && !_lateNightShown) {
        _lateNightShown = true;
        _showLateNightDialog();
      }
    });
  }

  void _showLateNightDialog() {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: '',
      barrierColor: Colors.black26,
      transitionDuration: const Duration(milliseconds: 480),
      pageBuilder: (_, __, ___) => const SizedBox.shrink(),
      transitionBuilder: (ctx, anim, _, __) {
        final slide = Tween<Offset>(begin: const Offset(0, -1.2), end: Offset.zero)
            .animate(CurvedAnimation(parent: anim, curve: Curves.elasticOut));
        return SlideTransition(
          position: slide,
          child: Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFEEE0FF), Color(0xFFFFE4F6)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: Colors.white.withOpacity(.8), width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFCCAEFF).withOpacity(.35),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(height: 6),
                        const Text(
                          '🌙 夜深啦～',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF7B5EA7),
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          '时间已经很晚啦！\n记得早点休息呀 💤',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF5D4880),
                            height: 1.6,
                          ),
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () => Navigator.pop(ctx),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFFCDB0FF), Color(0xFFFF9ED4)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFFBB99FF).withOpacity(.4),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Text(
                              '知道啦 🌛',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _handleTap(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0EAFF),
      body: Stack(
        children: [
          // 全屏渐变背景（覆盖导航栏区域）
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
          // 内容区
          Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _selectedIndex,
                  children: [
                    widget.home,
                    _StoryCreateWrapper(
                      animalAsset: _animalAsset,
                      animalName: _animalName,
                      onConfirm: () => setState(() => _selectedIndex = 1),
                    ),
                    widget.parentCenter,
                  ],
                ),
              ),
              _DreamyBottomNavBar(
                selectedIndex: _selectedIndex,
                onTap: _handleTap,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 包装 StoryCreatePage，使动物参数可以动态更新
class _StoryCreateWrapper extends StatefulWidget {
  final String animalAsset;
  final String animalName;
  final VoidCallback onConfirm;
  const _StoryCreateWrapper({
    required this.animalAsset,
    required this.animalName,
    required this.onConfirm,
  });
  @override
  State<_StoryCreateWrapper> createState() => _StoryCreateWrapperState();
}

class _StoryCreateWrapperState extends State<_StoryCreateWrapper> {
  @override
  Widget build(BuildContext context) {
    return StoryCreatePage(
      key: ValueKey('${widget.animalAsset}_${widget.animalName}'),
      onBack: widget.onConfirm,
      animalAsset: widget.animalAsset,
      animalName: widget.animalName,
    );
  }
}

class _DreamyBottomNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTap;
  const _DreamyBottomNavBar({
    required this.selectedIndex,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final barGradient = LinearGradient(
      colors: [
        const Color(0xFFEEE8FF),
        const Color(0xFFD5C7FB),
        const Color(0xBBF7D2F7),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    final selectedGradient = LinearGradient(
      colors: [
        const Color(0xFFFED6E3),
        const Color(0xFFFBB1EC),
        const Color(0xFFFA85B5),
      ],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    );

    const double barHeight = 66;
    const double borderRadius = 28;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      height: barHeight,
      decoration: BoxDecoration(
        gradient: barGradient,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.white.withOpacity(0.35),
            blurRadius: 12,
            spreadRadius: 1,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(color: Colors.white.withOpacity(0.9), width: 1.8),
      ),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _DreamyNavItem(
              isSelected: selectedIndex == 0,
              icon: 'assets/maozhua.png',
              label: '主页',
              selectedGradient: selectedGradient,
              borderRadius: borderRadius,
              onTap: () => onTap(0),
            ),
            _DreamyNavItem(
              isSelected: selectedIndex == 1,
              icon: 'assets/calendar.png',
              label: '日历',
              selectedGradient: selectedGradient,
              borderRadius: borderRadius,
              onTap: () => onTap(1),
            ),
            _DreamyNavItem(
              isSelected: selectedIndex == 2,
              icon: 'assets/user.png',
              label: '我的',
              selectedGradient: selectedGradient,
              borderRadius: borderRadius,
              onTap: () => onTap(2),
            ),
          ],
        ),
    );
  }
}

class _DreamyNavItem extends StatelessWidget {
  final bool isSelected;
  final String icon;
  final String? label;
  final LinearGradient selectedGradient;
  final double borderRadius;
  final VoidCallback onTap;

  const _DreamyNavItem({
    required this.isSelected,
    required this.icon,
    this.label,
    required this.selectedGradient,
    required this.borderRadius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        height: 48,
        margin: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: isSelected
            ? BoxDecoration(
                gradient: selectedGradient,
                borderRadius: BorderRadius.circular(borderRadius - 8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.pinkAccent.withOpacity(0.18),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                  BoxShadow(
                    color: Colors.white.withOpacity(0.30),
                    blurRadius: 8,
                    spreadRadius: 0.5,
                    offset: const Offset(-2, -2),
                  ),
                ],
                border: Border.all(
                  color: Colors.white.withOpacity(0.70),
                  width: 1.1,
                ),
              )
            : null,
        child: InkWell(
          borderRadius: BorderRadius.circular(borderRadius - 8),
          onTap: onTap,
          child: Center(
            child: isSelected
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(icon, width: 26, height: 26),
                      const SizedBox(width: 6),
                      Text(
                        label ?? '',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                          shadows: [
                            Shadow(
                              color: Colors.white54,
                              blurRadius: 3,
                              offset: Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : Image.asset(
                    icon,
                    width: 26,
                    height: 26,
                    color: const Color(0xFF8A5CEE),
                  ),
          ),
        ),
      ),
    );
  }
}
