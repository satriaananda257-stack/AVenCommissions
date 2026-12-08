import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class detailPage extends StatelessWidget {
  final Map<String, dynamic> post;
  const detailPage({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1D2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1D2E),
        title: Text(post['title'] ?? 'Detail', style: GoogleFonts.poppins(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Text('Post detail coming soon', style: GoogleFonts.poppins(color: Colors.white54)),
      ),
    );
  }
}






