import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart';

/// Dialog untuk customer memberikan ulasan setelah commission selesai.
class ReviewDialog extends StatefulWidget {
  final Map<String, dynamic> commission;
  final VoidCallback? onReviewSubmitted;

  const ReviewDialog({
    super.key,
    required this.commission,
    this.onReviewSubmitted,
  });

  static Future<void> show(
    BuildContext context,
    Map<String, dynamic> commission, {
    VoidCallback? onReviewSubmitted,
  }) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => ReviewDialog(
        commission: commission,
        onReviewSubmitted: onReviewSubmitted,
      ),
    );
  }

  @override
  State<ReviewDialog> createState() => _ReviewDialogState();
}

class _ReviewDialogState extends State<ReviewDialog> {
  int _rating = 0;
  final _commentCtrl = TextEditingController();
  bool _isLoading = false;
  String? _error;
  bool _submitted = false;

  String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      setState(() => _error = 'Please select a star rating first.');
      return;
    }

    final token = AuthService.currentUser?.token;
    if (token == null) return;

    final commissionId = widget.commission['id'];
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await http.post(
        Uri.parse('$_base/reviews/commissions/$commissionId'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'rating': _rating,
          if (_commentCtrl.text.trim().isNotEmpty)
            'comment': _commentCtrl.text.trim(),
        }),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if ((res.statusCode == 200 || res.statusCode == 201) &&
          data['success'] == true) {
        setState(() {
          _submitted = true;
          _isLoading = false;
        });
        widget.onReviewSubmitted?.call();
      } else {
        setState(() {
          _error = data['message'] as String? ?? 'Failed to submit review.';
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
    final title = widget.commission['serviceTitle'] as String? ?? 'Commission';
    final artist = widget.commission['artistUsername'] as String? ?? '-';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: Container(
        width: 420,
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D2E),
          borderRadius: BorderRadius.circular(20),
        ),
        child: _submitted ? _buildSuccess() : _buildForm(title, artist),
      ),
    );
  }

  Widget _buildForm(String title, String artist) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Leave a Review',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 18)),
                    const SizedBox(height: 2),
                    Text(title,
                        style: GoogleFonts.poppins(
                            color: Colors.white54, fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                    Text('by $artist',
                        style: GoogleFonts.poppins(
                            color: const Color(0xFFB5FF3A), fontSize: 11)),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Colors.white54),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),

          const SizedBox(height: 20),
          const Divider(color: Colors.white10),
          const SizedBox(height: 20),

          // Rating stars
          Text('Rating *',
              style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: List.generate(5, (i) {
              final star = i + 1;
              return GestureDetector(
                onTap: () => setState(() => _rating = star),
                child: Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(
                    star <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: star <= _rating
                        ? const Color(0xFFFFD700)
                        : Colors.white24,
                    size: 36,
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 20),

          // Comment
          Text('Comment (optional)',
              style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF252840),
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextField(
              controller: _commentCtrl,
              maxLines: 4,
              maxLength: 1000,
              style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: 'How was your experience with this artist?',
                hintStyle:
                    GoogleFonts.poppins(color: Colors.white38, fontSize: 13),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.all(14),
                counterStyle:
                    GoogleFonts.poppins(color: Colors.white38, fontSize: 11),
              ),
            ),
          ),

          // Error
          if (_error != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(_error!,
                  style: GoogleFonts.poppins(
                      color: Colors.redAccent, fontSize: 12)),
            ),
          ],

          const SizedBox(height: 20),

          // Submit
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB5FF3A),
                disabledBackgroundColor: Colors.grey.shade700,
                elevation: 0,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child:
                          CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                    )
                  : Text('Submit Review',
                      style: GoogleFonts.poppins(
                          color: Colors.black,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess() {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.check_circle_rounded,
              color: Color(0xFF4CAF50), size: 56),
          const SizedBox(height: 16),
          Text('Review Submitted!',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 18)),
          const SizedBox(height: 8),
          Text('Thank you for your review.',
              textAlign: TextAlign.center,
              style:
                  GoogleFonts.poppins(color: Colors.white54, fontSize: 13)),
          const SizedBox(height: 24),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white24),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding:
                  const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
            ),
            child: Text('Tutup',
                style:
                    GoogleFonts.poppins(color: Colors.white70, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}






