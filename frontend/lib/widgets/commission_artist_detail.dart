import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart';
import '../utils/currency_format.dart';
import '../pages/commissionDetailPage.dart';
import 'commission_process_dialog.dart';

class CommissionArtistDetail extends StatefulWidget {
  final Map<String, dynamic> commission;

  /// Dipanggil setelah status berhasil diubah
  final void Function(String newStatus)? onStatusChanged;

  const CommissionArtistDetail({
    super.key,
    required this.commission,
    this.onStatusChanged,
  });

  @override
  State<CommissionArtistDetail> createState() => _CommissionArtistDetailState();
}

class _CommissionArtistDetailState extends State<CommissionArtistDetail> {
  late String _currentStatus;
  bool _isLoading = false;
  List<String> _referenceFiles = [];
  bool _loadingFiles = false;

  String get _base {
    if (kIsWeb) return 'http://localhost:5000/api/v1';
    return kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';
  }

  @override
  void initState() {
    super.initState();
    _currentStatus =
        (widget.commission['status'] as String? ?? 'pending').toLowerCase();
    _fetchReferenceFiles();
  }

  Future<void> _fetchReferenceFiles() async {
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
          _referenceFiles = files
              .where((f) => f['fileType'] == 'reference')
              .map((f) => f['fileUrl'] as String)
              .toList();
        });
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loadingFiles = false);
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    final token = AuthService.currentUser?.token;
    if (token == null) return;

    final id = widget.commission['id'];
    setState(() => _isLoading = true);

    try {
      final res = await http.patch(
        Uri.parse('$_base/commissions/$id/status'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({'status': newStatus}),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200 && data['success'] == true) {
        final updated = (data['data']['status'] as String).toLowerCase();
        setState(() => _currentStatus = updated);
        widget.onStatusChanged?.call(updated);

        if (mounted) {
          if (updated == 'in_progress') {
            // Tutup dialog, lalu buka CommissionDetailPage
            Navigator.pop(context);
            CommissionDetailPage.push(context, {
              ...widget.commission,
              'status': updated,
            });
          } else if (updated == 'cancelled') {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Commission rejected.', style: GoogleFonts.poppins()),
                backgroundColor: Colors.red,
              ),
            );
            Navigator.pop(context);
          }
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                  data['message'] as String? ?? 'Failed to update status.',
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
            content: Text('Cannot connect to server.',
                style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openProcessDialog() {
    // Buat salinan commission dengan status terkini
    final updatedCommission = {
      ...widget.commission,
      'status': _currentStatus,
    };

    showDialog(
      context: context,
      builder: (_) => CommissionProcessDialog(
        commission: updatedCommission,
        onStatusChanged: (newStatus) {
          setState(() => _currentStatus = newStatus);
          widget.onStatusChanged?.call(newStatus);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title =
        widget.commission['serviceTitle'] as String? ?? 'Commission';
    final price = widget.commission['totalPrice']?.toString() ?? '0';
    final thumbnail = widget.commission['serviceThumbnail'] as String?;
    final description = widget.commission['description'] as String?;

    // Parse structured JSON description
    Map<String, dynamic> brief = {};
    if (description != null && description.trim().startsWith('{')) {
      try { brief = jsonDecode(description) as Map<String, dynamic>; } catch (_) {}
    }

    final statusUpper = _currentStatus.toUpperCase();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(20),
      child: Container(
        width: 600,
        constraints: const BoxConstraints(maxHeight: 800),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── HEADER ───────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SizedBox(
                      width: 80,
                      height: 80,
                      child: thumbnail != null
                          ? Image.network(thumbnail,
                              fit: BoxFit.cover,
                              errorBuilder: (_, e, s) => _fallbackIcon())
                          : _fallbackIcon(),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: GoogleFonts.poppins(
                                fontSize: 20,
                                fontWeight: FontWeight.w700,
                                color: Colors.black87)),
                        const SizedBox(height: 4),
                        Text(formatIDR(price),
                            style: GoogleFonts.poppins(
                                fontSize: 14,
                                color: Colors.black54,
                                fontWeight: FontWeight.w500)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.black38),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            const Divider(height: 1, color: Color(0xFFEEEEEE)),

            // ─── BODY ─────────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Status
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Order Status',
                            style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87)),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: _statusColor(_currentStatus)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: _statusColor(_currentStatus)),
                          ),
                          child: Text(
                            statusUpper.replaceAll('_', ' '),
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: _statusColor(_currentStatus)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Order ID
                    _infoRow('Order ID', '#${widget.commission['id']}'),
                    const SizedBox(height: 20),

                    // Client Information
                    Text('Client Information',
                        style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F8FC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEEEEF5)),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 20,
                            backgroundColor: const Color(0xFF252840),
                            child: Text(
                              ((widget.commission['customerUsername'] as String?) ?? 'C')[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.commission['customerUsername'] as String? ?? 'Unknown',
                                  style: GoogleFonts.poppins(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: Colors.black87),
                                ),
                                Text(
                                  widget.commission['customerEmail'] as String? ?? '-',
                                  style: GoogleFonts.poppins(
                                      fontSize: 12, color: Colors.black54),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Project Brief
                    Text('Project Brief',
                        style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87)),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8F8FC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFEEEEF5)),
                      ),
                      child: brief.isNotEmpty
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _briefRow('License', brief['license'] as String? ?? '-'),
                                _briefRow('Stream Permission', brief['streamPermission'] as String? ?? '-'),
                                _briefRow('Deadline', brief['deadline'] as String? ?? 'None'),
                                if ((brief['referenceLinks'] as List?)?.isNotEmpty ?? false)
                                  _briefRow('Reference Links',
                                      (brief['referenceLinks'] as List).cast<String>().join(', ')),
                                _briefRow('Extra Info',
                                    (brief['extraInfo'] as String?)?.isEmpty ?? true
                                        ? 'None'
                                        : brief['extraInfo'] as String),
                              ],
                            )
                          : Text(
                              description?.isNotEmpty == true ? description! : 'No brief provided.',
                              style: GoogleFonts.poppins(
                                  fontSize: 13, color: Colors.black87, height: 1.5),
                            ),
                    ),
                    // Reference Files from customer
                    const SizedBox(height: 20),
                    Text('Reference Files',
                        style: GoogleFonts.poppins(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: Colors.black87)),
                    const SizedBox(height: 8),
                    if (_loadingFiles)
                      const SizedBox(
                        height: 60,
                        child: Center(
                          child: SizedBox(
                            width: 20, height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                      )
                    else if (_referenceFiles.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8F8FC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFEEEEF5)),
                        ),
                        child: Text('No reference files uploaded.',
                            style: GoogleFonts.poppins(
                                fontSize: 13, color: Colors.black38)),
                      )
                    else
                      SizedBox(
                        height: 100,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: _referenceFiles.length,
                          separatorBuilder: (_, __) => const SizedBox(width: 8),
                          itemBuilder: (_, i) => ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: Image.network(
                              _referenceFiles[i],
                              width: 100,
                              height: 100,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 100, height: 100,
                                color: const Color(0xFFEEEEF5),
                                child: const Icon(Icons.broken_image,
                                    color: Colors.black26),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // ─── FOOTER ───────────────────────────────────
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                border:
                    Border(top: BorderSide(color: Color(0xFFEEEEEE))),
              ),
              child: _isLoading
                  ? const Center(
                      child: SizedBox(
                          height: 40,
                          child: CircularProgressIndicator()))
                  : _buildFooter(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFooter() {
    // PENDING: tombol Accept & Reject
    if (_currentStatus == 'pending') {
      return Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          OutlinedButton(
            onPressed: () => _updateStatus('cancelled'),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.red,
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Reject',
                style:
                    GoogleFonts.poppins(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(width: 12),
          ElevatedButton(
            onPressed: () => _updateStatus('in_progress'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB5FF3A),
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Accept Commission',
                style: GoogleFonts.poppins(
                    color: Colors.black, fontWeight: FontWeight.w700)),
          ),
        ],
      );
    }

    // IN_PROGRESS / REVISION: tombol Manage Process
    if (_currentStatus == 'in_progress' ||
        _currentStatus == 'revision') {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Status indicator
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: _statusColor(_currentStatus).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: _statusColor(_currentStatus).withValues(alpha: 0.4)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(_statusIcon(_currentStatus),
                    color: _statusColor(_currentStatus), size: 14),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    _currentStatus == 'in_progress'
                        ? 'In Progress'
                        : 'Needs Revision',
                    style: GoogleFonts.poppins(
                        color: _statusColor(_currentStatus),
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _openProcessDialog,
              icon: const Icon(Icons.tune_rounded, size: 16, color: Colors.black),
              label: Text('Manage Process',
                  style: GoogleFonts.poppins(
                      color: Colors.black, fontWeight: FontWeight.w700)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB5FF3A),
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      );
    }

    // COMPLETED / CANCELLED: tombol tutup
    return Align(
      alignment: Alignment.centerRight,
      child: ElevatedButton(
        onPressed: () => Navigator.pop(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF252840),
          elevation: 0,
          padding:
              const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8)),
        ),
        child: Text('Close Details',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _briefRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.black45)),
          ),
          Expanded(
            child: Text(value,
                style: GoogleFonts.poppins(
                    fontSize: 12, color: Colors.black87, height: 1.4)),
          ),
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Row(
      children: [
        Text('$label: ',
            style: GoogleFonts.poppins(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.black54)),
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 13, color: Colors.black87)),
      ],
    );
  }

  Widget _fallbackIcon() {
    return Container(
      color: const Color(0xFFEEEEF5),
      child: const Center(
        child: Icon(Icons.shopping_bag_outlined,
            color: Colors.black26, size: 32),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return const Color(0xFFF59E0B);
      case 'in_progress':
        return Colors.blue;
      case 'revision':
        return const Color(0xFFFF9800);
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _statusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'in_progress':
        return Icons.brush_outlined;
      case 'revision':
        return Icons.edit_note_outlined;
      case 'completed':
        return Icons.check_circle_outline;
      case 'cancelled':
        return Icons.cancel_outlined;
      default:
        return Icons.hourglass_empty;
    }
  }
}






