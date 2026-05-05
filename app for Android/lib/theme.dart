import 'package:flutter/material.dart';

// ==================== 活泼可爱主题 ====================

// 主色调 - 粉橙渐变系
const Color kPrimary = Color(0xFFFF6B9D); // 甜蜜粉
const Color kPrimaryDark = Color(0xFFE85585); // 深粉
const Color kPrimaryLight = Color(0xFFFFE5EE); // 浅粉
const Color kSecondary = Color(0xFFFF8A65); // 温暖橙
const Color kSecondaryLight = Color(0xFFFFE0D0); // 浅橙
const Color kAccent = Color(0xFFFFD54F); // 活力黄
const Color kAccentLight = Color(0xFFFFF8E1); // 浅黄

// 功能色
const Color kSuccess = Color(0xFF66BB6A); // 成功绿
const Color kWarning = Color(0xFFFFA726); // 警告橙
const Color kError = Color(0xFFEF5350); // 错误红
const Color kInfo = Color(0xFF42A5F5); // 信息蓝

// 文字色
const Color kTextPrimary = Color(0xFF2D2D2D); // 主文字
const Color kTextSecondary = Color(0xFF757575); // 次文字
const Color kTextLight = Color(0xFF9E9E9E); // 浅文字
const Color kTextWhite = Color(0xFFFFFFFF); // 白色文字

// 背景色
const Color kBg = Color(0xFFFFF8F0); // 温暖米白
const Color kBgLight = Color(0xFFFFFBF5); // 浅米白
const Color kBgDark = Color(0xFFF5F0E8); // 深米白

// 卡片色
const Color kCardBg = Color(0xFFFFFFFF); // 卡片白
const Color kCardBgLight = Color(0xFFFFFDF9); // 浅卡片

// 边框色
const Color kBorder = Color(0xFFFFE5D0); // 温暖边框
const Color kBorderLight = Color(0xFFFFF0E5); // 浅边框

// 表面色
const Color kSurface = Color(0xFFFFF5EB); // 温暖表面
const Color kSurfaceLight = Color(0xFFFFFAF5); // 浅表面

// ==================== 渐变定义 ====================

const LinearGradient kPrimaryGradient = LinearGradient(
  colors: [kPrimary, kSecondary],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kWarmGradient = LinearGradient(
  colors: [Color(0xFFFF9A9E), Color(0xFFFAD0C4)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kSunsetGradient = LinearGradient(
  colors: [Color(0xFFFF6B9D), Color(0xFFFF8A65), Color(0xFFFFD54F)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kSkyGradient = LinearGradient(
  colors: [Color(0xFF81D4FA), Color(0xFF4FC3F7)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

const LinearGradient kGrassGradient = LinearGradient(
  colors: [Color(0xFF81C784), Color(0xFF66BB6A)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

// ==================== 阴影定义 ====================

List<BoxShadow> kShadowSmall = [
  BoxShadow(
    color: kPrimary.withOpacity(0.1),
    blurRadius: 8,
    offset: const Offset(0, 2),
  ),
];

List<BoxShadow> kShadowMedium = [
  BoxShadow(
    color: kPrimary.withOpacity(0.15),
    blurRadius: 16,
    offset: const Offset(0, 4),
  ),
];

List<BoxShadow> kShadowLarge = [
  BoxShadow(
    color: kPrimary.withOpacity(0.2),
    blurRadius: 24,
    offset: const Offset(0, 8),
  ),
];

List<BoxShadow> kShadowColor = [
  BoxShadow(
    color: kSecondary.withOpacity(0.3),
    blurRadius: 16,
    offset: const Offset(0, 4),
  ),
];

// ==================== 圆角定义 ====================

const BorderRadius kRadiusSmall = BorderRadius.all(Radius.circular(8));
const BorderRadius kRadiusMedium = BorderRadius.all(Radius.circular(12));
const BorderRadius kRadiusLarge = BorderRadius.all(Radius.circular(16));
const BorderRadius kRadiusXLarge = BorderRadius.all(Radius.circular(24));
const BorderRadius kRadiusFull = BorderRadius.all(Radius.circular(999));

// ==================== 动画曲线 ====================

const Curve kBounceCurve = Curves.elasticOut;
const Curve kSmoothCurve = Curves.easeInOutCubic;
const Curve kFastCurve = Curves.easeOutCubic;

// ==================== 间距定义 ====================

const double kSpaceXs = 4;
const double kSpaceSm = 8;
const double kSpaceMd = 16;
const double kSpaceLg = 24;
const double kSpaceXl = 32;
const double kSpaceXxl = 48;

// ==================== 文字样式 ====================

const TextStyle kHeadingLarge = TextStyle(
  fontSize: 32,
  fontWeight: FontWeight.w800,
  color: kTextPrimary,
  letterSpacing: -0.5,
  height: 1.2,
);

const TextStyle kHeadingMedium = TextStyle(
  fontSize: 24,
  fontWeight: FontWeight.w700,
  color: kTextPrimary,
  letterSpacing: -0.3,
  height: 1.3,
);

const TextStyle kHeadingSmall = TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w700,
  color: kTextPrimary,
  height: 1.4,
);

const TextStyle kBodyLarge = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w500,
  color: kTextPrimary,
  height: 1.5,
);

const TextStyle kBodyMedium = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w400,
  color: kTextPrimary,
  height: 1.6,
);

const TextStyle kBodySmall = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w400,
  color: kTextSecondary,
  height: 1.5,
);

const TextStyle kLabelLarge = TextStyle(
  fontSize: 14,
  fontWeight: FontWeight.w600,
  color: kTextPrimary,
);

const TextStyle kLabelMedium = TextStyle(
  fontSize: 12,
  fontWeight: FontWeight.w600,
  color: kTextSecondary,
);

const TextStyle kLabelSmall = TextStyle(
  fontSize: 10,
  fontWeight: FontWeight.w600,
  color: kTextLight,
);

// ==================== 按钮样式 ====================

ButtonStyle kPrimaryButtonStyle = ElevatedButton.styleFrom(
  backgroundColor: kPrimary,
  foregroundColor: kTextWhite,
  elevation: 0,
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
  shape: RoundedRectangleBorder(
    borderRadius: kRadiusMedium,
  ),
  textStyle: const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  ),
);

ButtonStyle kSecondaryButtonStyle = ElevatedButton.styleFrom(
  backgroundColor: kPrimaryLight,
  foregroundColor: kPrimary,
  elevation: 0,
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
  shape: RoundedRectangleBorder(
    borderRadius: kRadiusMedium,
  ),
  textStyle: const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  ),
);

// ==================== 装饰元素 ====================

// 星星装饰
class StarDecoration extends StatelessWidget {
  final double size;
  final Color color;
  final double opacity;

  const StarDecoration({
    super.key,
    this.size = 16,
    this.color = kAccent,
    this.opacity = 0.6,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Icon(
        Icons.star_rounded,
        size: size,
        color: color,
      ),
    );
  }
}

// 圆点装饰
class DotDecoration extends StatelessWidget {
  final double size;
  final Color color;

  const DotDecoration({
    super.key,
    this.size = 8,
    this.color = kPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
      ),
    );
  }
}
