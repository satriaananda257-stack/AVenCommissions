import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../utils/currency_format.dart';
import '../widgets/service_detail_dialog.dart';

class DetailAccountPage extends StatefulWidget {
  final int artistId;
  final String artistUsername;

  const DetailAccountPage({
    super.key,
    required this.artistId,
    required this.artistUsername,
  });

  static Future<void> push(
    BuildContext context, {
    required int artistId,
    required String artistUsername,
  }) {
    return Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailAccountPage(
          artistId: artistId,
          artistUsername: artistUsername,
        ),
      ),
    );
  }

  @override
  State<DetailAccountPage> createState() => _DetailAccountPageState();
}

class _DetailAccountPageState extends State<DetailAccountPage> {
  static String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _artistProfile;
  List<Map<String, dynamic>> _services = [];
  bool _followed = false;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Fetch artist profile
      final profileRes = await http.get(
        Uri.parse('$_base/users/${widget.artistId}'),
      ).timeout(const Duration(seconds: 10));

      // Fetch services
      final servicesRes = await http.get(
        Uri.parse('$_base/services'),
      ).timeout(const Duration(seconds: 10));

      if (servicesRes.statusCode == 200) {
        final sData = jsonDecode(servicesRes.body) as Map<String, dynamic>;
        final all = (sData['data']['services'] as List).cast<Map<String, dynamic>>();
        final mine = all.where((s) => s['artistId'] == widget.artistId).toList();

        Map<String, dynamic>? artistProfile;
        if (profileRes.statusCode == 200) {
          final pData = jsonDecode(profileRes.body) as Map<String, dynamic>;
          artistProfile = pData['data']['user'] as Map<String, dynamic>?;
        }

        setState(() {
          _artistProfile = artistProfile;
          _services = mine;
          _loading = false;
        });
      } else {
        setState(() {
          _error = 'Failed to load profile.';
          _loading = false;
        });
      }
    } catch (_) {
      setState(() {
        _error = 'Cannot connect to server.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF12131A),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFB5FF3A)))
          : _error != null
              ? _buildError()
              : _buildContent(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, color: Colors.white38, size: 48),
          const SizedBox(height: 16),
          Text(_error!,
              style: GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _fetchData,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB5FF3A),
              foregroundColor: Colors.black,
            ),
            child: Text('Try again',
                style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final username = _artistProfile?['username'] as String? ?? widget.artistUsername;
    final profilePicture = _artistProfile?['profilePicture'] as String?;
    final initial = username.isNotEmpty ? username[0].toUpperCase() : '?';
    final artistData = _artistProfile?['artistProfile'] as Map<String, dynamic>?;
    final bio = artistData?['bio'] as String? ?? 'Digital Artist · Commission Open';
    final bannerImage = artistData?['bannerImage'] as String?;
    final portfolioUrl = artistData?['portfolioUrl'] as String?;

    return CustomScrollView(
      slivers: [
        // ── App bar + Banner ──────────────────────────────
        SliverAppBar(
          expandedHeight: 220,
          pinned: true,
          backgroundColor: const Color(0xFF12131A),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          flexibleSpace: FlexibleSpaceBar(
            background: Stack(
              fit: StackFit.expand,
              children: [
                // Banner image or gradient fallback
                bannerImage != null
                    ? Image.network(bannerImage,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _gradientBanner())
                    : _gradientBanner(),
                // Dark overlay at bottom — dihapus, tidak perlu gradient transparan
              ],
            ),
          ),
        ),

        // ── Profile info ──────────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar + Follow row (tidak overlap banner)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Avatar dengan border putih
                    Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: const Color(0xFF12131A), width: 3),
                      ),
                      child: ClipOval(
                        child: profilePicture != null
                            ? Image.network(profilePicture,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Image.asset(
                                    'assets/images/guestProfile.png',
                                    fit: BoxFit.cover))
                            : Image.asset('assets/images/guestProfile.png',
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Container(
                                      color: const Color(0xFF33354A),
                                      child: Center(
                                        child: Text(initial,
                                            style: GoogleFonts.poppins(
                                                color: Colors.white,
                                                fontSize: 32,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                    )),
                      ),
                    ),
                    const Spacer(),
                    // Follow button
                    GestureDetector(
                      onTap: () => setState(() => _followed = !_followed),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 28, vertical: 12),
                        decoration: BoxDecoration(
                          color: _followed
                              ? const Color(0xFF2C2D3E)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          _followed ? 'Following' : 'Follow',
                          style: GoogleFonts.poppins(
                            color:
                                _followed ? Colors.white70 : Colors.black,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                      // Name + badges
                      Row(
                        children: [
                          Text(
                            username,
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(width: 6),
                          const Icon(Icons.verified,
                              color: Colors.blue, size: 18),
                          const SizedBox(width: 4),
                          const Icon(Icons.verified,
                              color: Colors.purple, size: 18),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '@$username',
                        style: GoogleFonts.poppins(
                            color: Colors.white38, fontSize: 13),
                      ),
                      const SizedBox(height: 10),

                      // Bio
                      Text(
                        bio,
                        style: GoogleFonts.poppins(
                            color: Colors.white70, fontSize: 13, height: 1.5),
                      ),
                      if (portfolioUrl != null && portfolioUrl.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.link, color: Color(0xFFB5FF3A), size: 14),
                            const SizedBox(width: 4),
                            Text(
                              portfolioUrl,
                              style: GoogleFonts.poppins(
                                  color: const Color(0xFFB5FF3A),
                                  fontSize: 12,
                                  decoration: TextDecoration.underline),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () {},
                        child: Text(
                          'About me >',
                          style: GoogleFonts.poppins(
                              color: const Color(0xFFB5FF3A), fontSize: 13),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Stats row
                      Row(
                        children: [
                          _statChip(Icons.star_rounded, '5.0',
                              '(${_services.length} services)', const Color(0xFFFFD700)),
                          const SizedBox(width: 10),
                          _statChip(Icons.check_circle_outline, '100%',
                              'On-time', const Color(0xFF4CAF50)),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Divider(color: Colors.white10),
              ],
            ),
          ),
        ),

        // ── Services header ───────────────────────────────
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(
              'Services',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700),
            ),
          ),
        ),

        // ── Services grid ─────────────────────────────────
        _services.isEmpty
            ? SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(Icons.palette_outlined,
                            color: Colors.white24, size: 48),
                        const SizedBox(height: 12),
                        Text('No services yet',
                            style: GoogleFonts.poppins(
                                color: Colors.white38, fontSize: 14)),
                      ],
                    ),
                  ),
                ),
              )
            : SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _ServiceCard(
                      service: _services[i],
                      onTap: () => ServiceDetailDialog.show(ctx, _services[i]),
                    ),
                    childCount: _services.length,
                  ),
                  gridDelegate:
                      const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.65,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                ),
              ),
      ],
    );
  }

  Widget _gradientBanner() => Image.asset(
        'assets/images/guestBanner.webp',
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF2A1A4E), Color(0xFF1A2A4E), Color(0xFF12131A)],
            ),
          ),
        ),
      );

  Widget _statChip(
      IconData icon, String value, String label, Color color) {
    return GestureDetector(
      onTap: () {},
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1F2E),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(width: 5),
            Text(value,
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            const SizedBox(width: 4),
            Text(label,
                style: GoogleFonts.poppins(
                    color: Colors.white38, fontSize: 11)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: Colors.white24, size: 14),
          ],
        ),
      ),
    );
  }
}

// ── Service Card ──────────────────────────────────────────
class _ServiceCard extends StatelessWidget {
  final Map<String, dynamic> service;
  final VoidCallback onTap;

  const _ServiceCard({required this.service, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final title = service['title'] as String? ?? '';
    final price = service['price']?.toString() ?? '0';
    final thumbnail = service['thumbnail'] as String?;
    final category = service['categoryName'] as String? ?? '';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1F2E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14)),
                child: thumbnail != null
                    ? Image.network(
                        thumbnail,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        errorBuilder: (_, __, ___) => _placeholder(),
                      )
                    : _placeholder(),
              ),
            ),

            // Info
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (category.isNotEmpty)
                    Text(
                      category,
                      style: GoogleFonts.poppins(
                          color: Colors.white38, fontSize: 10),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'From ${formatIDR(price)}',
                        style: GoogleFonts.poppins(
                            color: const Color(0xFFB5FF3A),
                            fontSize: 11,
                            fontWeight: FontWeight.w700),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFB5FF3A).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Request',
                          style: GoogleFonts.poppins(
                              color: const Color(0xFFB5FF3A),
                              fontSize: 10,
                              fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _placeholder() => Container(
        color: const Color(0xFF33354A),
        child: const Center(
          child: Icon(Icons.image_outlined, color: Colors.white12, size: 32),
        ),
      );
}
