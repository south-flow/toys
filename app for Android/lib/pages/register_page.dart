import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../theme.dart';

class RegisterPage extends StatefulWidget {
  final VoidCallback? onGoLogin;
  const RegisterPage({Key? key, this.onGoLogin}) : super(key: key);

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> with TickerProviderStateMixin {
  static const String _baseUrl = 'http://192.168.31.200:8000';

  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();

  String? _errorMessage;
  bool _isSubmitting = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  late AnimationController _bounceController;
  late AnimationController _fadeController;
  late Animation<double> _bounceAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _bounceAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _bounceController,
      curve: Curves.elasticOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeInOut,
    ));

    _bounceController.forward();
    Future.delayed(const Duration(milliseconds: 300), () {
      _fadeController.forward();
    });
  }

  @override
  void dispose() {
    _bounceController.dispose();
    _fadeController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (_passwordController.text != _confirmController.text) {
      setState(() => _errorMessage = '两次输入的密码不一致哦~');
      return;
    }
    if (_usernameController.text.isEmpty || _passwordController.text.isEmpty) {
      setState(() => _errorMessage = '用户名或密码不能为空哦~');
      return;
    }

    setState(() {
      _errorMessage = null;
      _isSubmitting = true;
    });

    try {
      final resp = await http.post(
        Uri.parse('$_baseUrl/api/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': _usernameController.text,
          'password': _passwordController.text,
        }),
      );

      if (!mounted) return;
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        widget.onGoLogin?.call();
      } else {
        setState(() => _errorMessage = '注册失败（${resp.statusCode}），当前可先本地体验');
      }
    } catch (_) {
      if (!mounted) return;
      widget.onGoLogin?.call();
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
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
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28.0,
                    vertical: 24.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 顶部装饰
                      _buildTopDecoration(),
                      const SizedBox(height: 20),

                      // 品牌区域
                      _buildBrandSection(),
                      const SizedBox(height: 40),

                      // 表单区域
                      _buildFormSection(),
                      const SizedBox(height: 24),

                      // 底部登录引导
                      _buildBottomSection(),
                      const SizedBox(height: 20),

                      // 底部装饰
                      _buildBottomDecoration(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildTopDecoration() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildFloatingEmoji('🎈', 0),
          _buildFloatingEmoji('🌟', 1),
          _buildFloatingEmoji('🎪', 2),
          _buildFloatingEmoji('🎨', 3),
        ],
      ),
    );
  }

  Widget _buildFloatingEmoji(String emoji, int index) {
    return AnimatedBuilder(
      listenable: _bounceController,
      builder: (context, child) {
        final delay = index * 0.2;
        final value = _bounceController.value;
        final adjustedValue = (value - delay).clamp(0.0, 1.0);
        final bounceValue = adjustedValue == 0
            ? 0.0
            : (1 - (1 - adjustedValue) * (1 - adjustedValue));

        return Transform.translate(
          offset: Offset(0, -20 * bounceValue),
          child: Transform.scale(
            scale: 0.5 + 0.5 * bounceValue,
            child: Opacity(
              opacity: bounceValue,
              child: Text(
                emoji,
                style: const TextStyle(fontSize: 32),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBrandSection() {
    return ScaleTransition(
      scale: _bounceAnimation,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 品牌图标
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              gradient: kSunsetGradient,
              borderRadius: kRadiusXLarge,
              boxShadow: kShadowMedium,
            ),
            child: const Center(
              child: Text(
                '✨',
                style: TextStyle(fontSize: 40),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // 欢迎文字
          ShaderMask(
            shaderCallback: (bounds) => kSunsetGradient.createShader(bounds),
            child: const Text(
              '创建账号',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: Colors.white,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '注册 Toy AI，开启奇妙冒险之旅',
            style: kBodyMedium.copyWith(color: kTextSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildFormSection() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Container(
        decoration: BoxDecoration(
          color: kCardBg,
          borderRadius: kRadiusLarge,
          border: Border.all(color: kBorderLight),
          boxShadow: kShadowSmall,
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 用户名输入框
            _buildTextField(
              controller: _usernameController,
              label: '用户名',
              icon: Icons.person_rounded,
              hintText: '输入你的用户名',
            ),
            const SizedBox(height: 16),

            // 密码输入框
            _buildTextField(
              controller: _passwordController,
              label: '密码',
              icon: Icons.lock_rounded,
              hintText: '输入你的密码',
              obscure: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: kTextLight,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscurePassword = !_obscurePassword);
                },
              ),
            ),
            const SizedBox(height: 16),

            // 确认密码输入框
            _buildTextField(
              controller: _confirmController,
              label: '确认密码',
              icon: Icons.lock_rounded,
              hintText: '再次输入密码',
              obscure: _obscureConfirm,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: kTextLight,
                  size: 20,
                ),
                onPressed: () {
                  setState(() => _obscureConfirm = !_obscureConfirm);
                },
              ),
            ),

            // 错误信息
            if (_errorMessage != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: kError.withOpacity(0.1),
                  borderRadius: kRadiusSmall,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: kError, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(
                          color: kError,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 24),

            // 注册按钮
            _buildRegisterButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hintText,
    bool obscure = false,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: kLabelMedium,
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: kSurfaceLight,
            borderRadius: kRadiusMedium,
            border: Border.all(color: kBorderLight),
          ),
          child: TextField(
            controller: controller,
            obscureText: obscure,
            style: kBodyMedium,
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: kBodySmall.copyWith(color: kTextLight),
              prefixIcon: Container(
                margin: const EdgeInsets.only(left: 12, right: 8),
                child: Icon(icon, color: kPrimary, size: 20),
              ),
              suffixIcon: suffixIcon != null
                  ? Container(
                      margin: const EdgeInsets.only(right: 8),
                      child: suffixIcon,
                    )
                  : null,
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRegisterButton() {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        gradient: kPrimaryGradient,
        borderRadius: kRadiusMedium,
        boxShadow: kShadowMedium,
      ),
      child: ElevatedButton(
        onPressed: _isSubmitting ? null : _register,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          foregroundColor: kTextWhite,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: kRadiusMedium,
          ),
          textStyle: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: _isSubmitting
            ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : const Text('注册'),
      ),
    );
  }

  Widget _buildBottomSection() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Center(
        child: GestureDetector(
          onTap: () => widget.onGoLogin?.call(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            decoration: BoxDecoration(
              color: kPrimaryLight,
              borderRadius: kRadiusLarge,
            ),
            child: RichText(
              text: TextSpan(
                text: '已有账号？ ',
                style: kBodyMedium.copyWith(color: kTextSecondary),
                children: [
                  TextSpan(
                    text: '返回登录',
                    style: kLabelLarge.copyWith(color: kPrimary),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomDecoration() {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildFloatingEmoji('🦄', 4),
          _buildFloatingEmoji('🌈', 5),
          _buildFloatingEmoji('🎵', 6),
          _buildFloatingEmoji('💫', 7),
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
