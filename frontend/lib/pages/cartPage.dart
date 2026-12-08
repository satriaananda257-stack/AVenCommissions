import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Dipakai di mobile sebagai full page, di desktop sebagai Dialog
class cartPage extends StatelessWidget {
  const cartPage({super.key});

  /// Panggil ini dari desktop untuk show popup
  static Future<void> showDesktopPopup(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 400,
          constraints: const BoxConstraints(maxHeight: 560),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2035),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const _CartContent(isPopup: true),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF13141F),
      body: SafeArea(child: _CartContent(isPopup: false)),
    );
  }
}

class _CartContent extends StatelessWidget {
  final bool isPopup;
  const _CartContent({required this.isPopup});

  // Dummy: kosong = true, ada item = false
  static const bool _isEmpty = true;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close, color: Colors.white, size: 22),
              ),
              const Spacer(),
              Text(
                'Baskets',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.receipt_long_outlined, size: 14, color: Colors.white70),
                label: Text('Orders',
                    style: GoogleFonts.poppins(color: Colors.white70, fontSize: 12)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white24),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                ),
              ),
            ],
          ),
        ),

        // Content
        Expanded(
          child: _isEmpty ? _buildEmpty(context) : _buildItems(),
        ),
      ],
    );
  }

  Widget _buildEmpty(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Illustration
            Image.asset(
              'assets/images/emptyCart.png',
              height: 180,
              errorBuilder: (_, e, s) => const SizedBox(
                height: 180,
                child: Center(
                  child: Icon(Icons.shopping_bag_outlined, size: 80, color: Colors.white24),
                ),
              ),
            ),
            const SizedBox(height: 20),

            Text(
              'Nothing in your basket yet',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),

            Text(
              'Once you add items from a store, your basket will appear here.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                color: Colors.white54,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 24),

            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white38),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              ),
              child: Text(
                'Start shopping',
                style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItems() {
    // Placeholder untuk kalau ada item
    return const Center(
      child: Text('Items here', style: TextStyle(color: Colors.white54)),
    );
  }
}






