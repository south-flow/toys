import 'package:flutter/material.dart';
import '../services/async_story_service.dart';
import '../theme.dart';

class StoryCreateAsyncPage extends StatefulWidget {
  final int userId;
  final int toyId;
  final String toyName;
  final String? basePrompt;

  const StoryCreateAsyncPage({
    super.key,
    required this.userId,
    required this.toyId,
    required this.toyName,
    this.basePrompt,
  });

  @override
  State<StoryCreateAsyncPage> createState() => _StoryCreateAsyncPageState();
}

class _StoryCreateAsyncPageState extends State<StoryCreateAsyncPage>
    with TickerProviderStateMixin {
  final AsyncStoryService _storyService = AsyncStoryService();

  bool _isLoading = false;
  String _statusMessage = '';
  String _progressMessage = '';
  String? _currentTaskId;

  late AnimationController _pulseController;
  late AnimationController _bounceController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.08,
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
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  Future<void> _generateStory() async {
    setState(() {
      _isLoading = true;
      _statusMessage = '正在提交任务...';
      _progressMessage = '';
    });

    try {
      final response = await _storyService.generateStory(
        userId: widget.userId,
        toyId: widget.toyId,
        toyName: widget.toyName,
        basePrompt: widget.basePrompt,
      );

      setState(() {
        _currentTaskId = response.taskId;
        _statusMessage = 'AI 正在思考中...';
      });

      final result = await _storyService.pollTaskStatus(
        response.taskId,
        interval: const Duration(seconds: 2),
        onProgress: (status, progress) {
          setState(() {
            _progressMessage = progress ?? '';
          });
        },
      );

      if (mounted) {
        _navigateToResult(result);
      }
    } catch (e) {
      setState(() {
        _statusMessage = '生成失败: $e';
        _isLoading = false;
      });
    }
  }

  void _navigateToResult(Map<String, dynamic> result) {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => StoryResultPage(
          storyId: result['story_id'] ?? 0,
          title: result['title'] ?? '未命名故事',
          content: result['content'] ?? '',
        ),
      ),
    );
  }

  Future<void> _cancelTask() async {
    if (_currentTaskId != null) {
      await _storyService.cancelTask(_currentTaskId!);
    }
    setState(() {
      _isLoading = false;
      _statusMessage = '已取消';
      _currentTaskId = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: _isLoading
            ? GestureDetector(
                onTap: _cancelTask,
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: kCardBg,
                    borderRadius: kRadiusMedium,
                    border: Border.all(color: kBorderLight),
                    boxShadow: kShadowSmall,
                  ),
                  child: const Icon(Icons.close_rounded, color: kTextPrimary, size: 18),
                ),
              )
            : GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: kCardBg,
                    borderRadius: kRadiusMedium,
                    border: Border.all(color: kBorderLight),
                    boxShadow: kShadowSmall,
                  ),
                  child: const Icon(Icons.arrow_back_ios_new_rounded, color: kTextPrimary, size: 18),
                ),
              ),
        title: Text(
          '创建故事',
          style: kHeadingSmall,
        ),
      ),
      body: Center(
        child: _isLoading
            ? _buildLoadingWidget()
            : _buildGenerateButton(),
      ),
    );
  }

  Widget _buildLoadingWidget() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedBuilder(
            listenable: _pulseController,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    gradient: kSunsetGradient,
                    borderRadius: kRadiusXLarge,
                    boxShadow: kShadowLarge,
                  ),
                  child: const Center(
                    child: Text('✨', style: TextStyle(fontSize: 50)),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 32),
          Text(
            _statusMessage,
            style: kHeadingSmall,
          ),
          if (_progressMessage.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: kAccentLight,
                borderRadius: kRadiusMedium,
                border: Border.all(color: kAccent.withOpacity(0.3)),
              ),
              child: Text(
                _progressMessage,
                style: kBodyMedium.copyWith(color: kSecondary),
              ),
            ),
          ],
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: kSurfaceLight,
              borderRadius: kRadiusLarge,
              border: Border.all(color: kBorderLight),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('💡', style: TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text(
                  'AI 正在创作精彩故事...',
                  style: kBodyMedium.copyWith(color: kTextSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          TextButton(
            onPressed: _cancelTask,
            child: Text(
              '取消',
              style: kLabelLarge.copyWith(color: kError),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenerateButton() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              gradient: kSunsetGradient,
              borderRadius: kRadiusXLarge,
              boxShadow: kShadowLarge,
            ),
            child: const Center(
              child: Text('📖', style: TextStyle(fontSize: 60)),
            ),
          ),
          const SizedBox(height: 32),
          Text(
            '准备好创作关于',
            style: kBodyLarge.copyWith(color: kTextSecondary),
          ),
          const SizedBox(height: 8),
          ShaderMask(
            shaderCallback: (bounds) => kSunsetGradient.createShader(bounds),
            child: Text(
              widget.toyName,
              style: kHeadingLarge.copyWith(color: Colors.white),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '的故事了吗？',
            style: kBodyLarge.copyWith(color: kTextSecondary),
          ),
          const SizedBox(height: 40),
          Container(
            width: 200,
            height: 60,
            decoration: BoxDecoration(
              gradient: kPrimaryGradient,
              borderRadius: kRadiusLarge,
              boxShadow: kShadowLarge,
            ),
            child: ElevatedButton.icon(
              onPressed: _generateStory,
              icon: const Text('🚀', style: TextStyle(fontSize: 20)),
              label: const Text(
                '开始创作',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: Colors.white,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: kRadiusLarge,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class StoryResultPage extends StatefulWidget {
  final int storyId;
  final String title;
  final String content;

  const StoryResultPage({
    super.key,
    required this.storyId,
    required this.title,
    required this.content,
  });

  @override
  State<StoryResultPage> createState() => _StoryResultPageState();
}

class _StoryResultPageState extends State<StoryResultPage> with SingleTickerProviderStateMixin {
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
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: kTextPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: kCardBg,
              borderRadius: kRadiusMedium,
              border: Border.all(color: kBorderLight),
              boxShadow: kShadowSmall,
            ),
            child: const Icon(Icons.arrow_back_ios_new_rounded, color: kTextPrimary, size: 18),
          ),
        ),
        title: Text(
          '故事结果',
          style: kHeadingSmall,
        ),
      ),
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 故事封面
              Container(
                width: double.infinity,
                height: 200,
                decoration: BoxDecoration(
                  gradient: kSunsetGradient,
                  borderRadius: kRadiusXLarge,
                  boxShadow: kShadowLarge,
                ),
                child: Stack(
                  children: [
                    Positioned(
                      top: 20,
                      left: 20,
                      child: Text(
                        '✨',
                        style: TextStyle(
                          fontSize: 24,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 30,
                      right: 30,
                      child: Text(
                        '⭐',
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 25,
                      left: 30,
                      child: Text(
                        '💫',
                        style: TextStyle(
                          fontSize: 20,
                          color: Colors.white.withOpacity(0.6),
                        ),
                      ),
                    ),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('📖', style: TextStyle(fontSize: 50)),
                          const SizedBox(height: 12),
                          Text(
                            '故事创作完成！',
                            style: kHeadingSmall.copyWith(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 标题
              Text(
                widget.title,
                style: kHeadingMedium.copyWith(height: 1.4),
              ),
              const SizedBox(height: 16),

              // 标签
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
                          'AI 创作',
                          style: kLabelMedium.copyWith(color: kSecondary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      gradient: kPrimaryGradient,
                      borderRadius: kRadiusMedium,
                      boxShadow: kShadowSmall,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('✨', style: TextStyle(fontSize: 14)),
                        SizedBox(width: 4),
                        Text(
                          '原创',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // 故事内容
              Container(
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
                      widget.content,
                      style: kBodyLarge.copyWith(
                        height: 1.8,
                        color: kTextPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 操作按钮
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        gradient: kPrimaryGradient,
                        borderRadius: kRadiusLarge,
                        boxShadow: kShadowMedium,
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Text('🔊', style: TextStyle(fontSize: 18)),
                        label: const Text(
                          '朗读',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: kRadiusLarge,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
                      height: 56,
                      decoration: BoxDecoration(
                        color: kSurfaceLight,
                        borderRadius: kRadiusLarge,
                        border: Border.all(color: kBorderLight),
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () {},
                        icon: const Text('📤', style: TextStyle(fontSize: 18)),
                        label: Text(
                          '分享',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: kPrimary,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: kPrimary,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: kRadiusLarge,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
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
