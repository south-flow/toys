import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'history_page.dart';
import 'main_shell.dart';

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
  /// 当前选择的动物资源路径，如 'assets/dog.png'
  final String? animalAsset;
  /// 当前选择的动物名称
  final String? animalName;
  /// 当前选择的故事类型名称（高年龄段传入，低年龄段不传）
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

class _StoryCreatePageState extends State<StoryCreatePage>
    with TickerProviderStateMixin {
  // TODO: 改成你本机/局域网后端地址（Android 模拟器访问宿主机建议用 10.0.2.2）
  static const String _baseUrl = 'http://192.168.31.200:8000';

  AnimationController? _shimmerController;
  CameraController? _cameraController;
  List<CameraDescription> _availableCameras = const [];
  XFile? _latestFrame;
  Timer? _continuousTimer;
  bool _isLoadingCamera = false;
  bool _isGenerating = false;
  bool _isContinuousMode = false;
  bool _saved = false;

  String? _sessionId;
  String _storyText = '点击开始持续生成';
  String _visualDesc = '';
  String? _audioUrl;
  String? _apiError;

  @override
  void initState() {
    super.initState();
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
    _initCameraPreview();
  }

  @override
  void dispose() {
    _continuousTimer?.cancel();
    _cameraController?.dispose();
    _shimmerController?.dispose();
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
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        backgroundColor: const Color(0xFFF3EEFF),
        title: const Text(
          '摄像头权限被禁用',
          style: TextStyle(
            color: Color(0xFF7B4CBF),
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          '您已禁止访问摄像头。请前往系统设置，开启摄像头权限后再使用此功能。',
          style: TextStyle(color: Color(0xFF5A3A8A)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('取消', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8A5CEE),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              openAppSettings();
            },
            child: const Text('去设置', style: TextStyle(color: Colors.white)),
          ),
        ],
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
      if (_availableCameras.isEmpty) {
        throw Exception('未找到可用摄像头');
      }
      final rear = _availableCameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => _availableCameras.first,
      );
      final controller = CameraController(
        rear,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      _cameraController?.dispose();
      setState(() {
        _cameraController = controller;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _apiError = '打开摄像头失败：$e');
      }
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
      if (mounted) {
        setState(() {
          _isContinuousMode = false;
          _isGenerating = false;
        });
      }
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
      const SnackBar(
        content: Text('故事已保存到历史记录 ✨'),
        backgroundColor: Color(0xFF8A5CEE),
        duration: Duration(seconds: 2),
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
      extendBodyBehindAppBar: true,
      backgroundColor: const Color(0xFFF0EAFF),
      body: Stack(
        children: [
          const Positioned.fill(child: _DreamyBg()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const SizedBox(height: 6),
                            const SizedBox(height: 8),

                            // 顶部两块区域（按图二布局）
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // 左侧叠卡片：每张120×85，水平偏移14px，垂直偏移10px
                                SizedBox(
                                  width: 120 + 14.0 * 2 + 8,
                                  height: 85 + 10.0 * 2 + 8,
                                  child: Stack(
                                    clipBehavior: Clip.none,
                                    children: List.generate(3, (i) {
                                      final isTop = i == 2;
                                      return Positioned(
                                        left: i * 14.0,
                                        top: i * 10.0,
                                        child: _DreamyCard(
                                          width: 170,
                                          height: 150,
                                          borderRadius: 16,
                                          gradient: LinearGradient(
                                            colors: isTop
                                                ? [
                                                    const Color(0xFFBDAAFF),
                                                    const Color(0xFF9B7EF5),
                                                  ]
                                                : [
                                                    const Color(
                                                      0xFFBDAAFF,
                                                    ).withValues(
                                                      alpha: 0.55 - i * 0.08,
                                                    ),
                                                    const Color(
                                                      0xFFECE6FF,
                                                    ).withValues(
                                                      alpha: 0.54 - i * 0.09,
                                                    ),
                                                  ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          child: isTop
                                              ? const Center(
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Icon(
                                                        Icons
                                                            .photo_library_outlined,
                                                        color: Colors.white,
                                                        size: 26,
                                                      ),
                                                      SizedBox(height: 6),
                                                      Text(
                                                        '图片',
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 12,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              : null,
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                                const SizedBox(width: 18),

                                // 右侧拍照区域：竖向卡片，宽110高160
                                Transform.translate(
                                  offset: const Offset(
                                    50,
                                    -40,
                                  ), // ← 20 就是向右移动的像素，调这个数字
                                  child: SizedBox(
                                    width: 160,
                                    child: _CameraPreviewCard(
                                      cameraController: _cameraController,
                                      latestFrame: _latestFrame,
                                      isLoading: _isLoadingCamera,
                                      isContinuousMode: _isContinuousMode,
                                      onTap: _toggleContinuousMode,
                                      height: 210,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // 故事文本整体下移 50px
                            const SizedBox(height: 0),

                            Expanded(
                              child: _DreamyCard(
                                width: double.infinity,
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFFD7C8FF),
                                    Color(0xFFCFE4FF),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: 26,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                    horizontal: 12,
                                  ),
                                  child: Column(
                                    children: [
                                      const Text(
                                        '故事文本',
                                        style: TextStyle(
                                          color: Color(0xFF9357DD),
                                          fontWeight: FontWeight.bold,
                                          fontSize: 19,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Expanded(
                                        child: _DreamyCard(
                                          width: double.infinity,
                                          borderRadius: 18,
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFFBDAAFF),
                                              Color(0xFFB194F7),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: SingleChildScrollView(
                                              child: Text(
                                                _storyText,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.5,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Expanded(
                                        child: _DreamyCard(
                                          width: double.infinity,
                                          borderRadius: 18,
                                          gradient: const LinearGradient(
                                            colors: [
                                              Color(0xFFA68EFF),
                                              Color(0xFFC8AFFF),
                                            ],
                                            begin: Alignment.topLeft,
                                            end: Alignment.bottomRight,
                                          ),
                                          child: Center(
                                            child: Padding(
                                              padding: const EdgeInsets.all(12),
                                              child: Text(
                                                _visualDesc.isEmpty
                                                    ? '生成的故事图片（待接入）\n\n当前已返回场景描述，可继续扩展图像生成接口'
                                                    : '场景理解：\n$_visualDesc\n\n音频：${_audioUrl ?? '未返回'}',
                                                textAlign: TextAlign.center,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),
                            if (_apiError != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  _apiError!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Color(0xFFB00020),
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),

                            if (_cameraController != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: _toggleContinuousMode,
                                      icon: Icon(
                                        _isContinuousMode ? Icons.stop_circle_rounded : Icons.play_circle_fill_rounded,
                                        color: Colors.white,
                                      ),
                                      label: Text(
                                        _isContinuousMode
                                            ? (_isGenerating ? '生成中，点此停止' : '停止持续生成')
                                            : '开始持续生成',
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: _isContinuousMode
                                            ? const Color(0xFFFF6B8A)
                                            : const Color(0xFF8A5CEE),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    ElevatedButton.icon(
                                      onPressed: (_storyText == '点击开始持续生成' || _saved) ? null : _saveCurrentStory,
                                      icon: const Icon(Icons.save_rounded, color: Colors.white),
                                      label: const Text('保存历史'),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF3DD68C),
                                        foregroundColor: Colors.white,
                                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                            // 兼容旧确认按钮（保留UI语义）
                            if (_latestFrame != null && !_saved && _storyText != '点击开始持续生成')
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        GestureDetector(
                                          onTap: _saveCurrentStory,
                                          child: Container(
                                            width: 64,
                                            height: 64,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: const LinearGradient(
                                                colors: [Color(0xFF7BE8A0), Color(0xFF3DD68C)],
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                              ),
                                              border: Border.all(color: Colors.white, width: 2.5),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFF3DD68C).withOpacity(0.4),
                                                  blurRadius: 16,
                                                  offset: const Offset(0, 6),
                                                ),
                                              ],
                                            ),
                                            child: const Icon(Icons.check_rounded, color: Colors.white, size: 36),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    const Text(
                                      '点击按钮确认加入历史记录',
                                      style: TextStyle(
                                        color: Color(0xFF9357DD),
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
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraPreviewCard extends StatelessWidget {
  final CameraController? cameraController;
  final XFile? latestFrame;
  final bool isLoading;
  final bool isContinuousMode;
  final VoidCallback onTap;
  final double height;

  const _CameraPreviewCard({
    required this.cameraController,
    required this.latestFrame,
    required this.isLoading,
    required this.isContinuousMode,
    required this.onTap,
    this.height = 90,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: _GlassCard(
        borderRadius: 22,
        gradient: const LinearGradient(
          colors: [Color(0xFFD4AAFF), Color(0xFFB3F3FF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        child: SizedBox(
          height: height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: _buildContent(),
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            color: Color(0xFF8A5CEE),
            strokeWidth: 2.5,
          ),
        ),
      );
    }
    if (cameraController != null && cameraController!.value.isInitialized) {
      return Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: cameraController!.value.previewSize?.height ?? 1,
              height: cameraController!.value.previewSize?.width ?? 1,
              child: CameraPreview(cameraController!),
            ),
          ),
          Positioned(
            right: 6,
            bottom: 6,
            child: Container(
              decoration: BoxDecoration(
                color: isContinuousMode ? const Color(0xCCFF5A7A) : Colors.black45,
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isContinuousMode ? Icons.fiber_manual_record_rounded : Icons.videocam_rounded,
                    color: Colors.white,
                    size: 13,
                  ),
                  const SizedBox(width: 3),
                  Text(
                    isContinuousMode ? '持续中' : '点按开始',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    if (latestFrame != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          Image.file(File(latestFrame!.path), fit: BoxFit.cover),
          Positioned(
            right: 6,
            bottom: 6,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.black45,
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.camera_alt_rounded, color: Colors.white, size: 13),
                  SizedBox(width: 3),
                  Text(
                    '等待相机',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }
    return Container(
      color: Colors.white24,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF8A5CEE).withValues(alpha: 0.18),
                  blurRadius: 8,
                ),
              ],
            ),
            child: const Icon(
              Icons.videocam_rounded,
              color: Color(0xFF8A5CEE),
              size: 22,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '准备持续生成',
            style: TextStyle(
              color: Color(0xFF9357DD),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _DreamyBg extends StatelessWidget {
  const _DreamyBg();
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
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
      child: CustomPaint(painter: _BubblePainter(), child: Container()),
    );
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
      paint.color = base.withValues(alpha: 0.34 + rng.nextDouble() * 0.12);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y), width: r * 1.25, height: r),
        paint,
      );
    }
    final sparkPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = Colors.white.withValues(alpha: 0.22);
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

class _GlassCard extends StatelessWidget {
  final Widget child;
  final LinearGradient gradient;
  final double borderRadius;
  const _GlassCard({
    required this.child,
    required this.gradient,
    this.borderRadius = 22,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.78),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.10),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.28),
            blurRadius: 8,
            offset: const Offset(-2, -2),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _DreamyCard extends StatelessWidget {
  final double? width;
  final double? height;
  final Widget? child;
  final LinearGradient gradient;
  final double borderRadius;
  const _DreamyCard({
    this.width,
    this.height,
    this.child,
    required this.gradient,
    this.borderRadius = 12,
  });
  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.53),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.purple.withValues(alpha: 0.10),
            blurRadius: 9,
            offset: const Offset(0, 2),
          ),
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.18),
            blurRadius: 6,
            offset: const Offset(-1, -1),
          ),
        ],
      ),
      child: child,
    );
    return child == null
        ? box
        : ClipRRect(
            borderRadius: BorderRadius.circular(borderRadius),
            child: box,
          );
  }
}
