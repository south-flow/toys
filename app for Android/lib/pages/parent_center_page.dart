import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'history_page.dart';
import 'placeholder_page.dart';

class ParentCenterPage extends StatefulWidget {
  const ParentCenterPage({Key? key}) : super(key: key);

  @override
  State<ParentCenterPage> createState() => _ParentCenterPageState();
}

class _ParentCenterPageState extends State<ParentCenterPage>
    with TickerProviderStateMixin {
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _shimmerController.dispose();
    super.dispose();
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
                      vertical: 16,
                      horizontal: 16,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '家长中心',
                          style: TextStyle(
                            color: Color(0xFF5A2DA0),
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                          ),
                        ),
                        GestureDetector(
                          onTap: () {},
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFFD0AEFF), Color(0xFFAAC4FF)],
                              ),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.7),
                                width: 1.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.purple.withOpacity(0.15),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.settings,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _GlassCard(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFD0AEFF),
                          Color(0xFFAAC4FF),
                          Color(0xFFC0EEFF),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: 24,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [Color(0xFFE8CCFF), Color(0xFFBBD4FF)],
                              ),
                              border: Border.all(
                                color: Colors.white.withOpacity(0.8),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.purple.withOpacity(0.2),
                                  blurRadius: 12,
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/child_avatar.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => const Icon(
                                  Icons.child_care,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  '童心万象用户01',
                                  style: TextStyle(
                                    color: Color(0xFF5A2DA0),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  '大宝',
                                  style: TextStyle(
                                    color: Color(0xFF7B4CBF),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: () {},
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFFFB8E8),
                                    Color(0xFFFFD0F0),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.7),
                                  width: 1,
                                ),
                              ),
                              child: const Text(
                                '+ 添加宝宝',
                                style: TextStyle(
                                  color: Color(0xFFD946A6),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '使用记录',
                        style: TextStyle(
                          color: const Color(0xFF5A2DA0),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  _MenuItemRow(
                    icon: Icons.history,
                    iconColor: const Color(0xFF00BCD4),
                    title: '历史记录',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryPage())),
                  ),
                  _MenuItemRow(
                    icon: Icons.cloud_download,
                    iconColor: const Color(0xFF4CAF50),
                    title: '自动缓存',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '自动缓存', color: Color(0xFF4CAF50)))),
                  ),
                  _MenuItemRow(
                    icon: Icons.download_for_offline,
                    iconColor: const Color(0xFFFF9800),
                    title: '我的下载',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '我的下载', color: Color(0xFFFF9800)))),
                  ),
                  _MenuItemRow(
                    icon: Icons.favorite,
                    iconColor: const Color(0xFFE91E63),
                    title: '我的收藏',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '我的收藏', color: Color(0xFFE91E63)))),
                  ),

                  const SizedBox(height: 24),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '其它',
                        style: TextStyle(
                          color: const Color(0xFF5A2DA0),
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  _MenuItemRow(
                    icon: Icons.headphones,
                    iconColor: const Color(0xFF9C27B0),
                    title: '帮助与反馈',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '帮助与反馈', color: Color(0xFF9C27B0)))),
                  ),
                  _MenuItemRow(
                    icon: Icons.thumb_up,
                    iconColor: const Color(0xFFE91E63),
                    title: '好评鼓励',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '好评鼓励', color: Color(0xFFE91E63)))),
                  ),
                  _MenuItemRow(
                    icon: Icons.privacy_tip,
                    iconColor: const Color(0xFF4CAF50),
                    title: '隐私管理',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '隐私管理', color: Color(0xFF4CAF50)))),
                  ),
                  _MenuItemRow(
                    icon: Icons.school,
                    iconColor: const Color(0xFFFF9800),
                    title: '加入用户大本营',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '加入用户大本营', color: Color(0xFFFF9800)))),
                  ),
                  _MenuItemRow(
                    icon: Icons.share,
                    iconColor: const Color(0xFF00BCD4),
                    title: '分享好友',
                    shimmerController: _shimmerController,
                    onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '分享好友', color: Color(0xFF00BCD4)))),
                  ),

                  const SizedBox(height: 100),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItemRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final AnimationController shimmerController;
  final VoidCallback? onTap;

  const _MenuItemRow({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.shimmerController,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: shimmerController,
      builder: (_, __) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFFE8D8FF).withOpacity(0.6),
                    const Color(0xFFC8DAFF).withOpacity(0.6),
                  ],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.white.withOpacity(0.65),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.purple.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                  BoxShadow(
                    color: Colors.white.withOpacity(0.4),
                    blurRadius: 6,
                    offset: const Offset(-1, -1),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: CustomPaint(
                      size: const Size(double.infinity, 48),
                      painter: _ShimmerOverlayPainter(
                        shimmerValue: shimmerController.value,
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: iconColor.withOpacity(0.2),
                          border: Border.all(
                            color: iconColor.withOpacity(0.5),
                            width: 1.5,
                          ),
                        ),
                        child: Icon(icon, color: iconColor, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Color(0xFF5A2DA0),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right,
                        color: Color(0xFF7B4CBF),
                        size: 20,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _GlassCard extends StatelessWidget {
  final Widget child;
  final LinearGradient gradient;
  final double borderRadius;
  final EdgeInsets padding;

  const _GlassCard({
    required this.child,
    required this.gradient,
    this.borderRadius = 24,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: Colors.white.withOpacity(0.75), width: 1.5),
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
    final bubbles = [
      [0.08, 0.72, 80.0, 0xFFE8D8FF],
      [0.85, 0.82, 60.0, 0xFFF5D6F8],
      [0.55, 0.88, 100.0, 0xFFDCEEFF],
      [0.20, 0.92, 50.0, 0xFFFFE0F5],
      [0.70, 0.70, 40.0, 0xFFE8D8FF],
      [0.40, 0.78, 70.0, 0xFFD8F0FF],
    ];
    for (final b in bubbles) {
      paint.color = Color((b[3] as double).toInt()).withOpacity(0.45);
      canvas.drawCircle(
        Offset(size.width * (b[0] as double), size.height * (b[1] as double)),
        b[2] as double,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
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
          Colors.white.withOpacity(0.25),
          Colors.white.withOpacity(0.0),
        ],
        stops: const [0.0, 0.5, 1.0],
        begin: Alignment(-1.5 + shimmerValue * 3, -0.5),
        end: Alignment(-0.5 + shimmerValue * 3, 0.5),
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    final sparkPaint = Paint()..color = Colors.white.withOpacity(0.4);
    final rng = math.Random(7);
    for (int i = 0; i < 8; i++) {
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.5 + 0.3,
        sparkPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_ShimmerOverlayPainter old) =>
      old.shimmerValue != shimmerValue;
}
