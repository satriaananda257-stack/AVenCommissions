import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../services/auth_service.dart';
import '../utils/currency_format.dart';

/// Popup for artists to update status and send commission result images.
class CommissionProcessDialog extends StatefulWidget {
  final Map<String, dynamic> commission;
  final void Function(String newStatus)? onStatusChanged;

  const CommissionProcessDialog({
    super.key,
    required this.commission,
    this.onStatusChanged,
  });

  @override
  State<CommissionProcessDialog> createState() =>
      _CommissionProcessDialogState();
}

class _CommissionProcessDialogState extends State<CommissionProcessDialog> {
  late String _currentStatus;
  bool _isLoading = false;
  bool _isUploading = false;

  List<Map<String, dynamic>> _uploadedFiles = [];
  bool _loadingFiles = false;

  static const _steps = ['pending', 'in_progress', 'revision', 'completed'];

  String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

  @override
  void initState() {
    super.initState();
    _currentStatus =
        (widget.commission['status'] as String? ?? 'in_progress').toLowerCase();
    _fetchFiles();
  }

  Future<void> _fetchFiles() async {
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
        setState(() {
          _uploadedFiles = (data['data']['files'] as List)
              .cast<Map<String, dynamic>>()
              .where((f) => f['fileType'] == 'result')
              .toList();
        });
      }
    } catch (_) {} finally {
      if (mounted) setState(() => _loadingFiles = false);
    }
  }

  Future<void> _pickAndUpload() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (file == null) return;
    await _uploadFile(file);
  }

  Future<void> _uploadFile(XFile file) async {
    final token = AuthService.currentUser?.token;
    if (token == null) return;
    final id = widget.commission['id'];

    setState(() => _isUploading = true);
    try {
      final request = http.MultipartRequest('POST', Uri.parse('$_base/commissions/$id/files'));
      request.headers['Authorization'] = 'Bearer $token';
      request.fields['fileType'] = 'result';

      final bytes = await file.readAsBytes();

      request.files.add(http.MultipartFile.fromBytes('image', bytes,
          filename: file.name));

      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final res = await http.Response.fromStream(streamed);
      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 201 && data['success'] == true) {
        final fileData = data['data'] as Map<String, dynamic>;
        setState(() {
          _uploadedFiles.add({
            'id': fileData['fileId'],
            'fileUrl': fileData['fileUrl'],
            'fileType': 'result',
          });
        });
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Result image uploaded!', style: GoogleFonts.poppins()),
            backgroundColor: Colors.green,
          ));
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(data['message'] as String? ?? 'Failed to upload image.',
                style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
          ));
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Error: ${e.toString()}', style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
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
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'status': newStatus}),
      ).timeout(const Duration(seconds: 10));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200 && data['success'] == true) {
        final updated = (data['data']['status'] as String).toLowerCase();
        setState(() => _currentStatus = updated);
        widget.onStatusChanged?.call(updated);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text('Status changed to ${_label(updated)}', style: GoogleFonts.poppins()),
            backgroundColor: _stepColor(updated),
          ));
          if (updated == 'completed') Navigator.pop(context);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(data['message'] as String? ?? 'Failed to update status.',
                style: GoogleFonts.poppins()),
            backgroundColor: Colors.red,
          ));
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Cannot connect to server.', style: GoogleFonts.poppins()),
          backgroundColor: Colors.red,
        ));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.commission['serviceTitle'] as String? ?? 'Commission';
    final price = widget.commission['totalPrice']?.toString() ?? '0';

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        width: 500,
        constraints: const BoxConstraints(maxHeight: 700),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D2E),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            style: GoogleFonts.poppins(
                                color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 2),
                        Text(formatIDR(price),
                            style: GoogleFonts.poppins(
                                color: const Color(0xFFB5FF3A), fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white54),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            const Divider(color: Colors.white10, height: 1),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Commission Progress',
                        style: GoogleFonts.poppins(
                            color: Colors.white70, fontSize: 12,
                            fontWeight: FontWeight.w600, letterSpacing: 0.5)),
                    const SizedBox(height: 16),
                    _buildStepper(),
                    const SizedBox(height: 24),
                    const Divider(color: Colors.white10),
                    const SizedBox(height: 16),
                    if (_currentStatus == 'in_progress' || _currentStatus == 'revision') ...[
                      _buildUploadSection(),
                      const SizedBox(height: 20),
                      const Divider(color: Colors.white10),
                      const SizedBox(height: 16),
                    ],
                    if (_isLoading)
                      const Center(
                        child: SizedBox(
                          height: 36,
                          child: CircularProgressIndicator(color: Color(0xFFB5FF3A)),
                        ),
                      )
                    else
                      _buildActions(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepper() {
    final activeIdx = _steps.indexOf(_currentStatus);
    return Row(
      children: List.generate(_steps.length, (i) {
        final isDone = i < activeIdx;
        final isActive = i == activeIdx;
        final isLast = i == _steps.length - 1;
        final stepStatus = _steps[i];
        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDone || isActive ? _stepColor(stepStatus) : const Color(0xFF2A2D40),
                        border: Border.all(
                          color: isDone || isActive ? _stepColor(stepStatus) : Colors.white10,
                          width: 2,
                        ),
                      ),
                      child: Center(
                        child: isDone
                            ? const Icon(Icons.check, color: Colors.white, size: 18)
                            : isActive
                                ? Icon(_stepIcon(stepStatus), color: Colors.white, size: 18)
                                : Text('${i + 1}',
                                    style: GoogleFonts.poppins(
                                        color: Colors.white38, fontSize: 12,
                                        fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(_label(stepStatus),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                          color: isDone || isActive ? Colors.white : Colors.white38,
                          fontSize: 10,
                          fontWeight: isActive ? FontWeight.w700 : FontWeight.w400,
                        )),
                  ],
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    height: 2,
                    margin: const EdgeInsets.only(bottom: 20),
                    color: isDone ? _stepColor(stepStatus) : Colors.white10,
                  ),
                ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildUploadSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.image_outlined, color: Color(0xFFB5FF3A), size: 16),
            const SizedBox(width: 6),
            Text('Commission Result',
                style: GoogleFonts.poppins(
                    color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(width: 8),
            Text('(optional)',
                style: GoogleFonts.poppins(color: Colors.white38, fontSize: 11)),
          ],
        ),
        const SizedBox(height: 10),
        if (_loadingFiles)
          const Center(
            child: SizedBox(
              height: 32,
              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFB5FF3A)),
            ),
          )
        else if (_uploadedFiles.isNotEmpty) ...[
          SizedBox(
            height: 90,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _uploadedFiles.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final url = _uploadedFiles[i]['fileUrl'] as String? ?? '';
                return ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(url,
                      width: 90, height: 90, fit: BoxFit.cover,
                      errorBuilder: (_, e, s) => Container(
                        width: 90, height: 90,
                        color: const Color(0xFF252840),
                        child: const Icon(Icons.broken_image, color: Colors.white38),
                      )),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
        ],
        GestureDetector(
          onTap: _isUploading ? null : _pickAndUpload,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFF252840),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: const Color(0xFFB5FF3A).withValues(alpha: 0.4)),
            ),
            child: _isUploading
                ? const Center(
                    child: SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Color(0xFFB5FF3A)),
                    ),
                  )
                : Column(
                    children: [
                      const Icon(Icons.cloud_upload_outlined,
                          color: Color(0xFFB5FF3A), size: 28),
                      const SizedBox(height: 6),
                      Text('Upload Result Image',
                          style: GoogleFonts.poppins(
                              color: Colors.white70, fontSize: 12,
                              fontWeight: FontWeight.w500)),
                      Text('PNG, JPG, WEBP · max 5MB',
                          style: GoogleFonts.poppins(
                              color: Colors.white38, fontSize: 10)),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    if (_currentStatus == 'in_progress') {
      return Column(
        children: [
          _actionButton(
            label: 'Request Revision',
            subtitle: 'Ask the client for changes',
            icon: Icons.edit_note_outlined,
            color: const Color(0xFFFF9800),
            onTap: () => _confirmAndUpdate('revision'),
          ),
          const SizedBox(height: 10),
          _actionButton(
            label: 'Complete Commission',
            subtitle: _uploadedFiles.isEmpty
                ? 'Upload a result image first (optional)'
                : '${_uploadedFiles.length} result image(s) ready',
            icon: Icons.check_circle_outline,
            color: const Color(0xFF4CAF50),
            onTap: () => _confirmAndUpdate('completed'),
          ),
        ],
      );
    }

    if (_currentStatus == 'revision') {
      return Column(
        children: [
          _actionButton(
            label: 'Resume Work',
            subtitle: 'Go back to in progress',
            icon: Icons.play_arrow_outlined,
            color: const Color(0xFF2196F3),
            onTap: () => _updateStatus('in_progress'),
          ),
          const SizedBox(height: 10),
          _actionButton(
            label: 'Complete Commission',
            subtitle: _uploadedFiles.isEmpty
                ? 'Upload a result image first (optional)'
                : '${_uploadedFiles.length} result image(s) ready',
            icon: Icons.check_circle_outline,
            color: const Color(0xFF4CAF50),
            onTap: () => _confirmAndUpdate('completed'),
          ),
        ],
      );
    }

    return Center(
      child: Column(
        children: [
          const Icon(Icons.check_circle, color: Color(0xFF4CAF50), size: 48),
          const SizedBox(height: 8),
          Text('Commission completed!',
              style: GoogleFonts.poppins(
                  color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
          const SizedBox(height: 4),
          Text('Thank you for completing this commission.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12)),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.white24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            ),
            child: Text('Close',
                style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
                  Text(subtitle,
                      style: GoogleFonts.poppins(color: Colors.white54, fontSize: 11)),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: color, size: 20),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmAndUpdate(String newStatus) async {
    final label = _label(newStatus);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF252840),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Confirm',
            style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w700)),
        content: Text(
          newStatus == 'completed' && _uploadedFiles.isEmpty
              ? 'No result image uploaded. Complete the commission anyway?'
              : 'Change status to "$label"?',
          style: GoogleFonts.poppins(color: Colors.white70, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.poppins(color: Colors.white54)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _stepColor(newStatus),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Yes, change',
                style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
    if (confirmed == true) await _updateStatus(newStatus);
  }

  String _label(String status) {
    switch (status) {
      case 'pending':     return 'Pending';
      case 'in_progress': return 'In Progress';
      case 'revision':    return 'Revision';
      case 'completed':   return 'Completed';
      case 'cancelled':   return 'Cancelled';
      default:            return status;
    }
  }

  IconData _stepIcon(String status) {
    switch (status) {
      case 'pending':     return Icons.hourglass_empty;
      case 'in_progress': return Icons.brush_outlined;
      case 'revision':    return Icons.edit_note_outlined;
      case 'completed':   return Icons.check_circle_outline;
      default:            return Icons.circle_outlined;
    }
  }

  Color _stepColor(String status) {
    switch (status) {
      case 'pending':     return const Color(0xFFF59E0B);
      case 'in_progress': return const Color(0xFF2196F3);
      case 'revision':    return const Color(0xFFFF9800);
      case 'completed':   return const Color(0xFF4CAF50);
      case 'cancelled':   return const Color(0xFFFF5252);
      default:            return Colors.grey;
    }
  }
}






