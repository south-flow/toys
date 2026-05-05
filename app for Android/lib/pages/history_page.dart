import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ─── Story history model ───────────────────────────────────────────────────────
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

// ─── Persistent history store ──────────────────────────────────────────────────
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

// ─── History Page ──────────────────────────────────────────────────────────────
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _ensureLoaded();
  }

  Future<void> _ensureLoaded() async {
    await StoryHistory.instance.loadForUser('Sarah Hessy');
    if (mounted) setState(() => _loaded = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(child: CircularProgressIndicator(color: Color(0xFF9E85FF))),
      );
    }
    final records = StoryHistory.instance.records;
    final hasRecords = records.isNotEmpty;
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(children: [
        _bg(),
        _decor(),
        SafeArea(
          child: Column(children: [
            _appBar(context),
            Expanded(child: hasRecords ? _recordList(records, context) : _emptyState()),
          ]),
        ),
      ]),
    );
  }

  Widget _bg() => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF7F1FF), Color(0xFFFFF7FC), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      );

  Widget _decor() {
    Widget e(String emo, double s, double l, double t, double o) => Positioned(
          left: l,
          top: t,
          child: IgnorePointer(
              child: Opacity(opacity: o, child: Text(emo, style: TextStyle(fontSize: s)))));
    return Stack(children: [
      e('✨', 18, 12, 80, .38),  e('💗', 14, 330, 110, .28), e('⭐', 13, 60, 160, .26),
      e('🐾', 16, 8, 220, .30),  e('✨', 14, 318, 270, .28), e('💗', 13, 30, 340, .26),
      e('⭐', 13, 298, 400, .26), e('🐾', 15, 10, 460, .28), e('✨', 13, 310, 520, .26),
      e('💗', 13, 44, 580, .26), e('⭐', 12, 290, 640, .24), e('🐾', 14, 16, 700, .26),
    ]);
  }

  Widget _appBar(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFBFA8FF), Color(0xFF9E85FF)]),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF9E85FF).withOpacity(.3),
                      blurRadius: 10,
                      offset: const Offset(0, 4))
                ],
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 14),
          Text('历史记录',
              style: GoogleFonts.nunito(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: const Color(0xFF3D3D3D))),
          const Spacer(),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
                color: const Color(0xFFEDE3FF),
                borderRadius: BorderRadius.circular(14)),
            child: Row(children: [
              const Icon(Icons.auto_stories_rounded,
                  size: 14, color: Color(0xFF9E85FF)),
              const SizedBox(width: 5),
              Text('童心万象',
                  style: GoogleFonts.pacifico(
                      fontSize: 12, color: const Color(0xFF9E85FF))),
            ]),
          ),
        ]),
      );

  Widget _emptyState() => Center(
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 140,
                height: 140,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFEDE3FF), Color(0xFFDACCFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFFB69DFF).withOpacity(.25),
                        blurRadius: 24,
                        offset: const Offset(0, 8))
                  ],
                ),
                child: const Center(
                    child: Text('📖', style: TextStyle(fontSize: 56))),
              ),
              const SizedBox(height: 28),
              Text('还没有故事记录',
                  style: GoogleFonts.nunito(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFF6D5DA8))),
              const SizedBox(height: 10),
              Text('点击首页「童心万象」\n开启你的第一个故事吧 ✨',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                      height: 1.7)),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 6),
                decoration: BoxDecoration(
                    border: Border.all(
                        color: const Color(0xFFCCB8FF), width: 1.5),
                    borderRadius: BorderRadius.circular(20)),
                child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('✨', style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text('等待记录',
                          style: GoogleFonts.nunito(
                              fontSize: 13,
                              color: const Color(0xFF9E85FF),
                              fontWeight: FontWeight.w700)),
                    ]),
              ),
            ]),
      );

  Widget _recordList(List<StoryRecord> records, BuildContext context) => ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        itemCount: records.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (_, i) => _recordCard(records[i], context),
      );

  String _typeImage(String type) {
    if (type == '奥特曼') return 'assets/ultraman.png';
    return 'assets/古代.png';
  }

  Widget _recordCard(StoryRecord r, BuildContext context) {
    final h = r.time.hour.toString().padLeft(2, '0');
    final m = r.time.minute.toString().padLeft(2, '0');
    final timeStr = '$h:$m';
    final dateStr = '${r.time.month}月${r.time.day}日';
    final isWarm = r.type != '奥特曼';
    return GestureDetector(
      onTap: () => Navigator.push(context,
          MaterialPageRoute(builder: (_) => _StoryDetailPage(record: r))),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFE7D9FF), width: 1.4),
          boxShadow: [
            BoxShadow(
                color: const Color(0xFFCCB8FF).withOpacity(.18),
                blurRadius: 18,
                offset: const Offset(0, 6))
          ],
        ),
        child: Row(children: [
          // 左侧：低年龄段只显示宠物图，高年龄段显示宠物+类型两格
          ClipRRect(
            borderRadius:
                const BorderRadius.horizontal(left: Radius.circular(23)),
            child: SizedBox(
              width: 120,
              height: 110,
              child: r.type.isEmpty
                  ? Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            colors: [Color(0xFFFFF4E5), Color(0xFFFFE4C4)]),
                      ),
                      child: Center(
                        child: Image.asset(r.imageAsset, height: 72,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) =>
                                const Text('🐾', style: TextStyle(fontSize: 32))),
                      ),
                    )
                  : Row(children: [
                      Expanded(
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                                colors: [Color(0xFFFFF4E5), Color(0xFFFFE4C4)]),
                          ),
                          child: Center(
                            child: Image.asset(r.imageAsset, height: 62,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) =>
                                    const Text('🐾', style: TextStyle(fontSize: 26))),
                          ),
                        ),
                      ),
                      Container(width: 1, color: Colors.white.withOpacity(.7)),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                                colors: isWarm
                                    ? [const Color(0xFFFFF8EE), const Color(0xFFFFEDD0)]
                                    : [const Color(0xFFEFF6FF), const Color(0xFFDCEFFF)]),
                          ),
                          child: Center(
                            child: Image.asset(_typeImage(r.type), height: 62,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) =>
                                    const Text('📖', style: TextStyle(fontSize: 26))),
                          ),
                        ),
                      ),
                    ]),
            ),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    if (r.type.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [
                              Color(0xFFBFA8FF),
                              Color(0xFF9E85FF)
                            ]),
                            borderRadius: BorderRadius.circular(10)),
                        child: Text(r.type,
                            style: GoogleFonts.nunito(
                                fontSize: 11,
                                color: Colors.white,
                                fontWeight: FontWeight.w800)),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                          color: const Color(0xFFFFF0F7),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: const Color(0xFFFFB6D9), width: 1)),
                      child: Text(r.animal,
                          style: GoogleFonts.nunito(
                              fontSize: 11,
                              color: const Color(0xFFFF8EC4),
                              fontWeight: FontWeight.w800)),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Text(r.title,
                      style: GoogleFonts.nunito(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF3D3D3D))),
                  const SizedBox(height: 6),
                  Row(children: [
                    Icon(Icons.access_time_rounded,
                        size: 12, color: Colors.grey.shade400),
                    const SizedBox(width: 4),
                    Text('\$dateStr  \$timeStr',
                        style: GoogleFonts.nunito(
                            fontSize: 12, color: Colors.grey.shade400)),
                  ]),
                ]),
          ),
        ),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => _StoryDetailPage(record: r))),
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFBFA8FF), Color(0xFF9E85FF)]),
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: [
                    BoxShadow(
                        color: const Color(0xFF9E85FF).withOpacity(.3),
                        blurRadius: 6,
                        offset: const Offset(0, 3))
                  ]),
              child: const Icon(Icons.arrow_forward_ios_rounded,
                  size: 13, color: Colors.white),
            ),
          ),
        ]),
      ),
    );
  }
}

// ─── Story Detail Page ────────────────────────────────────────────────────────
class _StoryDetailPage extends StatelessWidget {
  final StoryRecord record;
  const _StoryDetailPage({required this.record});

  String _typeImage(String type) {
    if (type == '奥特曼') return 'assets/ultraman.png';
    return 'assets/古代.png';
  }

  @override
  Widget build(BuildContext context) {
    final isWarm = record.type != '奥特曼';
    final h = record.time.hour.toString().padLeft(2, '0');
    final m = record.time.minute.toString().padLeft(2, '0');
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFF0E8FF), Color(0xFFFFF4FB), Colors.white],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // 顶部导航栏
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                        width: 40, height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              colors: [Color(0xFFBFA8FF), Color(0xFF9E85FF)]),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(
                              color: const Color(0xFF9E85FF).withOpacity(.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4))],
                        ),
                        child: const Icon(Icons.arrow_back_ios_new_rounded,
                            color: Colors.white, size: 18),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text('故事详情',
                        style: GoogleFonts.nunito(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: const Color(0xFF3D3D3D))),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // 动物 + 类型 大图卡
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: const Color(0xFFE7D9FF), width: 1.4),
                    boxShadow: [BoxShadow(
                        color: const Color(0xFFCCB8FF).withOpacity(.2),
                        blurRadius: 20,
                        offset: const Offset(0, 8))],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(27),
                    child: record.type.isEmpty
                        ? Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                  colors: [Color(0xFFFFF4E5), Color(0xFFFFE4C4)]),
                            ),
                            child: Center(
                              child: Image.asset(record.imageAsset,
                                  height: 140,
                                  fit: BoxFit.contain,
                                  errorBuilder: (_, __, ___) => const Text(
                                      '🐾',
                                      style: TextStyle(fontSize: 64))),
                            ),
                          )
                        : Row(
                      children: [
                        Expanded(
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                  colors: [Color(0xFFFFF4E5), Color(0xFFFFE4C4)]),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(record.imageAsset,
                                    height: 100,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Text(
                                        '🐾',
                                        style: TextStyle(fontSize: 48))),
                                const SizedBox(height: 8),
                                Text(record.animal,
                                    style: GoogleFonts.nunito(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: const Color(0xFFFF8C3A))),
                              ],
                            ),
                          ),
                        ),
                        Container(width: 1.5, color: Colors.white.withOpacity(.8)),
                        Expanded(
                          child: Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  colors: isWarm
                                      ? [const Color(0xFFFFF8EE), const Color(0xFFFFEDD0)]
                                      : [const Color(0xFFEFF6FF), const Color(0xFFDCEFFF)]),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Image.asset(_typeImage(record.type),
                                    height: 100,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, __, ___) => const Text(
                                        '📖',
                                        style: TextStyle(fontSize: 48))),
                                const SizedBox(height: 8),
                                Text(record.type,
                                    style: GoogleFonts.nunito(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: isWarm
                                            ? const Color(0xFFFF8C3A)
                                            : const Color(0xFF3A7FE0))),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // 故事信息卡
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFE7D9FF), width: 1.4),
                    boxShadow: [BoxShadow(
                        color: const Color(0xFFCCB8FF).withOpacity(.15),
                        blurRadius: 16,
                        offset: const Offset(0, 6))],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                  colors: [Color(0xFFBFA8FF), Color(0xFF9E85FF)]),
                              borderRadius: BorderRadius.circular(10)),
                          child: Text(record.type,
                              style: GoogleFonts.nunito(
                                  fontSize: 12, color: Colors.white, fontWeight: FontWeight.w800)),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                              color: const Color(0xFFFFF0F7),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFFFB6D9), width: 1)),
                          child: Text(record.animal,
                              style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  color: const Color(0xFFFF8EC4),
                                  fontWeight: FontWeight.w800)),
                        ),
                      ]),
                      const SizedBox(height: 14),
                      Text(record.title,
                          style: GoogleFonts.nunito(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF3D3D3D))),
                      const SizedBox(height: 12),
                      Row(children: [
                        Icon(Icons.calendar_today_rounded,
                            size: 14, color: Colors.grey.shade400),
                        const SizedBox(width: 6),
                        Text(
                            '${record.time.year}年${record.time.month}月${record.time.day}日  $h:$m',
                            style: GoogleFonts.nunito(
                                fontSize: 13, color: Colors.grey.shade500)),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
