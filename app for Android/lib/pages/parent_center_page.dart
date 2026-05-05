import 'package:flutter/material.dart';
import 'history_page.dart';
import 'placeholder_page.dart';
import '../theme.dart';

class ParentCenterPage extends StatefulWidget {
  const ParentCenterPage({Key? key}) : super(key: key);

  @override
  State<ParentCenterPage> createState() => _ParentCenterPageState();
}

class _ParentCenterPageState extends State<ParentCenterPage> with SingleTickerProviderStateMixin {
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _fadeController.forward();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 顶部栏
                _buildTopBar(),
                const SizedBox(height: 24),

                // 用户卡片
                _buildUserCard(),
                const SizedBox(height: 28),

                // 使用记录
                _buildSectionHeader('使用记录', '📚'),
                const SizedBox(height: 12),
                _MenuItemRow(
                  icon: Icons.history_rounded,
                  emoji: '📖',
                  title: '历史记录',
                  subtitle: '查看精彩故事',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryPage())),
                ),
                _MenuItemRow(
                  icon: Icons.cloud_download_outlined,
                  emoji: '☁️',
                  title: '自动缓存',
                  subtitle: '智能缓存故事',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '自动缓存'))),
                ),
                _MenuItemRow(
                  icon: Icons.download_for_offline_outlined,
                  emoji: '📥',
                  title: '我的下载',
                  subtitle: '离线故事库',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '我的下载'))),
                ),
                _MenuItemRow(
                  icon: Icons.favorite_border_rounded,
                  emoji: '❤️',
                  title: '我的收藏',
                  subtitle: '精选故事集',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '我的收藏'))),
                ),

                const SizedBox(height: 24),

                // 其它
                _buildSectionHeader('其它', '⚙️'),
                const SizedBox(height: 12),
                _MenuItemRow(
                  icon: Icons.headphones_rounded,
                  emoji: '🎧',
                  title: '帮助与反馈',
                  subtitle: '我们随时为您服务',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '帮助与反馈'))),
                ),
                _MenuItemRow(
                  icon: Icons.thumb_up_outlined,
                  emoji: '👍',
                  title: '好评鼓励',
                  subtitle: '给我们一个好评',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '好评鼓励'))),
                ),
                _MenuItemRow(
                  icon: Icons.privacy_tip_outlined,
                  emoji: '🔒',
                  title: '隐私管理',
                  subtitle: '保护您的隐私',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '隐私管理'))),
                ),
                _MenuItemRow(
                  icon: Icons.school_outlined,
                  emoji: '🎓',
                  title: '加入用户大本营',
                  subtitle: '与其他家长交流',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '加入用户大本营'))),
                ),
                _MenuItemRow(
                  icon: Icons.share_outlined,
                  emoji: '📤',
                  title: '分享好友',
                  subtitle: '邀请朋友一起玩',
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceholderPage(title: '分享好友'))),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '家长中心',
              style: kHeadingMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '管理您的账户和设置',
              style: kBodySmall.copyWith(color: kTextSecondary),
            ),
          ],
        ),
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: kCardBg,
            borderRadius: kRadiusMedium,
            border: Border.all(color: kBorderLight),
            boxShadow: kShadowSmall,
          ),
          child: const Icon(Icons.settings_rounded, color: kTextSecondary, size: 20),
        ),
      ],
    );
  }

  Widget _buildUserCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: kSunsetGradient,
        borderRadius: kRadiusXLarge,
        boxShadow: kShadowLarge,
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: kRadiusLarge,
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: ClipRRect(
              borderRadius: kRadiusLarge,
              child: Image.asset(
                'assets/child_avatar.png',
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text('👶', style: TextStyle(fontSize: 32)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '童心万象用户01',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '大宝',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: kRadiusMedium,
                    border: Border.all(color: Colors.white.withOpacity(0.3)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('✨', style: TextStyle(fontSize: 14)),
                      SizedBox(width: 4),
                      Text(
                        'VIP 会员',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: kRadiusMedium,
                boxShadow: kShadowSmall,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('👶', style: TextStyle(fontSize: 16)),
                  SizedBox(width: 4),
                  Text(
                    '添加宝宝',
                    style: TextStyle(
                      color: kPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String emoji) {
    return Row(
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
              Text(
                title,
                style: kLabelMedium.copyWith(color: kSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MenuItemRow extends StatelessWidget {
  final IconData icon;
  final String emoji;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _MenuItemRow({
    required this.icon,
    required this.emoji,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                  color: kSurfaceLight,
                  borderRadius: kRadiusMedium,
                ),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 20)),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: kLabelLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: kBodySmall.copyWith(color: kTextLight),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: kSurfaceLight,
                  borderRadius: kRadiusSmall,
                ),
                child: const Icon(Icons.chevron_right_rounded, color: kTextSecondary, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
