import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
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
            // User sudah artist — langsung ke dashboard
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
            // Belum artist — tampil pilihan upgrade atau login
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
                    ArtistRequestPage.showAsPopup(context);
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

/// Tile khusus untuk non-artist — handle upgrade atau login
class _ArtistAccessTile extends StatefulWidget {
  final AuthUser? user;
  const _ArtistAccessTile({this.user});

  @override
  State<_ArtistAccessTile> createState() => _ArtistAccessTileState();
}

class _ArtistAccessTileState extends State<_ArtistAccessTile> {
  bool _loading = false;

  String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'http://10.0.2.2:5000/api/v1';

  Future<void> _upgrade() async {
    final token = widget.user?.token;
    if (token == null) return;

    setState(() => _loading = true);
    try {
      final res = await http.post(
        Uri.parse('$_base/users/me/upgrade-to-artist'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200 && data['success'] == true) {
        // Update role di AuthService.currentUser tanpa logout
        final u = widget.user!;
        AuthService.currentUser = AuthUser(
          id: u.id,
          username: u.username,
          email: u.email,
          role: 'artist',
          profilePicture: u.profilePicture,
          token: u.token,
        );

        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Selamat! Akun kamu sekarang berstatus Artist.',
                  style: GoogleFonts.poppins()),
              backgroundColor: const Color(0xFF4CAF50),
            ),
          );
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const artistHomePage()),
          );
        }
      } else if (res.statusCode == 409) {
        // Sudah artist
        if (mounted) {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const artistHomePage()),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  data['message'] as String? ?? 'Gagal upgrade akun.',
                  style: GoogleFonts.poppins()),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tidak dapat terhubung ke server.',
                style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.user == null) {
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

    // Sudah login tapi bukan artist — tawari upgrade
    return GestureDetector(
      onTap: _loading ? null : _upgrade,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFB5FF3A).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
              color: const Color(0xFFB5FF3A).withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFB5FF3A).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: _loading
                  ? const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Color(0xFFB5FF3A)),
                      ),
                    )
                  : const Icon(Icons.palette_outlined,
                      color: Color(0xFFB5FF3A), size: 20),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Daftar Jadi Artist',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14)),
                  Text('Upgrade akun kamu sekarang, gratis',
                      style: GoogleFonts.poppins(
                          color: Colors.white54, fontSize: 11)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right,
                color: Color(0xFFB5FF3A), size: 20),
          ],
        ),
      ),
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
