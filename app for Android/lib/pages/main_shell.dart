import 'package:flutter/material.dart';
import 'story_create_page.dart';
import '../theme.dart';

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

class _MainShellState extends State<MainShell> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  bool _lateNightShown = false;
  String _animalAsset = 'assets/xiongmao.png';
  String _animalName = '花花熊猫';

  late AnimationController _navController;
  late Animation<double> _navAnimation;

  void switchToTab(int index) {
    setState(() => _selectedIndex = index);
    _navController.forward(from: 0);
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
    _navController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _navAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _navController,
      curve: Curves.easeOutCubic,
    ));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final hour = DateTime.now().toLocal().hour;
      if (hour >= 22 && !_lateNightShown) {
        _lateNightShown = true;
        _showLateNightDialog();
      }
    });
  }

  @override
  void dispose() {
    _navController.dispose();
    super.dispose();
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
              color: Colors.white,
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
                Text(
                  '夜深了',
                  style: kHeadingMedium,
                ),
                const SizedBox(height: 8),
                Text(
                  '时间已经很晚了，\n记得早点休息哦~',
                  textAlign: TextAlign.center,
                  style: kBodyMedium.copyWith(
                    color: kTextSecondary,
                    height: 1.6,
                  ),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: kRadiusMedium,
                      ),
                    ),
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text(
                      '知道了',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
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
  }

  void _handleTap(int index) {
    setState(() => _selectedIndex = index);
    _navController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: IndexedStack(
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
                _NavItem(
                  isSelected: _selectedIndex == 0,
                  icon: Icons.home_rounded,
                  selectedIcon: Icons.home_rounded,
                  label: '主页',
                  emoji: '🏠',
                  onTap: () => _handleTap(0),
                  animation: _navAnimation,
                ),
                _NavItem(
                  isSelected: _selectedIndex == 1,
                  icon: Icons.auto_stories_rounded,
                  selectedIcon: Icons.auto_stories_rounded,
                  label: '故事',
                  emoji: '📖',
                  onTap: () => _handleTap(1),
                  animation: _navAnimation,
                ),
                _NavItem(
                  isSelected: _selectedIndex == 2,
                  icon: Icons.person_rounded,
                  selectedIcon: Icons.person_rounded,
                  label: '我的',
                  emoji: '👤',
                  onTap: () => _handleTap(2),
                  animation: _navAnimation,
                ),
              ],
            ),
          ),
        ),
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

class _NavItem extends StatelessWidget {
  final bool isSelected;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String emoji;
  final VoidCallback onTap;
  final Animation<double> animation;

  const _NavItem({
    required this.isSelected,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.emoji,
    required this.onTap,
    required this.animation,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          gradient: isSelected ? kPrimaryGradient : null,
          color: isSelected ? null : Colors.transparent,
          borderRadius: kRadiusLarge,
          boxShadow: isSelected ? kShadowSmall : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: isSelected
                  ? Text(
                      emoji,
                      key: ValueKey('$emoji-selected'),
                      style: const TextStyle(fontSize: 20),
                    )
                  : Icon(
                      icon,
                      key: ValueKey('$icon-unselected'),
                      size: 22,
                      color: kTextSecondary,
                    ),
            ),
            if (isSelected) ...[
              const SizedBox(width: 8),
              AnimatedOpacity(
                opacity: isSelected ? 1.0 : 0.0,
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
}
