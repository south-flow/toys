import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'history_page.dart';
import 'main_shell.dart';
import '../theme.dart';

// 宠物名称映射
String animalDisplayName(String assetKey) {
  const map = {
    'dog': '小豆豆',
    'cat': '小咪咪',
    'xiongmao': '花花熊猫',
    'aoteman': '奥特曼',
    'ultraman': '奥特曼',
    'haimian': '海绵宝宝',
  };
  for (final k in map.keys) {
    if (assetKey.toLowerCase().contains(k)) return map[k]!;
  }
  return assetKey;
}

class StoryCreatePage extends StatefulWidget {
  final VoidCallback? onBack;
  final String? animalAsset;
  final String? animalName;
  final String? storyType;

  const StoryCreatePage({
    super.key,
    this.onBack,
    this.animalAsset,
    this.animalName,
    this.storyType,
  });

  @override
  State<StoryCreatePage> createState() => _StoryCreatePageState();
}

class _StoryCreatePageState extends State<StoryCreatePage> with TickerProviderStateMixin {
  static const String _baseUrl = 'http://192.168.31.200:8000';

  CameraController? _cameraController;
  List<CameraDescription> _availableCameras = const [];
  XFile? _latestFrame;
  Timer? _continuousTimer;
  bool _isLoadingCamera = false;
  bool _isGenerating = false;
  bool _isContinuousMode = false;
  bool _saved = false;

  String? _sessionId;
  String _storyText = '点击下方按钮开始生成故事';
  String _visualDesc = '';
  String? _audioUrl;
  String? _apiError;

  late AnimationController _pulseController;
  late AnimationController _bounceController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _initCameraPreview();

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
    _continuousTimer?.cancel();
    _cameraController?.dispose();
    _pulseController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  Future<bool> _requestCameraPermission() async {
    final status = await Permission.camera.status;
    if (status.isGranted) return true;
    if (status.isDenied) {
      final result = await Permission.camera.request();
      return result.isGranted;
    }
    if (status.isPermanentlyDenied && mounted) {
      await _showGoToSettingsDialog();
    }
    return false;
  }

  Future<void> _showGoToSettingsDialog() async {
    await showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 300,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: kCardBg,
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
                  child: Text('📷', style: TextStyle(fontSize: 32)),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                '摄像头权限被禁用',
                style: kHeadingSmall,
              ),
              const SizedBox(height: 8),
              Text(
                '请前往系统设置，开启摄像头权限后再使用此功能哦~',
                textAlign: TextAlign.center,
                style: kBodyMedium.copyWith(color: kTextSecondary),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: kSurfaceLight,
                        borderRadius: kRadiusMedium,
                        border: Border.all(color: kBorderLight),
                      ),
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          foregroundColor: kTextSecondary,
                          shadowColor: Colors.transparent,
                          shape: RoundedRectangleBorder(
                            borderRadius: kRadiusMedium,
                          ),
                        ),
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('取消'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Container(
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
                        onPressed: () {
                          Navigator.pop(ctx);
                          openAppSettings();
                        },
                        child: const Text('去设置'),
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

  Future<void> _initCameraPreview() async {
    setState(() => _isLoadingCamera = true);
    final granted = await _requestCameraPermission();
    if (!granted) {
      if (mounted) setState(() => _isLoadingCamera = false);
      return;
    }
    try {
      _availableCameras = await availableCameras();
      if (_availableCameras.isEmpty) throw Exception('未找到可用摄像头');
      final rear = _availableCameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _availableCameras.first,
      );
      final controller = CameraController(rear, ResolutionPreset.medium, enableAudio: false);
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _cameraController?.dispose();
      setState(() => _cameraController = controller);
    } catch (e) {
      if (mounted) setState(() => _apiError = '打开摄像头失败：$e');
    } finally {
      if (mounted) setState(() => _isLoadingCamera = false);
    }
  }

  Future<void> _captureSingleFrame() async {
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      setState(() => _apiError = '摄像头尚未初始化');
      return;
    }
    if (controller.value.isTakingPicture) return;
    try {
      final frame = await controller.takePicture();
      if (!mounted) return;
      setState(() {
        _latestFrame = frame;
        _saved = false;
        _apiError = null;
      });
    } catch (e) {
      if (mounted) setState(() => _apiError = '抓取画面失败：$e');
    }
  }

  Future<void> _toggleContinuousMode() async {
    if (_isContinuousMode) {
      _continuousTimer?.cancel();
      if (mounted) setState(() => _isContinuousMode = false);
      return;
    }
    await _captureSingleFrame();
    if (_latestFrame == null) return;
    setState(() {
      _isContinuousMode = true;
      _saved = false;
      _apiError = null;
    });
    await _generateStory();
    _continuousTimer?.cancel();
    _continuousTimer = Timer.periodic(const Duration(seconds: 3), (_) async {
      if (!_isContinuousMode || _isGenerating) return;
      await _captureSingleFrame();
      if (_latestFrame != null && mounted && _isContinuousMode) {
        await _generateStory();
      }
    });
  }

  Future<void> _createSessionIfNeeded() async {
    if (_sessionId != null) return;
    final req = await http.post(
      Uri.parse('$_baseUrl/api/v1/session/create'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'role_name': widget.animalName ?? '小玩偶',
        'personality': '活泼可爱，喜欢和小朋友聊天',
        'story_mode': true,
      }),
    );
    if (req.statusCode >= 200 && req.statusCode < 300) {
      final data = jsonDecode(req.body) as Map<String, dynamic>;
      _sessionId = data['session_id'] as String?;
    } else {
      throw Exception('创建会话失败(${req.statusCode})');
    }
  }

  Future<void> _generateStory() async {
    final latestFrame = _latestFrame;
    if (latestFrame == null) {
      setState(() => _apiError = '请先开始持续拍摄');
      return;
    }
    setState(() {
      _isGenerating = true;
      _apiError = null;
    });
    try {
      await _createSessionIfNeeded();
      final sid = _sessionId;
      if (sid == null) throw Exception('会话创建失败');
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/api/v1/chat/process'),
      )
        ..fields['session_id'] = sid
        ..fields['text'] = widget.storyType == null || widget.storyType!.isEmpty
            ? '请根据持续视频画面滚动讲述一个简短有趣的儿童故事。'
            : '请根据持续视频画面滚动讲述一个${widget.storyType}风格的儿童故事。'
        ..files.add(await http.MultipartFile.fromPath('image', latestFrame.path));
      final streamed = await request.send();
      final resp = await http.Response.fromStream(streamed);
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        final data = jsonDecode(resp.body) as Map<String, dynamic>;
        setState(() {
          _visualDesc = (data['visual_desc'] ?? '').toString();
          _storyText = (data['response_text'] ?? '').toString();
          _audioUrl = (data['audio_url'] ?? '').toString();
          _saved = false;
        });
      } else {
        throw Exception('生成失败(${resp.statusCode})');
      }
    } catch (e) {
      setState(() => _apiError = '生成失败：$e');
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _saveCurrentStory() async {
    final animal = widget.animalName ?? '花花熊猫';
    final asset = widget.animalAsset ?? 'assets/xiongmao.png';
    final type = widget.storyType ?? '';
    await StoryHistory.instance.add(
      StoryRecord(
        title: _storyText.isEmpty
            ? '童心万象故事'
            : _storyText.substring(0, _storyText.length > 12 ? 12 : _storyText.length),
        type: type,
        animal: animal,
        imageAsset: asset,
        time: DateTime.now(),
      ),
    );
    if (!mounted) return;
    setState(() => _saved = true);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('故事已保存到历史记录'),
        backgroundColor: kSuccess,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: kRadiusMedium),
      ),
    );
    if (widget.onBack != null) {
      widget.onBack!();
    } else {
      MainShell.of(context)?.switchToTab(1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight - 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 顶部信息
                    _buildTopBar(),
                    const SizedBox(height: 20),

                    // 摄像头预览
                    _buildCameraPreview(),
                    const SizedBox(height: 16),

                    // 控制按钮
                    _buildControlButtons(),
                    if (_apiError != null) ...[
                      const SizedBox(height: 12),
                      _buildErrorWidget(),
                    ],
                    const SizedBox(height: 20),

                    // 故事文本区
                    _buildStorySection(),
                    const SizedBox(height: 16),

                    // 场景描述区
                    _buildDescSection(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    final animal = widget.animalName ?? '花花熊猫';
    final type = widget.storyType ?? '';
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              gradient: kPrimaryGradient,
              borderRadius: kRadiusMedium,
              boxShadow: kShadowSmall,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  widget.animalAsset ?? 'assets/xiongmao.png',
                  width: 24,
                  height: 24,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Text('🐼', style: TextStyle(fontSize: 18)),
                ),
                const SizedBox(width: 8),
                Text(
                  animal,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          if (type.isNotEmpty) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: kAccentLight,
                borderRadius: kRadiusMedium,
                border: Border.all(color: kAccent.withOpacity(0.3)),
              ),
              child: Text(
                type,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: kSecondary,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (_isContinuousMode)
            AnimatedBuilder(
              listenable: _pulseController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: kError.withOpacity(0.1),
                      borderRadius: kRadiusMedium,
                      border: Border.all(color: kError.withOpacity(0.3)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.fiber_manual_record_rounded, color: kError, size: 12),
                        SizedBox(width: 6),
                        Text(
                          '录制中',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: kError,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Container(
        height: 240,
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
        clipBehavior: Clip.antiAlias,
        child: _buildCameraContent(),
      ),
    );
  }

  Widget _buildCameraContent() {
    if (_isLoadingCamera) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              listenable: _pulseController,
              builder: (context, child) {
                return Transform.scale(
                  scale: _pulseAnimation.value,
                  child: Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      gradient: kPrimaryGradient,
                      borderRadius: kRadiusLarge,
                      boxShadow: kShadowMedium,
                    ),
                    child: const Center(
                      child: Text('📷', style: TextStyle(fontSize: 30)),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            Text(
              '正在打开摄像头...',
              style: kBodyMedium.copyWith(color: kTextSecondary),
            ),
          ],
        ),
      );
    }
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      return FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _cameraController!.value.previewSize?.height ?? 1,
          height: _cameraController!.value.previewSize?.width ?? 1,
          child: CameraPreview(_cameraController!),
        ),
      );
    }
    if (_latestFrame != null) {
      return Image.file(File(_latestFrame!.path), fit: BoxFit.cover);
    }
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              borderRadius: kRadiusXLarge,
              boxShadow: kShadowMedium,
            ),
            child: const Center(
              child: Text('📸', style: TextStyle(fontSize: 40)),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '等待摄像头',
            style: kBodyLarge.copyWith(color: kTextSecondary),
          ),
          const SizedBox(height: 4),
          Text(
            '点击下方按钮开始',
            style: kBodySmall.copyWith(color: kTextLight),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 56,
              decoration: BoxDecoration(
                gradient: _isContinuousMode
                    ? LinearGradient(colors: [kError, kError.withOpacity(0.8)])
                    : kSunsetGradient,
                borderRadius: kRadiusLarge,
                boxShadow: kShadowMedium,
              ),
              child: ElevatedButton.icon(
                onPressed: _toggleContinuousMode,
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: Icon(
                    _isContinuousMode ? Icons.stop_rounded : Icons.play_arrow_rounded,
                    key: ValueKey(_isContinuousMode),
                    color: Colors.white,
                    size: 24,
                  ),
                ),
                label: Text(
                  _isContinuousMode ? '停止' : '开始生成',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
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
          Container(
            height: 56,
            width: 56,
            decoration: BoxDecoration(
              color: (_storyText == '点击下方按钮开始生成故事' || _saved)
                  ? kSurfaceLight
                  : kPrimaryLight,
              borderRadius: kRadiusLarge,
              border: Border.all(
                color: (_storyText == '点击下方按钮开始生成故事' || _saved)
                    ? kBorderLight
                    : kPrimary.withOpacity(0.3),
              ),
            ),
            child: ElevatedButton(
              onPressed: (_storyText == '点击下方按钮开始生成故事' || _saved) ? null : _saveCurrentStory,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.transparent,
                foregroundColor: kPrimary,
                shadowColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: kRadiusLarge,
                ),
                padding: EdgeInsets.zero,
              ),
              child: const Icon(Icons.save_rounded, size: 24),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: kError.withOpacity(0.1),
        borderRadius: kRadiusMedium,
        border: Border.all(color: kError.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: kError, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _apiError!,
              style: const TextStyle(color: kError, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStorySection() {
    return ScaleTransition(
      scale: _bounceAnimation,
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
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 140),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: kCardBg,
              borderRadius: kRadiusXLarge,
              border: Border.all(color: kBorderLight),
              boxShadow: kShadowSmall,
            ),
            child: _isGenerating
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedBuilder(
                        listenable: _pulseController,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _pulseAnimation.value,
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                gradient: kPrimaryGradient,
                                borderRadius: kRadiusMedium,
                              ),
                              child: const Center(
                                child: Text('✨', style: TextStyle(fontSize: 18)),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '正在生成故事...',
                        style: kBodyMedium.copyWith(color: kTextSecondary),
                      ),
                    ],
                  )
                : Text(
                    _storyText,
                    style: kBodyLarge.copyWith(
                      height: 1.8,
                      color: _storyText == '点击下方按钮开始生成故事' ? kTextLight : kTextPrimary,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildDescSection() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: kSkyGradient.colors.first.withOpacity(0.1),
                  borderRadius: kRadiusMedium,
                  border: Border.all(color: kSkyGradient.colors.first.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('🔍', style: TextStyle(fontSize: 14)),
                    const SizedBox(width: 4),
                    Text(
                      '场景信息',
                      style: kLabelMedium.copyWith(color: kInfo),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 100),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  kSurfaceLight,
                  kPrimaryLight.withOpacity(0.3),
                ],
              ),
              borderRadius: kRadiusXLarge,
              border: Border.all(color: kBorderLight),
            ),
            child: Text(
              _visualDesc.isEmpty ? '等待生成中...' : _visualDesc,
              style: kBodyMedium.copyWith(
                color: _visualDesc.isEmpty ? kTextLight : kTextPrimary,
                height: 1.7,
              ),
            ),
          ),
        ],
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
