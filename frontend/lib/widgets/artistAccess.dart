import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../pages/artistHomePage.dart';
import '../pages/artistRequestPage.dart';
import '../widgets/auth_dialog.dart';

/// Bottom sheet menu utama — muncul saat icon container (index 0) ditekan.
class AppMenuSheet extends StatelessWidget {
  const AppMenuSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const AppMenuSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;
    final isArtist = user?.role == 'artist';

    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF1A1D2E),
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          Text('Menu',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18)),
          const SizedBox(height: 16),
          const Divider(color: Colors.white10),
          const SizedBox(height: 8),

          if (isArtist)
            _MenuTile(
              icon: Icons.palette_outlined,
              title: 'Artist Dashboard',
              subtitle: 'Kelola services dan pesanan kamu',
              accent: const Color(0xFFB5FF3A),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const artistHomePage()),
                );
              },
            )
          else
            _ArtistAccessTile(user: user),

          const SizedBox(height: 8),
          const Divider(color: Colors.white10),
          const SizedBox(height: 8),

          // Info section
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF252840),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.info_outline,
                        color: Color(0xFFB5FF3A), size: 18),
                    const SizedBox(width: 8),
                    Text('Tentang Artist Access',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Sebagai artist, kamu bisa membuat services, menerima commissions, dan mengelola proses pengerjaan langsung dari dashboard.',
                  style: GoogleFonts.poppins(
                      color: Colors.white54, fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),

          // Tombol "I want to become an Artist"
          if (!isArtist)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    ArtistRequestPage.push(context);
                  },
                  icon: const Icon(Icons.brush_outlined, size: 18),
                  label: Text(
                    'I want to become an Artist',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB5FF3A),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

/// Tile khusus untuk non-artist — hanya navigasi, tidak bisa upgrade sendiri
class _ArtistAccessTile extends StatelessWidget {
  final AuthUser? user;
  const _ArtistAccessTile({this.user});

  @override
  Widget build(BuildContext context) {
    if (user == null) {
      // Belum login
      return _MenuTile(
        icon: Icons.palette_outlined,
        title: 'Artist Access',
        subtitle: 'Login terlebih dahulu untuk mendaftar',
        accent: const Color(0xFFB5FF3A),
        onTap: () {
          Navigator.pop(context);
          AuthDialog.showLogin(context);
        },
      );
    }

    // Sudah login tapi bukan artist — arahkan ke halaman info/form request
    return _MenuTile(
      icon: Icons.palette_outlined,
      title: 'Daftar Jadi Artist',
      subtitle: 'Lihat cara & syarat menjadi artist',
      accent: const Color(0xFFB5FF3A),
      onTap: () {
        Navigator.pop(context);
        ArtistRequestPage.push(context);
      },
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? accent;

  const _MenuTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.accent,
  });

  @override
  Widget build(BuildContext context) {
    final color = accent ?? Colors.white70;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                  Text(subtitle,
                      style: GoogleFonts.poppins(
                          color: Colors.white54, fontSize: 11)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: color, size: 20),
          ],
        ),
      ),
    );
  }
}






