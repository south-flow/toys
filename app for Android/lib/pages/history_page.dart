import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme.dart';

// --- Story history model ---
class StoryRecord {
  final String title;
  final String type;
  final String animal;
  final String imageAsset;
  final DateTime time;

  const StoryRecord({
    required this.title,
    required this.type,
    required this.animal,
    required this.imageAsset,
    required this.time,
  });

  Map<String, dynamic> toJson() => {
        'title': title,
        'type': type,
        'animal': animal,
        'imageAsset': imageAsset,
        'time': time.toIso8601String(),
      };

  factory StoryRecord.fromJson(Map<String, dynamic> j) => StoryRecord(
        title: j['title'] ?? '',
        type: j['type'] ?? '',
        animal: j['animal'] ?? '',
        imageAsset: j['imageAsset'] ?? '',
        time: DateTime.tryParse(j['time'] ?? '') ?? DateTime.now(),
      );
}

// --- Persistent history store ---
class StoryHistory {
  StoryHistory._();
  static final StoryHistory instance = StoryHistory._();

  final List<StoryRecord> records = [];
  String _currentUser = '';

  static String _key(String username) => 'story_history_$username';

  Future<void> loadForUser(String username) async {
    _currentUser = username;
    records.clear();
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(username));
    if (raw != null) {
      final list = jsonDecode(raw) as List<dynamic>;
      records.addAll(list.map((e) => StoryRecord.fromJson(e as Map<String, dynamic>)));
    }
  }

  Future<void> add(StoryRecord r) async {
    if (_currentUser.isEmpty) _currentUser = 'Sarah Hessy';
    records.insert(0, r);
    await _save();
  }

  Future<void> _save() async {
    if (_currentUser.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode(records.map((e) => e.toJson()).toList());
    await prefs.setString(_key(_currentUser), raw);
  }

  bool get isEmpty => records.isEmpty;
}

// --- History Page ---
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> with TickerProviderStateMixin {
  bool _loaded = false;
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

    _ensureLoaded();
  }

  @override
  void dispose() {
    _fadeController.dispose();
    super.dispose();
  }

  Future<void> _ensureLoaded() async {
    await StoryHistory.instance.loadForUser('Sarah Hessy');
    if (mounted) {
      setState(() => _loaded = true);
      _fadeController.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return Scaffold(
        backgroundColor: kBg,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  gradient: kPrimaryGradient,
                  borderRadius: kRadiusXLarge,
                  boxShadow: kShadowMedium,
                ),
                child: const Center(
                  child: Text('📚', style: TextStyle(fontSize: 40)),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                '正在加载故事...',
                style: kBodyLarge.copyWith(color: kTextSecondary),
              ),
            ],
          ),
        ),
      );
    }
    final records = StoryHistory.instance.records;
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            // 顶部栏
            _buildTopBar(records.length),
            Expanded(
              child: records.isNotEmpty
                  ? _recordList(records)
                  : _emptyState(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(int count) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kCardBg,
                  borderRadius: kRadiusMedium,
                  border: Border.all(color: kBorderLight),
                  boxShadow: kShadowSmall,
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: kTextPrimary, size: 18),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '历史记录',
                    style: kHeadingSmall,
                  ),
                  Text(
                    '$count 个精彩故事',
                    style: kBodySmall.copyWith(color: kTextSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: kAccentLight,
                borderRadius: kRadiusMedium,
                border: Border.all(color: kAccent.withOpacity(0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('📖', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 4),
                  Text(
                    '$count',
                    style: kLabelMedium.copyWith(color: kSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                gradient: kWarmGradient,
                borderRadius: kRadiusXLarge,
                boxShadow: kShadowMedium,
              ),
              child: const Center(
                child: Text('📖', style: TextStyle(fontSize: 50)),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '还没有故事记录',
              style: kHeadingSmall,
            ),
            const SizedBox(height: 8),
            Text(
              '去首页开始你的第一个故事吧~',
              style: kBodyMedium.copyWith(color: kTextSecondary),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                gradient: kPrimaryGradient,
                borderRadius: kRadiusLarge,
                boxShadow: kShadowMedium,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('🚀', style: TextStyle(fontSize: 18)),
                  SizedBox(width: 8),
                  Text(
                    '开始冒险',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recordList(List<StoryRecord> records) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: records.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (_, i) => _recordCard(records[i], i),
      ),
    );
  }

  Widget _recordCard(StoryRecord r, int index) {
    final h = r.time.hour.toString().padLeft(2, '0');
    final m = r.time.minute.toString().padLeft(2, '0');
    final dateStr = '${r.time.month}月${r.time.day}日';

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + (index * 100)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Transform.translate(
          offset: Offset(0, 20 * (1 - value)),
          child: Opacity(
            opacity: value,
            child: child,
          ),
        );
      },
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => StoryDetailPage(record: r)),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: kCardBg,
            borderRadius: kRadiusLarge,
            border: Border.all(color: kBorderLight),
            boxShadow: kShadowSmall,
          ),
          child: Row(
            children: [
              // 左侧图标
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  gradient: kWarmGradient,
                  borderRadius: kRadiusMedium,
                  boxShadow: kShadowSmall,
                ),
                child: ClipRRect(
                  borderRadius: kRadiusMedium,
                  child: Image.asset(
                    r.imageAsset,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Center(
                      child: Text('🧸', style: TextStyle(fontSize: 28)),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),

              // 中间信息
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (r.type.isNotEmpty) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: kAccentLight,
                              borderRadius: kRadiusSmall,
                              border: Border.all(color: kAccent.withOpacity(0.3)),
                            ),
                            child: Text(
                              r.type,
                              style: TextStyle(
                                fontSize: 11,
                                color: kSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: kPrimaryLight,
                            borderRadius: kRadiusSmall,
                          ),
                          child: Text(
                            r.animal,
                            style: const TextStyle(
                              fontSize: 11,
                              color: kPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      r.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: kLabelLarge,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.access_time_rounded, size: 12, color: kTextLight),
                        const SizedBox(width: 4),
                        Text(
                          '$dateStr $h:$m',
                          style: kBodySmall.copyWith(color: kTextLight),
                        ),
                      ],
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
                child: const Icon(Icons.chevron_right_rounded, color: kTextSecondary, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- Story Detail Page ---
class StoryDetailPage extends StatefulWidget {
  final StoryRecord record;
  const StoryDetailPage({super.key, required this.record});

  @override
  State<StoryDetailPage> createState() => _StoryDetailPageState();
}

class _StoryDetailPageState extends State<StoryDetailPage> with SingleTickerProviderStateMixin {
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
    final r = widget.record;
    final h = r.time.hour.toString().padLeft(2, '0');
    final m = r.time.minute.toString().padLeft(2, '0');
    final dateStr = '${r.time.year}年${r.time.month}月${r.time.day}日 $h:$m';

    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: Column(
          children: [
            // 顶部栏
            _buildTopBar(),
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 角色图片
                      _buildCharacterImage(r),
                      const SizedBox(height: 20),

                      // 标签
                      _buildTags(r),
                      const SizedBox(height: 16),

                      // 标题
                      Text(
                        r.title,
                        style: kHeadingMedium.copyWith(height: 1.4),
                      ),
                      const SizedBox(height: 12),

                      // 时间
                      _buildTimeInfo(dateStr),
                      const SizedBox(height: 24),

                      // 故事内容
                      _buildStoryContent(),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: kCardBg,
                  borderRadius: kRadiusMedium,
                  border: Border.all(color: kBorderLight),
                  boxShadow: kShadowSmall,
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: kTextPrimary, size: 18),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                '故事详情',
                style: kHeadingSmall,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: kPrimaryLight,
                borderRadius: kRadiusMedium,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('📖', style: TextStyle(fontSize: 14)),
                  SizedBox(width: 4),
                  Text(
                    '详情',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: kPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterImage(StoryRecord r) {
    return Container(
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
            child: Container(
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
                  r.imageAsset,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text('🧸', style: TextStyle(fontSize: 80)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTags(StoryRecord r) {
    return Row(
      children: [
        if (r.type.isNotEmpty) ...[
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
                  r.type,
                  style: TextStyle(
                    fontSize: 13,
                    color: kSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
        ],
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            gradient: kPrimaryGradient,
            borderRadius: kRadiusMedium,
            boxShadow: kShadowSmall,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🧸', style: TextStyle(fontSize: 14)),
              const SizedBox(width: 4),
              Text(
                r.animal,
                style: const TextStyle(
                  fontSize: 13,
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTimeInfo(String dateStr) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: kSurfaceLight,
        borderRadius: kRadiusMedium,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.calendar_today_rounded, size: 14, color: kTextSecondary),
          const SizedBox(width: 6),
          Text(
            dateStr,
            style: kBodySmall.copyWith(color: kTextSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildStoryContent() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kCardBg,
        borderRadius: kRadiusXLarge,
        border: Border.all(color: kBorderLight),
        boxShadow: kShadowSmall,
      ),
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
                    const Text('📖', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text(
                      '故事内容',
                      style: kLabelMedium.copyWith(color: kSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '这是一个关于${widget.record.animal}的精彩故事...',
            style: kBodyLarge.copyWith(
              height: 1.8,
              color: kTextPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: kPrimaryLight,
              borderRadius: kRadiusMedium,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💡', style: TextStyle(fontSize: 14)),
                const SizedBox(width: 4),
                Text(
                  '点击返回继续探索',
                  style: kBodySmall.copyWith(color: kPrimary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
