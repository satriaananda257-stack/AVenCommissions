import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/auth_service.dart';
import '../widgets/auth_dialog.dart';
import 'commisRequestPage.dart';
import 'artistRequestPage.dart';
import 'editProfilePage.dart';

class accountPage extends StatefulWidget {
  const accountPage({super.key});

  @override
  State<accountPage> createState() => _accountPageState();
}

class _accountPageState extends State<accountPage> {
  int _selectedTheme = 2; // 0: light, 1: dark, 2: system

  @override
  void initState() {
    super.initState();
    AuthService.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthService.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFF12131A), // Latar belakang gelap
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(),
            Expanded(
              child: user == null ? _buildNotLoggedIn() : _buildProfile(user),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TOP BAR (X dan Gear) ─────────────────────────────────
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white, size: 28),
            onPressed: () => Navigator.pop(context),
          ),
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFF262736),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: const Icon(Icons.settings, color: Colors.white70, size: 22),
              onPressed: () {},
            ),
          ),
        ],
      ),
    );
  }

  // ─── NOT LOGGED IN ─────────────────────────────────────────
  Widget _buildNotLoggedIn() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.person_outline, color: Colors.white24, size: 72),
            const SizedBox(height: 16),
            Text(
              'You\'re not logged in',
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              'Log in to see your account details',
              style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => AuthDialog.showLogin(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB5FF3A),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
              ),
              child: Text('Log in',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700, fontSize: 14)),
            ),
          ],
        ),
      ),
    );
  }

  // ─── PROFIL UTAMA ──────────────────────────────────────────
  Widget _buildProfile(AuthUser user) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      children: [
        // Header Profil
        GestureDetector(
          onTap: () async {
            final updated = await EditProfilePage.push(context);
            if (updated == true && mounted) setState(() {});
          },
          child: Row(
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: Colors.grey[300],
                backgroundImage: user.profilePicture != null
                    ? NetworkImage(user.profilePicture!)
                    : null,
                child: user.profilePicture == null
                    ? Image.asset('assets/images/guestProfile.png', fit: BoxFit.cover,
                        errorBuilder: (_, e, s) => const Icon(Icons.person, color: Colors.white54, size: 36))
                    : null,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user.username,
                        style: GoogleFonts.poppins(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text('@${user.username}',
                        style: GoogleFonts.poppins(color: Colors.white54, fontSize: 14)),
                    const SizedBox(height: 4),
                    Text('Edit profile',
                        style: GoogleFonts.poppins(
                            color: const Color(0xFFB5FF3A),
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white54, size: 24),
            ],
          ),
        ),
        const SizedBox(height: 24),

        // My Requests Card
        _buildSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('My requests', style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
                  Row(
                    children: [
                      Text('See all', style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
                      const Icon(Icons.chevron_right, color: Colors.white54, size: 18),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildRequestIcon(Icons.star_border, 'Attention'),
                  _buildRequestIcon(Icons.hourglass_empty, 'Pending'),
                  _buildRequestIcon(Icons.check_circle_outline, 'Accepted'),
                  _buildRequestIcon(Icons.card_giftcard, 'Completed'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // List Tiles
        _buildListTile('My orders', onTap: () {
          CommisRequestPage.showAsPopup(context);
        }),
        const SizedBox(height: 12),
        _buildListTile('Characters'),
        const SizedBox(height: 12),
        _buildListTile('Liked'),
        const SizedBox(height: 12),

        // Get Help Card
        _buildSectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Get help', style: GoogleFonts.poppins(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildHelpIcon(Icons.help_outline, 'FAQs'),
                  _buildHelpIcon(Icons.discord, 'Create ticket'), // Ikon discord
                  _buildHelpIcon(Icons.email_outlined, 'Email'),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Tombol Unlock artist access
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => ArtistRequestPage.showAsPopup(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2C2D3E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
            ),
            child: Text('Unlock artist access', style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 12),

        // Toggle Theme
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: const Color(0xFF2C2D3E),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildThemeToggle(Icons.wb_sunny_outlined, 0),
              _buildThemeToggle(Icons.nightlight_round, 1),
              _buildThemeToggle(null, 2, label: 'System'),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Content preference
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2C2D3E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
            ),
            child: Text('Content preference', style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 12),

        // Log out
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () async {
              await AuthService.logout();
              if (mounted) Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2C2D3E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
              padding: const EdgeInsets.symmetric(vertical: 16),
              elevation: 0,
            ),
            child: Text('Log out', style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(height: 32),

        // Social Icons
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSocialIcon(Icons.ac_unit, 'Twitter'),
            const SizedBox(width: 24),
            _buildSocialIcon(Icons.discord, 'Discord'),
            const SizedBox(width: 24),
            _buildSocialIcon(Icons.music_note, 'TikTok'),
            const SizedBox(width: 24),
            _buildSocialIcon(Icons.camera_alt, 'Instagram'),
            const SizedBox(width: 24),
            _buildSocialIcon(Icons.play_circle_fill, 'YouTube'),
          ],
        ),
        const SizedBox(height: 24),

        // Footer Links
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildFooterLink('About us'),
            const SizedBox(width: 20),
            _buildFooterLink('Terms of service'),
            const SizedBox(width: 20),
            _buildFooterLink('Privacy policy'),
          ],
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  // ─── HELPER WIDGETS ────────────────────────────────────────

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF262736),
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }

  Widget _buildRequestIcon(IconData icon, String label) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white24, width: 1),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(height: 6),
        Text(label, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Widget _buildHelpIcon(IconData icon, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 24),
        const SizedBox(height: 6),
        Text(label, style: GoogleFonts.poppins(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Widget _buildListTile(String title, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFF262736),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: GoogleFonts.poppins(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
            Row(
              children: [
                Text('See all', style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
                const SizedBox(width: 4),
                const Icon(Icons.chevron_right, color: Colors.white54, size: 18),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeToggle(IconData? icon, int index, {String? label}) {
    final isSelected = _selectedTheme == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTheme = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(30),
        ),
        child: icon != null
            ? Icon(icon, color: isSelected ? Colors.black : Colors.white70, size: 20)
            : Text(label ?? '', style: GoogleFonts.poppins(color: isSelected ? Colors.black : Colors.white70, fontSize: 14, fontWeight: FontWeight.w500)),
      ),
    );
  }

  Widget _buildSocialIcon(IconData icon, String tooltip) {
    return Tooltip(
      message: tooltip,
      child: Icon(icon, color: Colors.white54, size: 24),
    );
  }

  Widget _buildFooterLink(String text) {
    return Text(text, style: GoogleFonts.poppins(color: Colors.white38, fontSize: 13));
  }
}





