import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import 'dart:convert';
import '../services/auth_service.dart';

class notifPage extends StatelessWidget {
  const notifPage({super.key});

  static Future<void> showDesktopPopup(BuildContext context) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          width: 440,
          constraints: const BoxConstraints(maxHeight: 620),
          decoration: BoxDecoration(
            color: const Color(0xFF1E2035),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const _NotifContent(isPopup: true),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF13141F),
      body: SafeArea(child: const _NotifContent(isPopup: false)),
    );
  }
}

// ─── STATEFUL CONTENT ───────────────────────────���─────────────
class _NotifContent extends StatefulWidget {
  final bool isPopup;
  const _NotifContent({required this.isPopup});

  @override
  State<_NotifContent> createState() => _NotifContentState();
}

class _NotifContentState extends State<_NotifContent> {
  List<Map<String, dynamic>> _notifications = [];
  bool _isLoading = true;
  String? _error;

  String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

  @override
  void initState() {
    super.initState();
    _fetchNotifications();
  }

  Future<void> _fetchNotifications() async {
    final token = AuthService.currentUser?.token;
    if (token == null) {
      setState(() {
        _error = 'Please log in first.';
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
        Uri.parse('$_base/notifications'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode == 200 && data['success'] == true) {
        setState(() {
          _notifications = (data['data']['notifications'] as List)
              .cast<Map<String, dynamic>>();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = data['message'] as String? ?? 'Failed to load notifications.';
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

  Future<void> _markAllRead() async {
    final token = AuthService.currentUser?.token;
    if (token == null) return;

    try {
      await http.patch(
        Uri.parse('$_base/notifications/read-all'),
        headers: {'Authorization': 'Bearer $token'},
      ).timeout(const Duration(seconds: 10));

      setState(() {
        for (final n in _notifications) {
          n['isRead'] = true;
        }
      });
    } catch (_) {}
  }

  int get _unreadCount =>
      _notifications.where((n) => n['isRead'] == false).length;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Header ──────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Icon(Icons.close, color: Colors.white, size: 22),
              ),
              const Spacer(),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Notifications',
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 16)),
                  if (_unreadCount > 0) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFB5FF3A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '$_unreadCount',
                        style: GoogleFonts.poppins(
                            color: Colors.black,
                            fontSize: 11,
                            fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ],
              ),
              const Spacer(),
              GestureDetector(
                onTap: _markAllRead,
                child: Text('Mark all read',
                    style: GoogleFonts.poppins(
                        color: const Color(0xFFB5FF3A), fontSize: 12)),
              ),
            ],
          ),
        ),
        const Divider(color: Colors.white10, height: 1),

        // ── Body ────────────────────────────────────────────
        Expanded(
          child: _isLoading
              ? const Center(
                  child:
                      CircularProgressIndicator(color: Color(0xFFB5FF3A)))
              : _error != null
                  ? _buildError()
                  : _notifications.isEmpty
                      ? _buildEmpty()
                      : RefreshIndicator(
                          onRefresh: _fetchNotifications,
                          color: const Color(0xFFB5FF3A),
                          child: ListView.separated(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: _notifications.length,
                            separatorBuilder: (_, __) =>
                                const Divider(color: Colors.white10, height: 1),
                            itemBuilder: (_, i) =>
                                _NotifItem(notif: _notifications[i]),
                          ),
                        ),
        ),
      ],
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_error!,
              style: GoogleFonts.poppins(color: Colors.white54)),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: _fetchNotifications,
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB5FF3A)),
            child:
                Text('Try again', style: GoogleFonts.poppins(color: Colors.black)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/emptyNotif.png',
              height: 160,
              errorBuilder: (_, e, s) => const SizedBox(
                height: 160,
                child: Center(
                  child: Icon(Icons.notifications_none,
                      size: 80, color: Colors.white24),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('No notifications yet',
                style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(
            'Artwork results, commission status changes, and other activity will appear here.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  color: Colors.white54, fontSize: 13, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── NOTIFICATION ITEM ────────────────────────────────────────
class _NotifItem extends StatelessWidget {
  final Map<String, dynamic> notif;
  const _NotifItem({required this.notif});

  @override
  Widget build(BuildContext context) {
    final type = notif['type'] as String? ?? '';
    final message = notif['message'] as String? ?? '';
    final fileUrl = notif['fileUrl'] as String?;
    final isRead = notif['isRead'] == true;
    final createdAt = notif['createdAt'] as String?;
    final isResultUpload = type == 'result_uploaded';

    return Container(
      color: isRead ? Colors.transparent : const Color(0xFF1A1E40),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail / icon
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 46,
              height: 46,
              child: isResultUpload &&
                      fileUrl != null &&
                      fileUrl.isNotEmpty
                  ? Image.network(
                      fileUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, e, s) =>
                          _iconBox(isResultUpload),
                    )
                  : _iconBox(isResultUpload),
            ),
          ),
          const SizedBox(width: 12),

          // Text + download
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  style: GoogleFonts.poppins(
                    color: isRead ? Colors.white70 : Colors.white,
                    fontSize: 12,
                    fontWeight:
                        isRead ? FontWeight.w400 : FontWeight.w600,
                    height: 1.4,
                  ),
                ),
                if (createdAt != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    _formatTime(createdAt),
                    style: GoogleFonts.poppins(
                        color: Colors.white38, fontSize: 10),
                  ),
                ],
                if (isResultUpload &&
                    fileUrl != null &&
                    fileUrl.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _DownloadButton(fileUrl: fileUrl),
                ],
              ],
            ),
          ),

          // Unread dot
          if (!isRead)
            Container(
              margin: const EdgeInsets.only(top: 4, left: 8),
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFFB5FF3A),
              ),
            ),
        ],
      ),
    );
  }

  static Widget _iconBox(bool isResult) {
    return Container(
      color: isResult
          ? const Color(0xFFB5FF3A).withValues(alpha: 0.15)
          : const Color(0xFF2196F3).withValues(alpha: 0.15),
      child: Center(
        child: Icon(
          isResult ? Icons.image_outlined : Icons.update_outlined,
          color: isResult
              ? const Color(0xFFB5FF3A)
              : const Color(0xFF2196F3),
          size: 22,
        ),
      ),
    );
  }

  static String _formatTime(String isoString) {
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final diff = DateTime.now().difference(dt);
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      if (diff.inDays < 7) return '${diff.inDays}d ago';
      return '${dt.day}/${dt.month}/${dt.year}';
    } catch (_) {
      return '';
    }
  }
}

// ─── DOWNLOAD BUTTON ─────────────────────────────────────────
class _DownloadButton extends StatefulWidget {
  final String fileUrl;
  const _DownloadButton({required this.fileUrl});

  @override
  State<_DownloadButton> createState() => _DownloadButtonState();
}

class _DownloadButtonState extends State<_DownloadButton> {
  bool _loading = false;

  Future<void> _onTap() async {
    setState(() => _loading = true);
    try {
      // Open URL in browser — works on web (new tab) and mobile (browser/external app)
      final uri = Uri.parse(widget.fileUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Tidak bisa membuka file.',
                style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
          ));
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Gagal membuka file.', style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _loading ? null : _onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFB5FF3A).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: const Color(0xFFB5FF3A).withValues(alpha: 0.45)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_loading)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Color(0xFFB5FF3A)),
              )
            else
              const Icon(Icons.download_outlined,
                  color: Color(0xFFB5FF3A), size: 14),
            const SizedBox(width: 6),
            Text(
              _loading ? 'Opening...' : 'Download Hasil Art',
              style: GoogleFonts.poppins(
                  color: const Color(0xFFB5FF3A),
                  fontSize: 11,
                  fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}






