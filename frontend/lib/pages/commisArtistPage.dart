import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart';
import '../utils/currency_format.dart';
import '../widgets/commission_artist_detail.dart';

class CommisArtistPage extends StatefulWidget {
  /// true = dirender sebagai tab di dalam artistHomePage (tanpa Scaffold)
  final bool embedded;

  const CommisArtistPage({super.key, this.embedded = false});

  @override
  State<CommisArtistPage> createState() => _CommisArtistPageState();
}

class _CommisArtistPageState extends State<CommisArtistPage> {
  List<Map<String, dynamic>> _commissions = [];
  bool _isLoading = true;
  String? _error;

  String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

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
        Uri.parse('$_base/commissions/my/artist'),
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

  @override
  Widget build(BuildContext context) {
    final content = _buildContent();
    if (widget.embedded) return content;

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF13141F),
        foregroundColor: Colors.white,
        title: Text('Orders',
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.w700, fontSize: 16)),
        elevation: 0,
      ),
      body: content,
    );
  }

  Widget _buildContent() {
    return Container(
      color: const Color(0xFFF5F5FA),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Text('Incoming Orders',
                style: GoogleFonts.poppins(
                    color: Colors.black87,
                    fontSize: 20,
                    fontWeight: FontWeight.w700)),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFFB5FF3A)))
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!,
                                style: GoogleFonts.poppins(
                                    color: Colors.black54)),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: _fetchCommissions,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      const Color(0xFFB5FF3A)),
                              child: Text('Try again',
                                  style: GoogleFonts.poppins(
                                      color: Colors.black)),
                            ),
                          ],
                        ),
                      )
                    : _commissions.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment:
                                  MainAxisAlignment.center,
                              children: [
                                const Icon(
                                    Icons.shopping_bag_outlined,
                                    size: 56,
                                    color: Colors.black26),
                                const SizedBox(height: 12),
                                Text('No incoming orders yet.',
                                    style: GoogleFonts.poppins(
                                        color: Colors.black38,
                                        fontSize: 15)),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _fetchCommissions,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(
                                  16, 0, 16, 24),
                              itemCount: _commissions.length,
                              itemBuilder: (_, i) => _CommissionCard(
                                commission: _commissions[i],
                                onStatusChanged: (newStatus) {
                                  setState(() {
                                    _commissions[i] = {
                                      ..._commissions[i],
                                      'status': newStatus
                                          .toLowerCase(),
                                    };
                                  });
                                },
                              ),
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

// ─── COMMISSION CARD ─────────────────────────────────────
class _CommissionCard extends StatelessWidget {
  final Map<String, dynamic> commission;
  final void Function(String newStatus)? onStatusChanged;

  const _CommissionCard(
      {required this.commission, this.onStatusChanged});

  @override
  Widget build(BuildContext context) {
    final title = commission['serviceTitle'] as String? ?? '-';
    final price = commission['totalPrice']?.toString() ?? '0';
    final customer =
        commission['customerUsername'] as String? ?? '-';
    final status =
        (commission['status'] as String? ?? 'pending').toUpperCase();

    final badgeColor = _statusColor(status);
    final badgeTextColor =
        status == 'IN_PROGRESS' || status == 'CANCELLED'
            ? Colors.white
            : Colors.black;

    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (_) => CommissionArtistDetail(
            commission: commission,
            onStatusChanged: onStatusChanged,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2))
          ],
        ),
        child: Row(
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 52,
                height: 52,
                child: () {
                  final thumb = commission['serviceThumbnail'] as String?;
                  if (thumb != null && thumb.isNotEmpty) {
                    return Image.network(
                      thumb,
                      fit: BoxFit.cover,
                      errorBuilder: (_, e, s) => _fallbackBox(),
                      loadingBuilder: (_, child, prog) {
                        if (prog == null) return child;
                        return Container(
                          color: const Color(0xFFEEEEF5),
                          child: const Center(
                            child: SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFFB0B0C8)),
                            ),
                          ),
                        );
                      },
                    );
                  }
                  return _fallbackBox();
                }(),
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
                          color: Colors.black87,
                          fontWeight: FontWeight.w600,
                          fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Text('by $customer',
                      style: GoogleFonts.poppins(
                          color: Colors.black38, fontSize: 11)),
                  const SizedBox(height: 2),
                  Text(formatIDR(price),
                      style: GoogleFonts.poppins(
                          color: Colors.black54, fontSize: 11)),
                ],
              ),
            ),

            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 9, vertical: 5),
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
      ),
    );
  }

  Color _statusColor(String status) {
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

  static Widget _fallbackBox() {
    return Container(
      color: const Color(0xFFEEEEF5),
      child: const Center(
        child: Icon(Icons.shopping_bag_outlined,
            color: Color(0xFFB0B0C8), size: 24),
      ),
    );
  }
}






