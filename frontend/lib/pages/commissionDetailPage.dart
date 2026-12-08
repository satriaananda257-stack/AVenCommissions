import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../services/auth_service.dart';
import '../utils/currency_format.dart';
import '../widgets/review_dialog.dart';

class CommissionDetailPage extends StatefulWidget {
  final Map<String, dynamic> commission;

  const CommissionDetailPage({super.key, required this.commission});

  static Future<void> push(
      BuildContext context, Map<String, dynamic> commission) {
    return Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => CommissionDetailPage(commission: commission)),
    );
  }

  @override
  State<CommissionDetailPage> createState() => _CommissionDetailPageState();
}

class _CommissionDetailPageState extends State<CommissionDetailPage> {
  static String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

  bool _loading = true;
  String? _error;

  List<Map<String, dynamic>> _files = [];
  Map<String, dynamic> _parsedDesc = {};

  @override
  void initState() {
    super.initState();
    _fetchDetail();
  }

  Future<void> _fetchDetail() async {
    final token = AuthService.currentUser?.token;
    if (token == null) {
      setState(() {
        _error = 'Login session not found.';
        _loading = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final id = widget.commission['id'];
      final res = await http.get(
        Uri.parse('$_base/commissions/$id'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200 && data['success'] == true) {
        final commission = data['data']['commission'] as Map<String, dynamic>;
        final files = (data['data']['files'] as List? ?? [])
            .cast<Map<String, dynamic>>();

        // Parse description JSON
        Map<String, dynamic> parsed = {};
        try {
          final raw = commission['description'] as String? ?? '';
          if (raw.trim().startsWith('{')) {
            parsed = jsonDecode(raw) as Map<String, dynamic>;
          }
        } catch (_) {}

        setState(() {
          _files = files;
          _parsedDesc = parsed;
          _loading = false;
        });
      } else {
        setState(() {
          _error = data['message'] as String? ?? 'Failed to load details.';
          _loading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Cannot connect to server.';
        _loading = false;
      });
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
    final c = widget.commission;
    final title = c['serviceTitle'] as String? ?? '-';
    final artist = c['artistUsername'] as String? ?? '-';
    final status = (c['status'] as String? ?? 'pending').toUpperCase();
    final price = c['totalPrice']?.toString() ?? '0';
    final thumbnail = c['serviceThumbnail'] as String?;

    return Scaffold(
      backgroundColor: const Color(0xFF12131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12131A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Commission Detail',
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700)),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white54, size: 20),
            onPressed: _fetchDetail,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildError()
              : _buildContent(title, artist, status, price, thumbnail),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, color: Colors.white38, size: 48),
            const SizedBox(height: 16),
            Text(_error!,
                textAlign: TextAlign.center,
                style:
                    GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchDetail,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB5FF3A),
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Try again',
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(String title, String artist, String status, String price,
      String? thumbnail) {
    final badgeColor = _statusColor(status);
    final isCompleted = status == 'COMPLETED';
    final resultFiles = _files
        .where((f) => f['fileType'] == 'result')
        .map((f) => f['fileUrl'] as String)
        .toList();
    final refFiles = _files
        .where((f) => f['fileType'] == 'reference')
        .map((f) => f['fileUrl'] as String)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // ── Service info header ───────────────────────────
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Thumbnail
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 64,
                      height: 64,
                      child: thumbnail != null
                          ? Image.network(thumbnail,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _imgPlaceholder())
                          : _imgPlaceholder(),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('by @$artist',
                            style: GoogleFonts.poppins(
                                color: Colors.white54, fontSize: 12)),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: badgeColor,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                status.replaceAll('_', ' '),
                                style: GoogleFonts.poppins(
                                    color: Colors.white,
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
              const SizedBox(height: 14),
              const Divider(color: Colors.white10),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Total Price',
                      style: GoogleFonts.poppins(
                          color: Colors.white54, fontSize: 13)),
                  Text(formatIDR(price),
                      style: GoogleFonts.poppins(
                          color: const Color(0xFFB5FF3A),
                          fontSize: 14,
                          fontWeight: FontWeight.w700)),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),

        // ── Request Details ───────────────────────────────
        _sectionTitle('Request Details'),
        _card(
          child: Column(
            children: [
              _detailRow('Customer Name',
                  _parsedDesc['customerName'] as String? ?? '-'),
              _detailRow('License',
                  _parsedDesc['license'] as String? ?? '-'),
              _detailRow('Stream Permission',
                  _parsedDesc['streamPermission'] as String? ?? '-'),
              _detailRow(
                  'Deadline', _parsedDesc['deadline'] as String? ?? 'None'),
              _detailRow(
                  'Extra Info',
                  (_parsedDesc['extraInfo'] as String?)?.isEmpty ?? true
                      ? 'None'
                      : _parsedDesc['extraInfo'] as String),
            ],
          ),
        ),

        // ── Reference Links ───────────────────────────────
        if ((_parsedDesc['referenceLinks'] as List?)?.isNotEmpty ?? false) ...[
          const SizedBox(height: 12),
          _sectionTitle('Reference Links'),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final link
                    in (_parsedDesc['referenceLinks'] as List).cast<String>())
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: GestureDetector(
                      onTap: () => _openUrl(link),
                      child: Row(
                        children: [
                          const Icon(Icons.link,
                              color: Color(0xFFB5FF3A), size: 14),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              link,
                              style: GoogleFonts.poppins(
                                  color: const Color(0xFFB5FF3A),
                                  fontSize: 12,
                                  decoration: TextDecoration.underline),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],

        // ── Reference Files ───────────────────────────────
        if (refFiles.isNotEmpty) ...[
          const SizedBox(height: 12),
          _sectionTitle('Reference Files'),
          _card(
            child: SizedBox(
              height: 90,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: refFiles.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    refFiles[i],
                    width: 90,
                    height: 90,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      width: 90,
                      height: 90,
                      color: const Color(0xFF1E1F2E),
                      child: const Icon(Icons.broken_image,
                          color: Colors.white38),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],

        // ── Result Files ──────────────────────────────────
        if (resultFiles.isNotEmpty) ...[
          const SizedBox(height: 12),
          _sectionTitle('Artwork Results'),
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 110,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: resultFiles.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () => _openUrl(resultFiles[i]),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              resultFiles[i],
                              width: 110,
                              height: 110,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 110,
                                height: 110,
                                color: const Color(0xFF1E1F2E),
                                child: const Icon(Icons.broken_image,
                                    color: Colors.white38),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: 6,
                            right: 6,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Icon(Icons.download_outlined,
                                  color: Colors.white, size: 14),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text('Tap image to download',
                    style: GoogleFonts.poppins(
                        color: Colors.white38, fontSize: 11)),
              ],
            ),
          ),
        ],

        // ── Beri Ulasan ───────────────────────────────────
        if (isCompleted) ...[
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              onPressed: () =>
                  ReviewDialog.show(context, widget.commission),
              icon: const Icon(Icons.star_outline_rounded,
                  size: 18, color: Color(0xFFFFD700)),
              label: Text('Leave a Review',
                  style: GoogleFonts.poppins(
                      color: const Color(0xFFFFD700),
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFFFFD700), width: 1.5),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // ─── HELPER WIDGETS ────────────────────────────────────────

  Widget _card({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1F2E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title,
          style: GoogleFonts.poppins(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5)),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: GoogleFonts.poppins(
                    color: Colors.white38, fontSize: 12)),
          ),
          Expanded(
            child: Text(value,
                style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 12,
                    fontWeight: FontWeight.w500)),
          ),
        ],
      ),
    );
  }

  static Widget _imgPlaceholder() {
    return Container(
      color: const Color(0xFF33354A),
      child: const Icon(Icons.image_outlined,
          color: Colors.white24, size: 28),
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
        return const Color(0xFF5A5D7A);
    }
  }
}



