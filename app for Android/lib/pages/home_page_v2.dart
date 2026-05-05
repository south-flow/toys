import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'placeholder_page.dart';
import 'history_page.dart';
import 'story_create_page.dart';
import 'parent_center_page.dart';
import 'home_page.dart';

// ─── Animated shimmer button ─────────────────────────────────────────────────
class _ShimButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final BorderRadius radius;
  const _ShimButton({required this.child, required this.onTap, required this.radius});
  @override
  State<_ShimButton> createState() => _ShimButtonState();
}

class _ShimButtonState extends State<_ShimButton> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
        ..repeat();
  late final Animation<double> _anim = Tween<double>(begin: -1.4, end: 2.4).animate(
    CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
  );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Stack(fit: StackFit.passthrough, children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: widget.radius,
              child: AnimatedBuilder(
                animation: _anim,
                builder: (_, __) {
                  final x = _anim.value;
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment(x - 1.2, 0),
                        end: Alignment(x + 1.2, 0),
                        colors: const [
                          Color(0x00FFFFFF),
                          Color(0x00FFFFFF),
                          Color(0x30FFFFFF),
                          Color(0x00FFFFFF),
                          Color(0x00FFFFFF),
                        ],
                        stops: const [0.0, 0.3, 0.5, 0.7, 1.0],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
// ─────────────────────────────────────────────────────────────────────────────

class HomePageV2 extends StatefulWidget {
  final String username;
  const HomePageV2({super.key, this.username = 'Sarah Hessy'});
  @override
  State<HomePageV2> createState() => _HomePageState();
}

class _HomePageState extends State<HomePageV2> {
  int _tabIndex = 0;

  int _selectedAnimal = 0; // 0=dog, 1=cat
  int _selectedType = 0; // 0=古代, 1=奥特曼
  bool _lateNightShown = false;
  String _ageGenderLabel = '7岁+/男';

  String _greeting() {
    final h = DateTime.now().toLocal().hour;
    if (h >= 5 && h < 12) return 'Good morning,';
    if (h >= 12 && h < 18) return 'Good afternoon,';
    return 'Good night,';
  }

  @override
  void initState() {
    super.initState();
    StoryHistory.instance.loadForUser(widget.username);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final h = DateTime.now().toLocal().hour;
      if ((h >= 22 || h < 5) && !_lateNightShown) {
        _lateNightShown = true;
        _showLateNightDialog();
      }
    });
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
              required VoidCallback onTap,
            }) {
              return InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(22),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: selected
                        ? const LinearGradient(colors: [Color(0xFFFED6E3), Color(0xFFD0AEFF)], begin: Alignment.topLeft, end: Alignment.bottomRight)
                        : const LinearGradient(colors: [Color(0xFFEDE0FF), Color(0xFFCFE4FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white.withOpacity(selected ? 0.9 : 0.6), width: selected ? 1.8 : 1.2),
                    boxShadow: [BoxShadow(color: Colors.purple.withOpacity(selected ? 0.16 : 0.10), blurRadius: selected ? 14 : 10, offset: const Offset(0, 8))],
                  ),
                  child: Text(text, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: selected ? const Color(0xFF5A2DA0) : const Color(0xFF7B4CBF))),
                ),
              );
            }

            return Dialog(
              backgroundColor: Colors.transparent,
              child: Center(
                child: Container(
                  width: 360,
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFD7C8FF), Color(0xFFCFE4FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white.withOpacity(0.80), width: 1.6),
                    boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.18), blurRadius: 26, offset: const Offset(0, 18))],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const Icon(Icons.child_care_rounded, color: Color(0xFF5A2DA0), size: 20),
                        const SizedBox(width: 8),
                        const Text('选择孩子信息', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF5A2DA0))),
                        const Spacer(),
                        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Color(0xFF7B4CBF))),
                      ]),
                      const SizedBox(height: 14),
                      const Text('年龄段', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF7B4CBF))),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: choiceCard(selected: tempAge == '2-6岁', text: '2-6岁', onTap: () => setS(() => tempAge = '2-6岁'))),
                        const SizedBox(width: 10),
                        Expanded(child: choiceCard(selected: tempAge == '7岁+', text: '7岁+', onTap: () => setS(() => tempAge = '7岁+'))),
                      ]),
                      const SizedBox(height: 14),
                      const Text('性别', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF7B4CBF))),
                      const SizedBox(height: 10),
                      Row(children: [
                        Expanded(child: choiceCard(selected: tempGender == '男', text: '男', onTap: () => setS(() => tempGender = '男'))),
                        const SizedBox(width: 10),
                        Expanded(child: choiceCard(selected: tempGender == '女', text: '女', onTap: () => setS(() => tempGender = '女'))),
                      ]),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            gradient: const LinearGradient(colors: [Color(0xFFFED6E3), Color(0xFFD0AEFF), Color(0xFFCFE4FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
                            border: Border.all(color: Colors.white.withOpacity(0.85), width: 1.6),
                            boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.20), blurRadius: 18, offset: const Offset(0, 10))],
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(22),
                            onTap: () => Navigator.pop(context, {'age': tempAge, 'gender': tempGender}),
                            child: const Center(child: Text('确定', style: TextStyle(color: Color(0xFF5A2DA0), fontSize: 18, fontWeight: FontWeight.w900))),
                          ),
                        ),
                      ),
                    ],
                  ),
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
      // 切换回低年龄段界面，替换当前页面
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomePage()),
      );
    }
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
        final slide =
            Tween<Offset>(begin: const Offset(0, -1.2), end: Offset.zero)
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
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
                            offset: const Offset(0, 8)),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(left: 4, top: 4, child: Text('🌙', style: TextStyle(fontSize: 16))),
                        Positioned(right: 8, top: 2, child: Text('⭐', style: TextStyle(fontSize: 13))),
                        Positioned(left: 24, bottom: 4, child: Text('✨', style: TextStyle(fontSize: 12))),
                        Positioned(right: 18, bottom: 6, child: Text('💗', style: TextStyle(fontSize: 12))),
                        Positioned(right: 44, top: 6, child: Text('🌟', style: TextStyle(fontSize: 11))),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 6),
                            Text('🌙 夜深啦～',
                                style: GoogleFonts.pacifico(
                                    fontSize: 22, color: const Color(0xFF7B5EA7), letterSpacing: 1.2)),
                            const SizedBox(height: 10),
                            Text(
                              '时间已经很晚啦！\n记得早点休息呀 💤',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.nunito(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF5D4880),
                                  height: 1.6),
                            ),
                            const SizedBox(height: 16),
                            GestureDetector(
                              onTap: () => Navigator.pop(ctx),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                      colors: [Color(0xFFCDB0FF), Color(0xFFFF9ED4)]),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                        color: const Color(0xFFBB99FF).withOpacity(.4),
                                        blurRadius: 10,
                                        offset: const Offset(0, 4))
                                  ],
                                ),
                                child: Text('知道啦 🌛',
                                    style: GoogleFonts.pacifico(color: Colors.white, fontSize: 14)),
                              ),
                            ),
                            const SizedBox(height: 4),
                          ],
                        ),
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

  String _asset(String f) => 'assets/$f';

  Widget _img(String f, {double? h}) => Image.asset(
        _asset(f),
        height: h,
        fit: BoxFit.contain,
        errorBuilder: (_, __, ___) =>
            Center(child: Text('🖼️', style: TextStyle(fontSize: h == null ? 40 : h * .45))),
      );

  void _go(String title, Color color) {
    Navigator.push(
        context, MaterialPageRoute(builder: (_) => PlaceholderPage(title: title, color: color)));
  }

  Widget _shim(Widget child, {required VoidCallback onTap, BorderRadius? radius}) {
    return _ShimButton(onTap: onTap, radius: radius ?? BorderRadius.circular(28), child: child);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F1FF),
      body: IndexedStack(
        index: _tabIndex,
        children: [
          Stack(children: [
            _bg(),
            _ambientLayer(),
            _decor(),
            _decorDense(),
            _decorColorful(),
            SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 9, 20, 118),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _header(),
                  const SizedBox(height: 16),
                  _banner(),
                  const SizedBox(height: 16),
                  _animals(),
                  const SizedBox(height: 22),
                  _typeTitle(),
                  const SizedBox(height: 13),
                  _typeGrid(),
                ]),
              ),
            ),
          ]),
          StoryCreatePage(
            onBack: () => setState(() => _tabIndex = 1),
            animalAsset: _selectedAnimal == 0 ? 'assets/dog.png' : 'assets/cat.png',
            animalName: _selectedAnimal == 0 ? '小豆豆' : '小咪咪',
            storyType: _selectedType == 0 ? '古代' : '奥特曼',
          ),
          const ParentCenterPage(),
        ],
      ),
      bottomNavigationBar: _bottomNav(),
    );
  }

  Widget _bg() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFFF7F1FF), Color(0xFFFFF7FC), Colors.white], begin: Alignment.topLeft, end: Alignment.bottomRight),
        ),
      );

  Widget _ambientLayer() => IgnorePointer(
        child: Stack(children: [
          Positioned(top: -80, left: -60, child: Container(width: 240, height: 240, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0x26FFFFFF), Color(0x00FFFFFF)])))),
          Positioned(top: 120, right: -90, child: Container(width: 260, height: 260, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0x20F8B8DE), Color(0x00FFFFFF)])))),
          Positioned(bottom: 80, left: -100, child: Container(width: 280, height: 280, decoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0x18BFC9FF), Color(0x00FFFFFF)])))),
        ]),
      );

  Widget _statusBar() => Row(children: [
        Text('9:41', style: GoogleFonts.nunito(fontSize: 15, fontWeight: FontWeight.w900, color: const Color(0xFF6D657B))),
        const Spacer(),
        Icon(Icons.signal_cellular_alt_rounded, size: 14, color: Colors.grey.shade400),
        const SizedBox(width: 6),
        Icon(Icons.wifi_rounded, size: 14, color: Colors.grey.shade400),
        const SizedBox(width: 6),
        Icon(Icons.battery_6_bar_rounded, size: 14, color: Colors.grey.shade400),
      ]);

  Widget _decor() {
    Widget e(String emo, double s, double l, double t, double o) => Positioned(left: l, top: t, child: Opacity(opacity: o, child: Text(emo, style: TextStyle(fontSize: s))));
    return Stack(children: [
      e('✨', 20, 16, 90, .5), e('💗', 16, 312, 98, .34), e('⭐', 14, 70, 136, .30), e('🐾', 18, 6, 174, .36),
      e('🐾', 18, 324, 208, .36), e('✨', 16, 286, 244, .34), e('⭐', 14, 22, 274, .30), e('💗', 15, 304, 310, .32),
      e('🐾', 18, 12, 348, .35), e('✨', 15, 162, 384, .34), e('⭐', 14, 296, 418, .30), e('🐾', 18, 330, 454, .35),
      e('💗', 14, 22, 486, .30), e('✨', 15, 250, 522, .34), e('⭐', 14, 90, 554, .30), e('🐾', 19, 4, 588, .34),
      e('💗', 16, 304, 622, .33), e('✨', 15, 44, 654, .34), e('⭐', 14, 270, 686, .30), e('🐾', 18, 336, 720, .35),
      e('💗', 14, 108, 754, .30), e('✨', 16, 14, 788, .34), e('⭐', 14, 300, 824, .29), e('🐾', 18, 38, 858, .35),
      e('✨', 14, 168, 228, .24), e('💗', 13, 134, 292, .22), e('⭐', 13, 186, 356, .22),
      e('✨', 14, 168, 424, .24), e('💗', 13, 134, 488, .22), e('⭐', 13, 186, 552, .22),
      e('✨', 14, 168, 620, .24), e('💗', 13, 134, 684, .22), e('⭐', 13, 186, 748, .22),
    ]);
  }

  Widget _decorDense() {
    Widget e(String emo, double s, double l, double t, double o) =>
        Positioned(left: l, top: t, child: Opacity(opacity: o, child: Text(emo, style: TextStyle(fontSize: s))));
    return Stack(children: [
      e('🐾', 16, 326, 1168, .34), e('💗', 14, 18, 1210, .30), e('✨', 15, 138, 1250, .33), e('⭐', 14, 286, 1298, .30),
      e('🐾', 18, 34, 1340, .35), e('💗', 14, 314, 1382, .30), e('✨', 15, 58, 1428, .34), e('⭐', 13, 258, 1470, .29),
      e('🐾', 18, 12, 1512, .34), e('💗', 15, 332, 1556, .30), e('✨', 15, 212, 1602, .33), e('⭐', 14, 82, 1642, .30),
      e('🐾', 18, 306, 1686, .34), e('💗', 14, 28, 1728, .30), e('✨', 15, 146, 1772, .33), e('⭐', 13, 280, 1810, .29),
      e('🐾', 17, 40, 1852, .34), e('💗', 14, 320, 1894, .30), e('⭐', 13, 108, 1930, .28), e('✨', 14, 238, 1968, .30),
      e('🐾', 17, 8, 1018, .30), e('✨', 14, 292, 1050, .28), e('💗', 14, 76, 1090, .28), e('⭐', 13, 336, 1128, .26),
      e('🐾', 17, 14, 1998, .30), e('✨', 14, 302, 2034, .28), e('💗', 14, 90, 2072, .27), e('⭐', 13, 18, 2106, .25),
      e('🐾', 16, 332, 2140, .30), e('✨', 14, 148, 2178, .27), e('💗', 14, 34, 2214, .27), e('⭐', 13, 280, 2250, .25),
    ]);
  }

  Widget _decorColorful() {
    Widget n(IconData icon, double s, double l, double t, Color c, double o) =>
        Positioned(left: l, top: t, child: Opacity(opacity: o, child: Icon(icon, size: s, color: c)));
    return IgnorePointer(
      child: Stack(children: [
        n(Icons.auto_awesome_rounded, 12, 160, 210, const Color(0xFFFFCF73), .42),
        n(Icons.favorite_rounded, 10, 148, 294, const Color(0xFFF69CC4), .38),
        n(Icons.pets_rounded, 11, 178, 372, const Color(0xFF98C4FF), .40),
        n(Icons.star_rounded, 10, 150, 452, const Color(0xFFFFE39A), .36),
        n(Icons.auto_awesome_rounded, 12, 184, 530, const Color(0xFFFFCF73), .40),
        n(Icons.favorite_rounded, 10, 150, 608, const Color(0xFFF69CC4), .36),
        n(Icons.pets_rounded, 11, 178, 686, const Color(0xFF98C4FF), .38),
        n(Icons.star_rounded, 10, 150, 764, const Color(0xFFFFE39A), .35),
        n(Icons.auto_awesome_rounded, 12, 184, 842, const Color(0xFFFFCF73), .40),
        n(Icons.favorite_rounded, 10, 148, 930, const Color(0xFFF69CC4), .36),
        n(Icons.pets_rounded, 11, 178, 1012, const Color(0xFF98C4FF), .38),
        n(Icons.star_rounded, 10, 152, 1090, const Color(0xFFFFE39A), .34),
        n(Icons.auto_awesome_rounded, 11, 6, 960, const Color(0xFFFFCC72), .42),
        n(Icons.favorite_rounded, 10, 336, 1014, const Color(0xFFF49EC7), .40),
        n(Icons.pets_rounded, 11, 6, 1148, const Color(0xFF99C5FF), .42),
        n(Icons.star_rounded, 10, 334, 1206, const Color(0xFFFFDF95), .38),
        n(Icons.auto_awesome_rounded, 11, 8, 1290, const Color(0xFFFFCC72), .42),
        n(Icons.favorite_rounded, 10, 334, 1348, const Color(0xFFF49EC7), .40),
        n(Icons.pets_rounded, 11, 8, 1432, const Color(0xFF99C5FF), .42),
        n(Icons.star_rounded, 10, 336, 1488, const Color(0xFFFFDF95), .38),
        n(Icons.auto_awesome_rounded, 11, 8, 1570, const Color(0xFFFFCC72), .42),
        n(Icons.favorite_rounded, 10, 334, 1628, const Color(0xFFF49EC7), .40),
        n(Icons.auto_awesome_rounded, 10, 78, 260, const Color(0xFFFFCC72), .30),
        n(Icons.favorite_rounded, 9, 256, 330, const Color(0xFFF69CC4), .28),
        n(Icons.star_rounded, 9, 78, 400, const Color(0xFFFFE39A), .28),
        n(Icons.pets_rounded, 10, 256, 470, const Color(0xFF98C4FF), .30),
        n(Icons.auto_awesome_rounded, 10, 78, 540, const Color(0xFFFFCF73), .28),
        n(Icons.favorite_rounded, 9, 256, 610, const Color(0xFFF69CC4), .28),
        n(Icons.star_rounded, 9, 78, 680, const Color(0xFFFFE39A), .26),
        n(Icons.pets_rounded, 10, 256, 750, const Color(0xFF98C4FF), .28),
        n(Icons.auto_awesome_rounded, 10, 78, 820, const Color(0xFFFFCF73), .28),
        n(Icons.favorite_rounded, 9, 256, 890, const Color(0xFFF69CC4), .26),
        n(Icons.star_rounded, 9, 78, 960, const Color(0xFFFFE39A), .26),
        n(Icons.pets_rounded, 10, 256, 1030, const Color(0xFF98C4FF), .28),
      ]),
    );
  }

  Widget _header() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: SizedBox(
              height: 58,
              child: GestureDetector(
                onTap: _showAgeGenderDialog,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE8D8FF), Color(0xFFC8DAFF)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white.withOpacity(0.75), width: 1.5),
                    boxShadow: [
                      BoxShadow(color: Colors.purple.withOpacity(0.12), blurRadius: 16, offset: const Offset(0, 6)),
                      BoxShadow(color: Colors.white.withOpacity(0.55), blurRadius: 8, offset: const Offset(-2, -2)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [Color(0xFFD4AAFF), Color(0xFFAAC4FF)]),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.18), blurRadius: 8)],
                        ),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/child_avatar.png',
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(Icons.child_care, color: Colors.white, size: 22),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('修改年龄性别', style: TextStyle(fontSize: 11, color: Color(0xFF5A2DA0), fontWeight: FontWeight.w600)),
                          Text(_ageGenderLabel, style: const TextStyle(fontSize: 10, color: Color(0xFF7B4CBF))),
                        ],
                      ),
                      const Spacer(),
                      const Icon(Icons.chevron_right, color: Color(0xFF7B4CBF), size: 16),
                    ],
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
              style: GoogleFonts.nunito(
                fontSize: 13,
                color: const Color(0xFF6B56A5),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SizedBox(
              height: 58,
              child: _shim(
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFE8D8FF), Color(0xFFC8DAFF)],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: Colors.white.withOpacity(0.75), width: 1.5),
                    boxShadow: [
                      BoxShadow(color: Colors.purple.withOpacity(0.12), blurRadius: 16, offset: const Offset(0, 6)),
                      BoxShadow(color: Colors.white.withOpacity(0.55), blurRadius: 8, offset: const Offset(-2, -2)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(colors: [Color(0xFFD4AAFF), Color(0xFFAAC4FF)]),
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.18), blurRadius: 8)],
                        ),
                        child: const Icon(Icons.search_rounded, color: Colors.white, size: 18),
                      ),
                      const SizedBox(width: 8),
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('查看历史记录', style: TextStyle(fontSize: 11, color: Color(0xFF5A2DA0), fontWeight: FontWeight.w600)),
                          Text('拍摄/故事', style: TextStyle(fontSize: 10, color: Color(0xFF7B4CBF))),
                        ],
                      ),
                      const Spacer(),
                      const Icon(Icons.chevron_right, color: Color(0xFF7B4CBF), size: 16),
                    ],
                  ),
                ),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryPage())),
              ),
            ),
          ),
        ],
      );

  Widget _banner() => Stack(children: [
        _shim(
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(18, 19, 18, 17),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFDCD0FF), Color(0xFFBCA8FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withOpacity(.62), width: 2),
              boxShadow: [BoxShadow(color: const Color(0xFF9A7DFF).withOpacity(.34), blurRadius: 24, offset: const Offset(0, 12))],
            ),
            child: Stack(alignment: Alignment.center, children: [
              Positioned(left: 8, top: 2, child: Text('⭐', style: TextStyle(fontSize: 22, color: Colors.yellow.shade100))),
              Positioned(right: 58, top: 12, child: Text('✨', style: TextStyle(fontSize: 15, color: Colors.white.withOpacity(.88)))),
              Positioned(left: 46, bottom: 14, child: Text('✨', style: TextStyle(fontSize: 17, color: Colors.white.withOpacity(.92)))),
              Positioned(right: 10, bottom: 6, child: Text('💫', style: TextStyle(fontSize: 17, color: Colors.white.withOpacity(.92)))),
              Positioned(left: 128, top: 18, child: Text('⭐', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(.86)))),
              Positioned(right: 132, bottom: 22, child: Text('✨', style: TextStyle(fontSize: 13, color: Colors.white.withOpacity(.86)))),
              Positioned(left: 88, top: 52, child: Text('💗', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(.78)))),
              Positioned(right: 92, top: 46, child: Text('⭐', style: TextStyle(fontSize: 11, color: Colors.white.withOpacity(.76)))),
              Positioned(left: 206, bottom: 18, child: Text('✨', style: TextStyle(fontSize: 12, color: Colors.white.withOpacity(.78)))),
              Center(
                child: SizedBox(width: 260, height: 96, child: CustomPaint(painter: _CornerFramePainter())),
              ),
              Center(
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.center, children: [
                  GestureDetector(
                    onTap: () {
                      setState(() => _tabIndex = 1);
                    },
                    child: Text('✨ 童心万象 💗', textAlign: TextAlign.center, style: GoogleFonts.pacifico(fontSize: 30, color: Colors.white, letterSpacing: 1.5, shadows: [Shadow(color: const Color(0xFF8EA7FF).withOpacity(.54), blurRadius: 11, offset: const Offset(0, 2)), Shadow(color: const Color(0xFFE8D9FF).withOpacity(.32), blurRadius: 16, offset: const Offset(0, 0))])),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      setState(() => _tabIndex = 1);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withOpacity(.28), borderRadius: BorderRadius.circular(14), border: Border.all(color: Colors.white.withOpacity(.5), width: 1)),
                      child: Text('探索无限故事世界', textAlign: TextAlign.center, style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
          onTap: () {},
          radius: BorderRadius.circular(28),
        ),
        Positioned(
          right: -2,
          top: -10,
          child: Transform.rotate(
            angle: .08,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFBFC9FF), Color(0xFF9AA7FF)]),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [BoxShadow(color: const Color(0xFF8F9BFF).withOpacity(.35), blurRadius: 8, offset: const Offset(0, 3))],
              ),
              child: Text('故事天地', textAlign: TextAlign.center, style: GoogleFonts.nunito(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w900, height: 1.2)),
            ),
          ),
        ),
      ]);

  Widget _animals() => Row(children: [Expanded(child: _animalCard('dog.png', 0)), const SizedBox(width: 14), Expanded(child: _animalCard('cat.png', 1))]);

  Widget _animalCard(String file, int idx) {
    final selected = _selectedAnimal == idx;
    final isSelected = selected;
    return _shim(
      GestureDetector(
        onTap: () => setState(() => _selectedAnimal = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeInOut,
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(colors: [Color(0xFFFFF4E5), Color(0xFFFFE4C4)])
                : const LinearGradient(colors: [Color(0xFFEDE3FF), Color(0xFFDACCFF)]),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected ? const Color(0xFFFFCE9A) : Colors.white,
              width: isSelected ? 2.2 : 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected ? const Color(0xFFFFAA6E).withOpacity(.32) : const Color(0xFFB69DFF).withOpacity(.28),
                blurRadius: 20,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Column(children: [
            Container(
              height: 122,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFFFFF8F0).withOpacity(.9) : Colors.white.withOpacity(.68),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(.8), width: 1),
              ),
              child: Center(child: _img(file, h: 108)),
            ),
            const SizedBox(height: 8),
            Text(
              isSelected ? '已选择 ✓' : '点击选择',
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.w700,
                color: isSelected ? const Color(0xFFFF9B4E) : Colors.grey.shade700,
              ),
            ),
          ]),
        ),
      ),
      onTap: () {},
      radius: BorderRadius.circular(24),
    );
  }

  Widget _typeTitle() => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFFFB6D9), Color(0xFFFF8EC4)]),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: const Color(0xFFFF8EC4).withOpacity(.35), blurRadius: 10, offset: const Offset(0, 4))],
          ),
          child: Text('故事类型', style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18)),
        ),
        GestureDetector(
          onTap: () => _go('更多故事类型', const Color(0xFF9E85FF)),
          child: Text('See more >', style: GoogleFonts.nunito(color: const Color(0xFF9E85FF), fontWeight: FontWeight.w700)),
        ),
      ]);

  Widget _typeGrid() => Row(children: [Expanded(child: _typeCard('古代', '古代.png', 0)), const SizedBox(width: 14), Expanded(child: _typeCard('奥特曼', 'ultraman.png', 1))]);

  Widget _typeCard(String title, String file, int idx) {
    final selected = _selectedType == idx;
    final isWarm = idx == 0;
    return _shim(
      GestureDetector(
        onTap: () => setState(() => _selectedType = idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: selected ? (isWarm ? const Color(0xFFFFF0DC) : const Color(0xFFDCEFFF)) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? (isWarm ? const Color(0xFFFFAA6E) : const Color(0xFF5B9BFF)) : const Color(0xFFD3E5FF),
              width: selected ? 2.4 : 2,
            ),
            boxShadow: [
              BoxShadow(
                color: selected ? (isWarm ? const Color(0xFFFFAA6E).withOpacity(.28) : const Color(0xFF5B9BFF).withOpacity(.28)) : Colors.black.withOpacity(.08),
                blurRadius: selected ? 20 : 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(children: [
            Container(
              height: 150,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: selected
                      ? (isWarm ? [const Color(0xFFFFEDD0), const Color(0xFFFFF8EE)] : [const Color(0xFFD0E8FF), const Color(0xFFEEF5FF)])
                      : (isWarm ? [const Color(0xFFFFF4E5), Colors.white] : [const Color(0xFFEFF6FF), Colors.white]),
                ),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
              ),
              child: Center(child: _img(file, h: 122)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                selected ? '$title ✓' : title,
                style: GoogleFonts.nunito(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                  color: selected ? (isWarm ? const Color(0xFFFF8C3A) : const Color(0xFF3A7FE0)) : Colors.black,
                ),
              ),
            ),
          ]),
        ),
      ),
      onTap: () {},
      radius: BorderRadius.circular(24),
    );
  }

  Widget _bottomNav() => Container(
        padding: const EdgeInsets.fromLTRB(18, 9, 18, 20),
        decoration: const BoxDecoration(color: Colors.transparent),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFFFFF4FB), Color(0xFFF5EEFF)]),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: const Color(0xFFE7D9FF), width: 1.4),
            boxShadow: [BoxShadow(color: const Color(0xFFEADFFF).withOpacity(.7), blurRadius: 12, offset: const Offset(0, -2))],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _nav(Icons.home_rounded, 'Home', 0),
            _nav(Icons.calendar_month_rounded, '日历', 1),
            _nav(Icons.person_rounded, '我的', 2),
          ]),
        ),
      );

  Widget _nav(IconData icon, String label, int idx) {
    final active = _tabIndex == idx;
    return GestureDetector(
      onTap: () {
        setState(() => _tabIndex = idx);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        decoration: active
            ? BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFFFFB6D9), Color(0xFFFF8EC4)]),
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(color: const Color(0xFFFF9CCB).withOpacity(.36), blurRadius: 11, offset: const Offset(0, 5)),
                  BoxShadow(color: Colors.white.withOpacity(.8), blurRadius: 4, offset: const Offset(0, -2)),
                ],
              )
            : null,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: active ? Colors.white : Colors.grey.shade500, size: 22),
          if (active) ...[const SizedBox(width: 6), Text(label, style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13))],
        ]),
      ),
    );
  }
}

// ─── Corner frame painter ────────────────────────────────────────────────────
class _CornerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFADD4FF).withOpacity(.82)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    const arm = 28.0;
    const r = 10.0;
    final w = size.width;
    final h = size.height;

    void corner(double cx, double cy, double startAngle) {
      final rect = Rect.fromCenter(center: Offset(cx, cy), width: r * 2, height: r * 2);
      canvas.drawArc(rect, startAngle, 3.14159 / 2, false, paint);
      final dx = cx < w / 2 ? 1 : -1;
      final dy = cy < h / 2 ? 1 : -1;
      canvas.drawLine(Offset(cx + dx * r, cy - dy * r + dy * r), Offset(cx + dx * r, cy + dy * arm), paint);
      canvas.drawLine(Offset(cx - dx * r + dx * r, cy + dy * r), Offset(cx + dx * arm, cy + dy * r), paint);
    }

    corner(r, r, 3.14159);          // top-left
    corner(w - r, r, -3.14159 / 2); // top-right
    corner(r, h - r, 3.14159 / 2);  // bottom-left
    corner(w - r, h - r, 0);        // bottom-right
  }

  @override
  bool shouldRepaint(_CornerFramePainter oldDelegate) => false;
}