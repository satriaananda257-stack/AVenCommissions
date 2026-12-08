import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class editPostPage extends StatelessWidget {
  final Map<String, dynamic> post;
  const editPostPage({super.key, required this.post});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1D2E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A1D2E),
        title: Text('Edit Post', style: GoogleFonts.poppins(color: Colors.white)),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: Text('Edit post coming soon', style: GoogleFonts.poppins(color: Colors.white54)),
      ),
    );
  }
}






