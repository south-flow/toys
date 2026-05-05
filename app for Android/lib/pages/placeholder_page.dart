import 'package:flutter/material.dart';
import '../theme.dart';

class PlaceholderPage extends StatefulWidget {
  final String title;
  final Color? color;
  const PlaceholderPage({super.key, required this.title, this.color});

  @override
  State<PlaceholderPage> createState() => _PlaceholderPageState();
}

class _PlaceholderPageState extends State<PlaceholderPage> with SingleTickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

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
    _bounceController.dispose();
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
          widget.title,
          style: kHeadingSmall,
        ),
      ),
      body: Center(
        child: ScaleTransition(
          scale: _bounceAnimation,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: kSunsetGradient,
                  borderRadius: kRadiusXLarge,
                  boxShadow: kShadowLarge,
                ),
                child: const Center(
                  child: Text('🚀', style: TextStyle(fontSize: 50)),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                widget.title,
                style: kHeadingMedium,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                decoration: BoxDecoration(
                  color: kAccentLight,
                  borderRadius: kRadiusLarge,
                  border: Border.all(color: kAccent.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('✨', style: TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Text(
                      '即将上线，敬请期待',
                      style: kBodyMedium.copyWith(
                        color: kSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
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
                    Text('🔔', style: TextStyle(fontSize: 18)),
                    SizedBox(width: 8),
                    Text(
                      '通知我',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
