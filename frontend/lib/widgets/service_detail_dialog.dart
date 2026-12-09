import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../utils/auth_guard.dart';
import '../pages/orderServicesPages.dart';
import '../pages/detailAccountPage.dart';

class ServiceDetailDialog extends StatefulWidget {
  final Map<String, dynamic> service;

  const ServiceDetailDialog({super.key, required this.service});

  static Future<void> show(BuildContext context, Map<String, dynamic> service) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    if (isDesktop) {
      return showDialog(
        context: context,
        barrierColor: Colors.black.withValues(alpha: 0.85),
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20), // Margin tipis di luar
          child: Container(
            constraints: const BoxConstraints(maxWidth: 1300, maxHeight: 800), // Diperbesar
            child: ServiceDetailDialog(service: service),
          ),
        ),
      );
    } else {
      return showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => DraggableScrollableSheet(
          initialChildSize: 0.95,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, controller) => Container(
            decoration: const BoxDecoration(
              color: Color(0xFF1E2035),
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: ServiceDetailDialog(service: service),
          ),
        ),
      );
    }
  }

  @override
  State<ServiceDetailDialog> createState() => _ServiceDetailDialogState();
}

class _ServiceDetailDialogState extends State<ServiceDetailDialog> {
  bool _isFavorite = false;

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final service = widget.service;

    final title = service['title'] as String? ?? 'Halfbody for BBtheBibio (TH)';
    final artistUsername = service['artistUsername'] as String? ?? 'KuroXer';
    final description = service['description'] as String? ?? 'One of my YCHs done from toyhouse!';
    final categoryName = service['categoryName'] as String? ?? 'Illustration';
    final thumbnail = service['thumbnail'] as String?;

    if (isDesktop) {
      return _buildDesktopLayout(title, artistUsername, description, categoryName, thumbnail);
    }
    return _buildMobileLayout(title, artistUsername, description, categoryName, thumbnail);
  }

  // ─── DESKTOP ────────────────────────────────────────────
  Widget _buildDesktopLayout(String title, String artist, String desc,
      String category, String? thumbnail) {
    return Stack(
      children: [
        // ─── MAIN DIALOG CONTENT ───
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ─── LEFT: IMAGE (ZOOM) ───
            Expanded(
              flex: 7, // Porsi gambar jauh lebih besar (sekitar 65%)
              child: ClipRRect(
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(16)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    thumbnail != null
                        ? Image.network(
                            thumbnail, 
                            fit: BoxFit.cover,
                            errorBuilder: (_, e, s) => _imagePlaceholder())
                        : _imagePlaceholder(),
                    
                    // Panah Kiri
                    Positioned(
                      left: 16, top: 0, bottom: 0,
                      child: Center(child: _ArrowBtn(icon: Icons.chevron_left, onTap: () {})),
                    ),
                  ],
                ),
              ),
            ),

            // ─── RIGHT: INFO PANEL ───
            Expanded(
              flex: 4, // Porsi panel kanan (sekitar 35%)
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFF1E2035), // Warna dark blue panel
                  borderRadius: BorderRadius.horizontal(right: Radius.circular(16)),
                ),
                child: Stack(
                  children: [
                    // Scrollable Content
                    Scrollbar(
                      thumbVisibility: true,
                      thickness: 8,
                      radius: const Radius.circular(4),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(32, 60, 32, 32),
                        child: _buildInfoContent(title, artist, desc, category),
                      ),
                    ),
                    
                    // Tombol Titik Tiga di Kanan Atas
                    Positioned(
                      top: 16, right: 24,
                      child: GestureDetector(
                        onTap: () {},
                        child: const Icon(Icons.more_horiz, color: Colors.white70, size: 28),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // ─── FLOATING CLOSE BUTTON (KIRI ATAS) ───
        Positioned(
          top: 16, left: 16,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.close, color: Colors.white, size: 32),
          ),
        ),
      ],
    );
  }

  // ─── MOBILE ─────────────────────────────────────────────
  Widget _buildMobileLayout(String title, String artist, String desc,
      String category, String? thumbnail) {
    return Column(
      children: [
        // Drag Handle
        Center(
          child: Container(
            margin: const EdgeInsets.only(top: 10, bottom: 4),
            width: 36, height: 4,
            decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        // Top Buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close, color: Colors.white, size: 24),
              ),
              const Spacer(),
              const Icon(Icons.more_horiz, color: Colors.white54, size: 24),
            ],
          ),
        ),
        // Content
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 4 / 3,
                    child: thumbnail != null
                        ? Image.network(thumbnail, fit: BoxFit.cover,
                            errorBuilder: (_, e, s) => _imagePlaceholder())
                        : _imagePlaceholder(),
                  ),
                ),
                const SizedBox(height: 24),
                _buildInfoContent(title, artist, desc, category),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── SHARED INFO CONTENT ───
  Widget _buildInfoContent(String title, String artist, String desc, String category) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Artist Row & Follow Button
        Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xFF33354A),
              child: Text(artist.isNotEmpty ? artist[0].toUpperCase() : '?',
                  style: GoogleFonts.poppins(color: Colors.white, fontSize: 16)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GestureDetector(
                onTap: () {
                  final artistId = widget.service['artistId'] as int?;
                  if (artistId != null) {
                    Navigator.pop(context);
                    DetailAccountPage.push(context,
                        artistId: artistId, artistUsername: artist);
                  }
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(artist, style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
                        const SizedBox(width: 6),
                        const Icon(Icons.verified, color: Colors.blue, size: 14),
                        const SizedBox(width: 4),
                        const Icon(Icons.verified, color: Colors.purple, size: 14),
                      ],
                    ),
                    Text('@$artist', style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
                  ],
                ),
              ),
            ),
            // Follow Button
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF33354A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('Follow', style: GoogleFonts.poppins(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500)),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // 2. Title
        Text(title, style: GoogleFonts.poppins(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700, height: 1.2)),
        const SizedBox(height: 16),

        // 3. Heart Icon
        GestureDetector(
          onTap: () => setState(() => _isFavorite = !_isFavorite),
          child: Icon(
            _isFavorite ? Icons.favorite : Icons.favorite_border,
            color: _isFavorite ? Colors.redAccent : Colors.white,
            size: 28,
          ),
        ),
        const SizedBox(height: 24),

        // 4. Divider & Link
        const Divider(color: Colors.white12, height: 1),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: () => requireAuth(context, () {
            Navigator.pop(context);
            OrderServicesPage.push(context, widget.service);
          }),
          child: Row(
            children: [
              Text('Commission me for something similar ',
                  style: GoogleFonts.poppins(color: const Color(0xFFB5FF3A), fontSize: 14, fontWeight: FontWeight.w500)),
              const Icon(Icons.arrow_forward, color: Color(0xFFB5FF3A), size: 16),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Divider(color: Colors.white12, height: 1),
        const SizedBox(height: 16),

        // 5. Description
        Text(desc, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 14, height: 1.6)),
        const SizedBox(height: 24),

        // 6. Divider & Tags
        const Divider(color: Colors.white12, height: 1),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10, runSpacing: 10,
          children: [
            _Tag(label: 'anthro'),
            _Tag(label: 'halfbody'),
            _Tag(label: 'thigh up'),
            _Tag(label: 'oc'),
            _Tag(label: 'furry'),
          ],
        ),
        const SizedBox(height: 24),

        // 7. Stats (Views & Likes)
        Row(
          children: [
            const Icon(Icons.remove_red_eye_outlined, color: Colors.white54, size: 18),
            const SizedBox(width: 8),
            Text('23.5K', style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
            const SizedBox(width: 24),
            const Icon(Icons.favorite_border, color: Colors.white54, size: 18),
            const SizedBox(width: 8),
            Text('106', style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 20),

        // 8. Published Date
        Text('Published Nov 22, 2026', style: GoogleFonts.poppins(color: Colors.white38, fontSize: 13)),
      ],
    );
  }

  Widget _imagePlaceholder() => Container(
    color: const Color(0xFF1E2035),
    child: const Center(child: Icon(Icons.image_outlined, color: Colors.white12, size: 64)),
  );
}

// ─── SUPPORTING WIDGETS ───

class _ArrowBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _ArrowBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.4), 
          shape: BoxShape.circle
        ),
        child: Icon(icon, color: Colors.white, size: 28),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final String label;
  const _Tag({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF33354A), // Warna abu-abu kebiruan sesuai gambar
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13)),
    );
  }
}





