import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';

class CommissFormDialog extends StatefulWidget {
  final Map<String, dynamic> service;

  const CommissFormDialog({super.key, required this.service});

  static Future<void> show(BuildContext context, Map<String, dynamic> service) {
    return showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.85),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1300, maxHeight: 900),
          child: CommissFormDialog(service: service),
        ),
      ),
    );
  }

  @override
  State<CommissFormDialog> createState() => _CommissFormDialogState();
}

class _CommissFormDialogState extends State<CommissFormDialog> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _projectDetailCtrl = TextEditingController();
  final _discordCtrl = TextEditingController();
  final _twitterCtrl = TextEditingController();
  final _instagramCtrl = TextEditingController();
  final _twitchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  bool _loading = false;
  String? _error;
  String? _success;

  final ImagePicker _picker = ImagePicker();
  XFile? _referenceImage;

  static String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'http://10.0.2.2:5000/api/v1';

  @override
  void initState() {
    super.initState();
    final user = AuthService.currentUser;
    if (user != null) {
      _emailCtrl.text = user.email;
      _nameCtrl.text = user.username;
    }
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _projectDetailCtrl.dispose();
    _discordCtrl.dispose();
    _twitterCtrl.dispose();
    _instagramCtrl.dispose();
    _twitchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) setState(() => _referenceImage = image);
    } catch (e) {
      setState(() => _error = 'Gagal mengambil gambar: $e');
    }
  }

  Future<void> _submitCommission() async {
    if (_projectDetailCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Deskripsi project wajib diisi');
      return;
    }
    final token = AuthService.currentUser?.token;
    if (token == null) {
      setState(() => _error = 'Silakan login terlebih dahulu');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _success = null;
    });

    try {
      final serviceId = widget.service['id'] as int?;
      if (serviceId == null) throw Exception('Service tidak valid');

      final desc = '''
${_projectDetailCtrl.text.trim()}
---
Name: ${_nameCtrl.text.trim()}
Email: ${_emailCtrl.text.trim()}
${_discordCtrl.text.isNotEmpty ? 'Discord: ${_discordCtrl.text.trim()}' : ''}
${_twitterCtrl.text.isNotEmpty ? 'Twitter: ${_twitterCtrl.text.trim()}' : ''}
${_instagramCtrl.text.isNotEmpty ? 'Instagram: ${_instagramCtrl.text.trim()}' : ''}
${_twitchCtrl.text.isNotEmpty ? 'Twitch: ${_twitchCtrl.text.trim()}' : ''}
'''.trim();

      final res = await http.post(
        Uri.parse('$_base/commissions'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({'serviceId': serviceId, 'description': desc}),
      ).timeout(const Duration(seconds: 15));

      final data = jsonDecode(res.body) as Map<String, dynamic>;
      if (res.statusCode != 201 || data['success'] != true) {
        throw Exception(data['message'] ?? 'Gagal membuat commission');
      }

      final commissionId = data['data']['commission']['id'];

      if (_referenceImage != null) {
        final uploadReq = http.MultipartRequest(
          'POST',
          Uri.parse('$_base/commissions/$commissionId/files'),
        );
        uploadReq.headers['Authorization'] = 'Bearer $token';
        uploadReq.fields['fileType'] = 'reference';
        final bytes = await _referenceImage!.readAsBytes();
        uploadReq.files.add(http.MultipartFile.fromBytes(
          'image',
          bytes,
          filename: _referenceImage!.name,
        ));
        final uploadRes = await uploadReq.send().timeout(const Duration(seconds: 30));
        if (uploadRes.statusCode != 201) {
          setState(() {
            _loading = false;
            _success = 'Commission dibuat, tapi gambar referensi gagal di-upload.';
          });
          return;
        }
      }

      setState(() {
        _loading = false;
        _success = 'Commission berhasil dibuat!';
      });
      await Future.delayed(const Duration(seconds: 2));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _loading = false;
        _error = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final thumbnail = widget.service['thumbnail'] as String?;
    final serviceTitle =
        widget.service['title'] as String? ?? 'Commission Service';
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 700;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1A1D2E),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          // ── Top Bar ──────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child:
                      const Icon(Icons.close, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    serviceTitle,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.more_horiz, color: Colors.white70, size: 24),
              ],
            ),
          ),
          const Divider(color: Colors.white10, height: 1),

          // ── Main Content ─────────────────────────────────────
          Expanded(
            child: isMobile
                ? _buildMobileLayout(thumbnail)
                : _buildDesktopLayout(thumbnail),
          ),
        ],
      ),
    );
  }

  // ── MOBILE: stacked layout ────────────────────────────────
  Widget _buildMobileLayout(String? thumbnail) {
    return Stack(
      children: [
        SingleChildScrollView(
          controller: _scrollCtrl,
          padding: const EdgeInsets.only(bottom: 80),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Compact thumbnail strip
              if (thumbnail != null && thumbnail.isNotEmpty)
                SizedBox(
                  height: 160,
                  width: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(thumbnail, fit: BoxFit.cover,
                          errorBuilder: (_, e, s) => Container(
                                color: const Color(0xFF2A2D3E),
                                child: const Center(
                                    child: Icon(Icons.image,
                                        color: Colors.white24, size: 40)),
                              )),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              const Color(0xFF1A1D2E).withValues(alpha: 0.9),
                            ],
                          ),
                        ),
                      ),
                      const Positioned(
                        top: 10,
                        left: 10,
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: Color(0xFFB5FF3A),
                          child: Icon(Icons.check,
                              color: Colors.black, size: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              _buildForm(),
            ],
          ),
        ),
        _buildSubmitBar(isMobile: true),
      ],
    );
  }

  // ── DESKTOP: side-by-side layout ─────────────────────────
  Widget _buildDesktopLayout(String? thumbnail) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left: image
        Expanded(
          flex: 4,
          child: Padding(
            padding:
                const EdgeInsets.only(left: 24, right: 12, top: 16, bottom: 24),
            child: Container(
              decoration: BoxDecoration(
                border:
                    Border.all(color: const Color(0xFFB5FF3A), width: 2),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: thumbnail != null && thumbnail.isNotEmpty
                        ? Image.network(
                            thumbnail,
                            width: double.infinity,
                            height: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, e, s) => _imagePlaceholder(),
                          )
                        : _imagePlaceholder(),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      decoration: const BoxDecoration(
                          color: Color(0xFFB5FF3A),
                          shape: BoxShape.circle),
                      padding: const EdgeInsets.all(4),
                      child: const Icon(Icons.check,
                          color: Colors.black, size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        Container(width: 1, color: Colors.white12),

        // Right: form
        Expanded(
          flex: 6,
          child: Stack(
            children: [
              Scrollbar(
                controller: _scrollCtrl,
                thumbVisibility: true,
                child: SingleChildScrollView(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(32, 20, 32, 100),
                  child: _buildForm(),
                ),
              ),
              _buildSubmitBar(isMobile: false),
            ],
          ),
        ),
      ],
    );
  }

  // ── Shared form fields ────────────────────────────────────
  Widget _buildForm() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Error / success banners
          if (_error != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(_error!,
                  style: GoogleFonts.poppins(
                      color: Colors.redAccent, fontSize: 13)),
            ),
            const SizedBox(height: 14),
          ],
          if (_success != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                  color: const Color(0xFFB5FF3A).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8)),
              child: Text(_success!,
                  style: GoogleFonts.poppins(
                      color: const Color(0xFFB5FF3A),
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
            ),
            const SizedBox(height: 14),
          ],

          _label('Your name*'),
          const SizedBox(height: 8),
          _textField(_nameCtrl, 'Enter your name'),
          const SizedBox(height: 20),

          _label('What do you want to Commission?*'),
          const SizedBox(height: 4),
          Text(
            'Jelaskan sedetail mungkin: karakter, pose, ekspresi, background, dll.',
            style: GoogleFonts.poppins(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 8),
          _textField(_projectDetailCtrl,
              'Contoh: Commission halfbody OC karakter anime...',
              maxLines: 4),
          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Your contact details',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
              Text('Required',
                  style: GoogleFonts.poppins(
                      color: Colors.white38, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 10),

          // Email field
          Container(
            decoration: BoxDecoration(
                color: const Color(0xFF2A2D3E),
                borderRadius: BorderRadius.circular(10)),
            child: TextField(
              controller: _emailCtrl,
              style:
                  GoogleFonts.poppins(color: Colors.white, fontSize: 14),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.email_outlined,
                    color: Colors.white54, size: 20),
                hintText: 'Email',
                hintStyle:
                    GoogleFonts.poppins(color: Colors.white38),
                border: InputBorder.none,
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 16),
                suffixIcon: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: TextButton(
                    onPressed: () {},
                    style: TextButton.styleFrom(
                        backgroundColor: const Color(0xFF383B4E),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8))),
                    child: Text('Update',
                        style: GoogleFonts.poppins(
                            color: Colors.white, fontSize: 12)),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_outline,
                  color: Colors.white38, size: 13),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Email is NOT shared with anyone. Only used for request updates.',
                  style: GoogleFonts.poppins(
                      color: Colors.white38, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          Align(
            alignment: Alignment.centerRight,
            child: Text('Recommended',
                style: GoogleFonts.poppins(
                    color: Colors.white38, fontSize: 12)),
          ),
          const SizedBox(height: 8),
          _socialField(Icons.discord, 'Discord username', _discordCtrl),
          const SizedBox(height: 10),
          _socialField(
              Icons.alternate_email, 'Twitter username', _twitterCtrl),
          const SizedBox(height: 10),
          _socialField(Icons.camera_alt_outlined,
              'Instagram username', _instagramCtrl),
          const SizedBox(height: 10),
          _socialField(
              Icons.live_tv, 'Twitch username', _twitchCtrl),
          const SizedBox(height: 20),

          Text('Upload References',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(
            'Unggah gambar referensi karakter/pose (opsional).',
            style:
                GoogleFonts.poppins(color: Colors.white54, fontSize: 12),
          ),
          const SizedBox(height: 10),
          GestureDetector(
            onTap: _pickImage,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                  vertical: 20, horizontal: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF2A2D3E),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: _referenceImage != null
                      ? const Color(0xFFB5FF3A)
                      : Colors.white24,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    _referenceImage != null
                        ? Icons.check_circle
                        : Icons.cloud_upload_outlined,
                    color: const Color(0xFFB5FF3A),
                    size: 28,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _referenceImage != null
                        ? 'Terpilih: ${_referenceImage!.name}'
                        : 'Tap untuk upload gambar',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        color: _referenceImage != null
                            ? Colors.white
                            : Colors.white70,
                        fontSize: 13),
                  ),
                  const SizedBox(height: 4),
                  Text('PNG, JPG, GIF (max. 5MB)',
                      style: GoogleFonts.poppins(
                          color: Colors.white38, fontSize: 11)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  // ── Submit bar (positioned at bottom) ────────────────────
  Widget _buildSubmitBar({required bool isMobile}) {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 16 : 32, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1D2E),
          border: const Border(top: BorderSide(color: Colors.white10)),
        ),
        child: isMobile
            ? SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submitCommission,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB5FF3A),
                    disabledBackgroundColor: Colors.grey,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.black))
                      : Text('Continue to Payment',
                          style: GoogleFonts.poppins(
                              color: Colors.black,
                              fontWeight: FontWeight.w700,
                              fontSize: 14)),
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                        color: const Color(0xFFB5FF3A),
                        borderRadius: BorderRadius.circular(8)),
                    child: Text('Only 3 slots left',
                        style: GoogleFonts.poppins(
                            color: Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton(
                    onPressed: _loading ? null : _submitCommission,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFB5FF3A),
                      disabledBackgroundColor: Colors.grey,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 14),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.black))
                        : Text('Continue to Payment',
                            style: GoogleFonts.poppins(
                                color: Colors.black,
                                fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────
  Widget _imagePlaceholder() => Container(
        color: const Color(0xFF2A2D3E),
        child: const Center(
            child: Icon(Icons.image, color: Colors.white24, size: 50)),
      );

  Widget _label(String text) => Text(
        text,
        style: GoogleFonts.poppins(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w600),
      );

  Widget _textField(TextEditingController ctrl, String hint,
      {int maxLines = 1}) {
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFF2A2D3E),
          borderRadius: BorderRadius.circular(10)),
      child: TextField(
        controller: ctrl,
        maxLines: maxLines,
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.poppins(color: Colors.white38),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      ),
    );
  }

  Widget _socialField(
      IconData icon, String hint, TextEditingController ctrl) {
    return Container(
      decoration: BoxDecoration(
          color: const Color(0xFF2A2D3E),
          borderRadius: BorderRadius.circular(10)),
      child: TextField(
        controller: ctrl,
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, color: Colors.white54, size: 20),
          hintText: hint,
          hintStyle: GoogleFonts.poppins(color: Colors.white38),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}
