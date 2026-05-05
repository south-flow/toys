import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PlaceholderPage extends StatelessWidget {
  final String title;
  final Color color;
  const PlaceholderPage({super.key, required this.title, required this.color});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: color.withOpacity(.08),
      appBar: AppBar(
        backgroundColor: color,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(title, style: GoogleFonts.nunito(fontWeight: FontWeight.w900, color: Colors.white)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.construction_rounded, size: 72, color: color.withOpacity(.4)),
            const SizedBox(height: 20),
            Text('$title 页面', style: GoogleFonts.nunito(fontSize: 24, fontWeight: FontWeight.w900, color: color.withOpacity(.7))),
            const SizedBox(height: 8),
            Text('即将上线，敬请期待 ✨', style: GoogleFonts.nunito(fontSize: 15, color: Colors.grey.shade500)),
          ],
        ),
      ),
    );
  }
}
