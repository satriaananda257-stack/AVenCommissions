import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import '../services/auth_service.dart';
import '../utils/currency_format.dart';
import '../widgets/review_dialog.dart';
import 'commissionDetailPage.dart';
import 'homePage.dart';

class CommisRequestPage extends StatefulWidget {
  const CommisRequestPage({super.key});

  static Future<void> showAsPopup(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 440,
          constraints: const BoxConstraints(maxHeight: 640),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1D2E),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const _CommisRequestContent(),
        ),
      ),
    );
  }

  @override
  State<CommisRequestPage> createState() => _CommisRequestPageState();
}

class _CommisRequestPageState extends State<CommisRequestPage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1D2E),
      body: const SafeArea(child: _CommisRequestContent()),
    );
  }
}

// ─── SHARED CONTENT ──────────────────────────────────────────
class _CommisRequestContent extends StatefulWidget {
  const _CommisRequestContent();

  @override
  State<_CommisRequestContent> createState() => _CommisRequestContentState();
}

class _CommisRequestContentState extends State<_CommisRequestContent> {
  int _selectedTab = 0;
  final List<String> _tabs = ['All', 'Pending', 'In Progress', 'Completed', 'Other'];

  List<Map<String, dynamic>> _commissions = [];
  bool _isLoading = true;
  String? _error;

  String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

  @override
  void initState() {
    super.initState();
    _fetchCommissions();
  }

  Future<void> _fetchCommissions() async {
    final token = AuthService.currentUser?.token;
    if (token == null) {
      setState(() {
        _error = 'No login session.';
        _isLoading = false;
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await http.get(
        Uri.parse('$_base/commissions/my/customer'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200 && data['success'] == true) {
        final list = (data['data']['commissions'] as List)
            .cast<Map<String, dynamic>>();
        setState(() {
          _commissions = list;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = data['message'] as String? ?? 'Failed to load orders.';
          _isLoading = false;
        });
      }
    } catch (_) {
      setState(() {
        _error = 'Cannot connect to server.';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    if (_selectedTab == 0) return _commissions;
    final map = {1: 'pending', 2: 'in_progress', 3: 'completed'};
    final key = map[_selectedTab];
    if (key != null) {
      return _commissions
          .where((c) => (c['status'] as String? ?? '') == key)
          .toList();
    }
    return _commissions
        .where((c) =>
            (c['status'] as String? ?? '') == 'revision' ||
            (c['status'] as String? ?? '') == 'cancelled')
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // HEADER
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              GestureDetector(
                onTap: () {
                  if (Navigator.canPop(context)) {
                    Navigator.pop(context);
                  } else {
                    Navigator.pushReplacement(context,
                        MaterialPageRoute(builder: (_) => const homePage()));
                  }
                },
                child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
              ),
              const Spacer(),
              Text('My Orders',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 16)),
              const Spacer(),
              const SizedBox(width: 22),
            ],
          ),
        ),

        // TABS
        Container(
          height: 44,
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Colors.white10, width: 1)),
          ),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _tabs.length,
            itemBuilder: (context, index) {
              final isSelected = _selectedTab == index;
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = index),
                child: Container(
                  margin: const EdgeInsets.only(right: 24),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(_tabs[index],
                          style: GoogleFonts.poppins(
                            color: isSelected ? Colors.white : Colors.white60,
                            fontSize: 13,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.w400,
                          )),
                      const SizedBox(height: 8),
                      Container(
                        height: 2,
                        width: isSelected ? 36 : 0,
                        color: isSelected ? Colors.white : Colors.transparent,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // CONTENT
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!,
                              style: GoogleFonts.poppins(
                                  color: Colors.white60)),
                          const SizedBox(height: 12),
                          ElevatedButton(
                            onPressed: _fetchCommissions,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    )
                  : _filtered.isEmpty
                      ? _buildEmpty()
                      : RefreshIndicator(
                          onRefresh: _fetchCommissions,
                          child: ListView.builder(
                            padding:
                                const EdgeInsets.fromLTRB(16, 12, 16, 16),
                            itemCount: _filtered.length,
                            itemBuilder: (_, i) =>
                                _CommissionCard(commission: _filtered[i]),
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset('assets/images/emptyNotif.png',
                width: 140,
                fit: BoxFit.contain,
                errorBuilder: (_, e, s) => const SizedBox(
                      height: 120,
                      child: Center(
                        child: Icon(Icons.shopping_bag_outlined,
                            size: 70, color: Colors.white24),
                      ),
                    )),
            const SizedBox(height: 16),
            Text('No orders yet',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(
                'All your active and completed orders will appear here.',
                textAlign: TextAlign.center,
                style:
                    GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Colors.white38),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24)),
                padding: const EdgeInsets.symmetric(
                    horizontal: 28, vertical: 12),
              ),
              child: Text('Find something you love',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── CARD ITEM ───────────────────────────────────────────────
class _CommissionCard extends StatefulWidget {
  final Map<String, dynamic> commission;
  const _CommissionCard({required this.commission});

  @override
  State<_CommissionCard> createState() => _CommissionCardState();
}

class _CommissionCardState extends State<_CommissionCard> {
  List<String> _resultUrls = [];
  bool _loadingFiles = false;

  String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

  @override
  void initState() {
    super.initState();
    final status = (widget.commission['status'] as String? ?? '').toUpperCase();
    // Fetch result files if commission is completed or in_progress/revision
    if (status == 'COMPLETED' || status == 'IN_PROGRESS' || status == 'REVISION') {
      _fetchResultFiles();
    }
  }

  Future<void> _fetchResultFiles() async {
    final token = AuthService.currentUser?.token;
    if (token == null) return;
    final id = widget.commission['id'];

    setState(() => _loadingFiles = true);
    try {
      final res = await http.get(
        Uri.parse('$_base/commissions/$id/files'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['success'] == true) {
        final files = (data['data']['files'] as List).cast<Map<String, dynamic>>();
        setState(() {
          _resultUrls = files
              .where((f) => f['fileType'] == 'result')
              .map((f) => f['fileUrl'] as String)
              .toList();
        });
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loadingFiles = false);
    }
  }

  Future<void> _openUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.commission['serviceTitle'] as String? ?? '-';
    final price = widget.commission['totalPrice']?.toString() ?? '0';
    final artist = widget.commission['artistUsername'] as String? ?? '-';
    final status =
        (widget.commission['status'] as String? ?? 'pending').toUpperCase();
    final isCompleted = status == 'COMPLETED';

    final thumbnail = (widget.commission['serviceThumbnail'] ??
        widget.commission['thumbnail'] ??
        widget.commission['imageUrl']) as String?;

    final badgeColor = _statusColor(status);
    final badgeTextColor =
        status == 'IN_PROGRESS' || status == 'CANCELLED'
            ? Colors.white
            : Colors.black;

    return GestureDetector(
      onTap: () => CommissionDetailPage.push(context, widget.commission),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF252840),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          Row(
            children: [
              // Thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 50,
                  height: 50,
                  child: (thumbnail != null && thumbnail.isNotEmpty)
                      ? Image.network(
                          thumbnail,
                          fit: BoxFit.cover,
                          errorBuilder: (_, e, s) => _fallbackIcon(),
                          loadingBuilder: (_, child, prog) {
                            if (prog == null) return child;
                            return Container(
                              color: const Color(0xFF1A1D2E),
                              child: const Center(
                                child: SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white24),
                                ),
                              ),
                            );
                          },
                        )
                      : _fallbackIcon(),
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            fontSize: 13),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 2),
                    Text('by $artist',
                        style: GoogleFonts.poppins(
                            color: Colors.white54, fontSize: 11)),
                    const SizedBox(height: 3),
                    Text(formatIDR(price),
                        style: GoogleFonts.poppins(
                            color: const Color(0xFFB5FF3A), fontSize: 12)),
                  ],
                ),
              ),

              // Badge
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.replaceAll('_', ' '),
                  style: GoogleFonts.poppins(
                      color: badgeTextColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),

          // Result files section
          if (_loadingFiles) ...[
            const SizedBox(height: 10),
            const SizedBox(
              height: 20,
              child: Center(
                child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Color(0xFFB5FF3A)),
                ),
              ),
            ),
          ] else if (_resultUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(color: Colors.white10),
            const SizedBox(height: 8),
            Text('Artwork Results',
                style: GoogleFonts.poppins(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _resultUrls.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  return GestureDetector(
                    onTap: () => _openUrl(_resultUrls[i]),
                    child: Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            _resultUrls[i],
                            width: 80,
                            height: 80,
                            fit: BoxFit.cover,
                            errorBuilder: (_, e, s) => Container(
                              width: 80,
                              height: 80,
                              color: const Color(0xFF1A1D2E),
                              child: const Icon(Icons.broken_image,
                                  color: Colors.white38),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 4,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Icon(Icons.download_outlined,
                                color: Colors.white, size: 12),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 4),
            Text('Tap image to download',
                style: GoogleFonts.poppins(
                    color: Colors.white38, fontSize: 10)),
          ],

          // Tombol Beri Ulasan — hanya kalau COMPLETED
          if (isCompleted) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => ReviewDialog.show(context, widget.commission),
                icon: const Icon(Icons.star_outline_rounded,
                    size: 16, color: Color(0xFFFFD700)),
                label: Text('Leave a Review',
                    style: GoogleFonts.poppins(
                        color: const Color(0xFFFFD700),
                        fontSize: 12,
                        fontWeight: FontWeight.w600)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(
                      color: Color(0xFFFFD700), width: 1),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
              ),
            ),
          ],
        ],
        ),
      ),
    ); // close GestureDetector
  }

  static Widget _fallbackIcon() {
    return Container(
      color: const Color(0xFF1A1D2E),
      child: const Icon(Icons.shopping_bag_outlined,
          color: Color(0xFF5A5D7A), size: 24),
    );
  }

  static Color _statusColor(String status) {
    switch (status) {
      case 'COMPLETED':
        return const Color(0xFF4CAF50);
      case 'CANCELLED':
        return const Color(0xFFFF5252);
      case 'IN_PROGRESS':
        return const Color(0xFF2196F3);
      case 'REVISION':
        return const Color(0xFFFF9800);
      default:
        return const Color(0xFFB5FF3A);
    }
  }
}






