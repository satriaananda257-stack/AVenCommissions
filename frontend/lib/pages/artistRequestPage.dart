import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../widgets/auth_dialog.dart';

class ArtistRequestPage extends StatefulWidget {
  const ArtistRequestPage({super.key});

  static Future<void> push(BuildContext context) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ArtistRequestPage()),
    );
  }

  static Future<void> showAsPopup(BuildContext context) =>
      ArtistRequestPage.push(context);

  @override
  State<ArtistRequestPage> createState() => _ArtistRequestPageState();
}

class _ArtistRequestPageState extends State<ArtistRequestPage> {
  bool _loading = false;

  static String get _base {
    if (kIsWeb) return 'http://localhost:5000/api/v1';
    return 'http://10.0.2.2:5000/api/v1';
  }

  Future<void> _upgradeToArtist() async {
    final user = AuthService.currentUser;

    if (user == null) {
      Navigator.pop(context);
      AuthDialog.showLogin(context);
      return;
    }

    if (user.role == 'artist') {
      _showSnack('Akun kamu sudah berstatus artist ✨', isError: false);
      return;
    }

    setState(() => _loading = true);

    try {
      final res = await http.post(
        Uri.parse('$_base/users/me/upgrade-to-artist'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${user.token}',
        },
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200 && data['success'] == true) {
        final updatedUser = data['data']['user'] as Map<String, dynamic>;
        AuthService.currentUser = AuthUser(
          id: updatedUser['id'] as int,
          username: updatedUser['username'] as String,
          email: updatedUser['email'] as String,
          role: updatedUser['role'] as String,
          profilePicture: updatedUser['profilePicture'] as String?,
          token: user.token,
        );
        if (!mounted) return;
        Navigator.pop(context);
        _showSnack('Selamat datang sebagai Artist! 🎨', isError: false);
      } else {
        _showSnack(data['message'] ?? 'Gagal upgrade role', isError: true);
      }
    } catch (_) {
      _showSnack('Tidak dapat terhubung ke server', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor:
            isError ? const Color(0xFFE53935) : const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── BUILD ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ══ SECTION 1 — Hero (bg hitam + bgArtistRequest) ══
            _buildHeroSection(),

            // ══ SECTION 2+ — Putih ══
            _buildMakeItEasyCommission(),
            _buildMakeItEasyManage(),
            _buildSupportProtection(),
            _buildFinalCTA(),
          ],
        ),
      ),
    );
  }

  // ── SECTION 1: Hero ───────────────────────────────────────
  Widget _buildHeroSection() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenH = MediaQuery.of(context).size.height;
        return SizedBox(
          height: screenH,
          child: Stack(
            children: [
              // ── Background forest image fills entire hero ──
              Positioned.fill(
                child: Image.asset(
                  'assets/images/bgArtistRequest.jpg',
                  fit: BoxFit.cover,
                  color: Colors.black.withValues(alpha: 0.52),
                  colorBlendMode: BlendMode.darken,
                ),
              ),

              // ── Character — absolute bottom-right, overlapping ──
              Positioned(
                right: -10,
                bottom: 60,
                child: Image.asset(
                  'assets/images/artistRequest.png',
                  height: screenH * 0.52,
                  fit: BoxFit.contain,
                ),
              ),

              // ── Foreground content ─────────────────────────
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top bar
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          Image.asset('assets/images/logo.png',
                              height: 36,
                              errorBuilder: (_, __, ___) => const Icon(
                                  Icons.brush,
                                  color: Color(0xFFB5FF3A),
                                  size: 28)),
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white
                                    .withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                  Icons.arrow_back_ios_new,
                                  color: Colors.white,
                                  size: 16),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Text content — left side only
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(24, 32, 180, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Commissions,\nshop, and so\nmuch more',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 30,
                              fontWeight: FontWeight.w900,
                              height: 1.15,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'A haven for your art and an all-in-one home for your art business - welcome home ♡',
                            style: GoogleFonts.poppins(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.55,
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            height: 46,
                            child: ElevatedButton(
                              onPressed:
                                  _loading ? null : _upgradeToArtist,
                              style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF6B3FA0),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(30)),
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 28),
                              ),
                              child: _loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white),
                                    )
                                  : Text(
                                      AuthService.currentUser?.role ==
                                              'artist'
                                          ? 'Already an Artist ✨'
                                          : 'Get started',
                                      style: GoogleFonts.poppins(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Role badges — bottom of hero, hitam solid
                    const Spacer(),
                    Container(
                      color: Colors.black,
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding:
                            const EdgeInsets.symmetric(horizontal: 24),
                        child: Row(
                          children: [
                            _heroBadge('All human artists– welcome',
                                italic: true),
                            _heroBadge('VTubers'),
                            _heroBadge('Furries'),
                            _heroBadge('Comics'),
                            _heroBadge('Voice'),
                            _heroBadge('Music'),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _heroBadge(String label, {bool italic = false}) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border:
            Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          color: Colors.white70,
          fontSize: 11,
          fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        ),
      ),
    );
  }

  // ── SECTION 2: Make it easy to commission ─────────────────
  Widget _buildMakeItEasyCommission() {
    return _lightSection(
      imagePath: 'assets/images/containerArtistRequest.png',
      title: 'Make it easy to\ncommission you',
      subtitle: 'Request without having to DM',
      bullets: [
        (true, 'All-in-one services (details + form)'),
        (true, 'Proposal system for custom quotes'),
        (true, 'Auto-converted currency display'),
      ],
      comingSoon: 'Portfolio folders',
      subtitle2: 'Show you off',
      bullets2: [
        (true, 'Commission-optimized portfolios'),
        (true, 'Verified reviews + media'),
        (true, 'Connected to global discovery'),
      ],
    );
  }

  // ── SECTION 3: Make it easy to manage ─────────────────────
  Widget _buildMakeItEasyManage() {
    return _lightSection(
      bgColor: const Color(0xFFF4F0FF),
      title: 'Make it easy for\nyou to manage',
      subtitle: 'Just like your current workflow…',
      bullets: [
        (true, 'Get requests and accept as you see fit'),
        (true, 'Upfront or milestone payments'),
        (true, 'Delivery + permanent file storage'),
      ],
      comingSoon: 'Advanced analytics',
      subtitle2: '… but with a little help',
      bullets2: [
        (true, 'Click to manage waitlist + reminders'),
        (true, 'Click to get notifs + notify followers'),
        (true, 'Dedicated commission-optimized DMs'),
        (true, 'Auto-synced work queue'),
      ],
    );
  }

  // ── SECTION 4: Support + protection ───────────────────────
  Widget _buildSupportProtection() {
    return _lightSection(
      bgColor: const Color(0xFF1A1D2E),
      isDark: true,
      title: 'Support +\nprotection',
      subtitle: "We've got your back",
      bullets: [
        (true, 'Mediate conflicts + enforce your ToS / proposal'),
        (true, 'Provide proof for chargeback claims'),
        (true, 'No chargeback fees on VGen Payments'),
        (true, 'Client reviews (not publicly visible)'),
      ],
      comingSoon: 'Advanced ToS Templates',
      subtitle2: 'Punish bad actors',
      bullets2: [
        (true, 'Track down ghosters'),
        (true, 'Across-platform bans'),
      ],
    );
  }

  Widget _lightSection({
    String? imagePath,
    Color bgColor = Colors.white,
    bool isDark = false,
    required String title,
    required String subtitle,
    required List<(bool, String)> bullets,
    String? comingSoon,
    String? subtitle2,
    List<(bool, String)>? bullets2,
  }) {
    final titleColor = isDark ? Colors.white : Colors.black87;
    final subtitleColor =
        isDark ? Colors.white54 : Colors.black45;
    final textColor =
        isDark ? Colors.white70 : Colors.black87;
    final checkColor =
        isDark ? const Color(0xFFB5FF3A) : const Color(0xFF6B3FA0);
    final comingSoonColor =
        isDark ? Colors.white30 : Colors.black38;

    return Container(
      color: bgColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imagePath != null)
            Image.asset(imagePath,
                width: double.infinity, fit: BoxFit.cover),

          Padding(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: GoogleFonts.poppins(
                        color: titleColor,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        height: 1.2)),
                const SizedBox(height: 16),

                Text(subtitle,
                    style: GoogleFonts.poppins(
                        color: subtitleColor, fontSize: 12)),
                const SizedBox(height: 8),
                ...bullets.map((b) => _bulletRow(
                    b.$2, b.$1, textColor, checkColor)),

                if (comingSoon != null) ...[
                  const SizedBox(height: 8),
                  Text('COMING SOON | $comingSoon',
                      style: GoogleFonts.poppins(
                          color: comingSoonColor,
                          fontSize: 10,
                          fontStyle: FontStyle.italic)),
                ],

                if (subtitle2 != null) ...[
                  const SizedBox(height: 20),
                  Text(subtitle2,
                      style: GoogleFonts.poppins(
                          color: subtitleColor, fontSize: 12)),
                  const SizedBox(height: 8),
                  ...(bullets2 ?? []).map((b) => _bulletRow(
                      b.$2, b.$1, textColor, checkColor)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bulletRow(
      String text, bool check, Color textColor, Color checkColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
              check ? Icons.check_circle : Icons.cancel_outlined,
              color: check ? checkColor : textColor.withValues(alpha: 0.3),
              size: 15,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style: GoogleFonts.poppins(
                    color: textColor, fontSize: 12.5, height: 1.5)),
          ),
        ],
      ),
    );
  }

  // ── SECTION 5: Final CTA ──────────────────────────────────
  Widget _buildFinalCTA() {
    final alreadyArtist =
        AuthService.currentUser?.role == 'artist';

    return Container(
      color: const Color(0xFF0D0E18),
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 48),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            'We dream of a world brought\nto life by art.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Join our growing community of artists, clients,\nand friends.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
                color: Colors.white54, fontSize: 13, height: 1.5),
          ),
          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _loading ? null : _upgradeToArtist,
              style: ElevatedButton.styleFrom(
                backgroundColor: alreadyArtist
                    ? const Color(0xFF2C2D3E)
                    : const Color(0xFF6B3FA0),
                foregroundColor: Colors.white,
                disabledBackgroundColor: const Color(0xFF2C2D3E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.white),
                    )
                  : Text(
                      alreadyArtist
                          ? 'Already an Artist ✨'
                          : 'Get started',
                      style: GoogleFonts.poppins(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
          const SizedBox(height: 24),

          // Footer links
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 20,
            runSpacing: 6,
            children: [
              _footerLink('Portfolio holders'),
              _footerLink('Privacy policy'),
              _footerLink('Terms of service'),
            ],
          ),
          const SizedBox(height: 20),

          // Social icons
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _socialIcon(Icons.ac_unit, 'Twitter'),
              _socialIcon(Icons.discord, 'Discord'),
              _socialIcon(Icons.music_note, 'TikTok'),
              _socialIcon(Icons.camera_alt, 'Instagram'),
              _socialIcon(Icons.play_circle_fill, 'YouTube'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _footerLink(String text) => Text(text,
      style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11));

  Widget _socialIcon(IconData icon, String tooltip) => Tooltip(
        message: tooltip,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Icon(icon, color: Colors.white38, size: 22),
        ),
      );
}
