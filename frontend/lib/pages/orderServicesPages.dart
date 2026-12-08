import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import '../utils/currency_format.dart';

class OrderServicesPage extends StatefulWidget {
  final Map<String, dynamic> service;

  const OrderServicesPage({super.key, required this.service});

  static Future<bool?> push(
      BuildContext context, Map<String, dynamic> service) {
    return Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => OrderServicesPage(service: service)),
    );
  }

  @override
  State<OrderServicesPage> createState() => _OrderServicesPageState();
}

class _OrderServicesPageState extends State<OrderServicesPage> {
  static String get _base {
    if (kIsWeb) return 'http://localhost:5000/api/v1';
    return kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';
  }

  final _formKey = GlobalKey<FormState>();

  // ── Contact fields ──────────────────────────────────────
  late final TextEditingController _nameCtrl;
  late final TextEditingController _discordCtrl;
  late final TextEditingController _twitterCtrl;
  late final TextEditingController _instagramCtrl;
  late final TextEditingController _twitchCtrl;
  late final TextEditingController _youtubeCtrl;

  // ── License ──────────────────────────────────────────────
  // 0=Personal(default), 1=Commercial Content(+50%), 2=Commercial Merch(+100%)
  int _licenseIndex = 0;

  // ── References ──────────────────────────────────────────
  final List<XFile> _uploadedFiles = [];
  final TextEditingController _linkCtrl = TextEditingController();
  final List<String> _addedLinks = [];

  // ── Stream permission ────────────────────────────────────
  // null = not selected, 0=Yes, 1=WIP not ok, 2=Other
  int? _streamPermission;
  final TextEditingController _streamOtherCtrl = TextEditingController();

  // ── Deadline ─────────────────────────────────────────────
  DateTime? _deadline;

  // ── Extra info / description ─────────────────────────────
  final TextEditingController _extraCtrl = TextEditingController();

  // ── Terms checkbox ───────────────────────────────────────
  bool _agreeTerms = false;

  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final user = AuthService.currentUser;
    _nameCtrl = TextEditingController(text: user?.username ?? '');
    _discordCtrl = TextEditingController();
    _twitterCtrl = TextEditingController();
    _instagramCtrl = TextEditingController();
    _twitchCtrl = TextEditingController();
    _youtubeCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _discordCtrl.dispose();
    _twitterCtrl.dispose();
    _instagramCtrl.dispose();
    _twitchCtrl.dispose();
    _youtubeCtrl.dispose();
    _linkCtrl.dispose();
    _streamOtherCtrl.dispose();
    _extraCtrl.dispose();
    super.dispose();
  }

  // ── Price calculation ─────────────────────────────────────
  double get _basePrice {
    final raw = widget.service['price']?.toString() ?? '0';
    return double.tryParse(raw) ?? 0;
  }

  double get _subtotal {
    if (_licenseIndex == 1) return _basePrice * 1.5;
    if (_licenseIndex == 2) return _basePrice * 2.0;
    return _basePrice;
  }

  // ── Submit ────────────────────────────────────────────────
  Future<void> _placeOrder() async {
    if (!_formKey.currentState!.validate()) return;
    if (_streamPermission == null) {
      _showSnack('Pilih izin streaming terlebih dahulu', isError: true);
      return;
    }
    if (!_agreeTerms) {
      _showSnack('Kamu harus menyetujui syarat terlebih dahulu', isError: true);
      return;
    }

    setState(() => _loading = true);

    try {
      final token = AuthService.currentUser!.token;
      final serviceId = widget.service['id'] as int;

      // Mapping license index ke string
      const licenses = [
        'Personal',
        'Commercial: Content (+50%)',
        'Commercial: Merchandising (+100%)',
      ];

      // Stream permission string
      String streamPermText;
      if (_streamPermission == 0) {
        streamPermText = 'Yes';
      } else if (_streamPermission == 1) {
        streamPermText = 'Not while WIP but final work is ok';
      } else {
        streamPermText = 'Other: ${_streamOtherCtrl.text.trim()}';
      }

      // Deadline sebagai ISO string atau null
      final deadlineStr = _deadline != null
          ? '${_deadline!.year}-${_deadline!.month.toString().padLeft(2, '0')}-${_deadline!.day.toString().padLeft(2, '0')}'
          : null;

      // Payload terstruktur — social media TIDAK dikirim
      final payload = {
        'serviceId': serviceId,
        'customerName': _nameCtrl.text.trim(),
        'license': licenses[_licenseIndex],
        'referenceLinks': _addedLinks,
        'streamPermission': streamPermText,
        'deadline': deadlineStr,
        'extraInfo': _extraCtrl.text.trim(),
      };

      final res = await http
          .post(
            Uri.parse('$_base/commissions'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));

      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 201 && data['success'] == true) {
        // Upload file referensi jika ada
        final commissionId = data['data']['commission']['id'] as int?;
        if (commissionId != null && _uploadedFiles.isNotEmpty) {
          for (final file in _uploadedFiles) {
            await _uploadReferenceFile(commissionId, file, token);
          }
        }

        if (!mounted) return;
        await _showSuccessDialog();
        if (mounted) Navigator.pop(context, true);
      } else {
        final msg = data['message'] ?? 'Gagal membuat order';
        _showSnack(msg, isError: true);
      }
    } catch (e) {
      _showSnack('Tidak dapat terhubung ke server: $e', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _uploadReferenceFile(
      int commissionId, XFile file, String token) async {
    try {
      final bytes = await file.readAsBytes();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_base/commissions/$commissionId/files'),
      )
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['fileType'] = 'reference'
        ..files.add(http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: file.name,
        ));
      await request.send().timeout(const Duration(seconds: 30));
    } catch (_) {
      // Upload file gagal — tidak block order utama
    }
  }

  Future<void> _showSuccessDialog() async {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: const Color(0xFF1E2035),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                    color: Color(0xFF1E3A28), shape: BoxShape.circle),
                child: const Icon(Icons.check_rounded,
                    color: Color(0xFFB5FF3A), size: 40),
              ),
              const SizedBox(height: 20),
              Text('Request Terkirim! 🎨',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              Text(
                'Commission request kamu sudah dikirim ke artist.\nArtist akan segera merespons.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                    color: Colors.white54, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB5FF3A),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: Text('OK',
                      style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w700, fontSize: 14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor:
            isError ? const Color(0xFFE53935) : const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── BUILD ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final s = widget.service;
    final title = s['title'] as String? ?? '';
    final price = s['price']?.toString() ?? '0';
    final thumbnail = s['thumbnail'] as String?;
    final artistUsername = s['artistUsername'] as String? ?? 'Artist';
    final categoryName = s['categoryName'] as String? ?? 'Other';
    final desc = s['description'] as String? ?? '';

    return Scaffold(
      backgroundColor: const Color(0xFF12131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12131A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white, size: 22),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
              icon: const Icon(Icons.share_outlined,
                  color: Colors.white54, size: 20),
              onPressed: () {}),
          IconButton(
              icon: const Icon(Icons.more_horiz,
                  color: Colors.white54, size: 22),
              onPressed: () {}),
          IconButton(
              icon: const Icon(Icons.bookmark_border,
                  color: Colors.white54, size: 20),
              onPressed: () {}),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            // ══ SERVICE INFO ══════════════════════════════
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(categoryName,
                      style: GoogleFonts.poppins(
                          color: Colors.white54, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(title,
                      style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800)),
                  Text('From ${formatIDR(price)}',
                      style: GoogleFonts.poppins(
                          color: Colors.white70, fontSize: 14)),
                  const SizedBox(height: 14),

                  // License checkboxes (read-only display on service info)
                  _licenseDisplayRow(
                      true, 'Personal', 'Included', const Color(0xFF4CAF50)),
                  _licenseDisplayRow(false, 'Commercial: Content', '+50%',
                      Colors.white38),
                  _licenseDisplayRow(
                      false, 'Commercial: Merchandising', '+100%',
                      Colors.white38),
                  const SizedBox(height: 16),
                ],
              ),
            ),

            // Thumbnail
            if (thumbnail != null)
              Container(
                height: 260,
                color: Colors.black,
                child: Stack(
                  children: [
                    Center(
                      child: Image.network(
                        thumbnail,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => Container(
                            height: 260,
                            color: const Color(0xFF1A1A2E)),
                      ),
                    ),
                    // verified badge
                    const Positioned(
                      top: 10,
                      left: 14,
                      child: CircleAvatar(
                        radius: 12,
                        backgroundColor: Color(0xFF4CAF50),
                        child: Icon(Icons.check,
                            color: Colors.white, size: 14),
                      ),
                    ),
                  ],
                ),
              ),

            // Artist row
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: const Color(0xFF33354A),
                    child: Text(
                      artistUsername.isNotEmpty
                          ? artistUsername[0].toUpperCase()
                          : '?',
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontSize: 15),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(artistUsername,
                                style: GoogleFonts.poppins(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 14)),
                            const SizedBox(width: 4),
                            const Icon(Icons.verified,
                                color: Colors.blue, size: 14),
                            const SizedBox(width: 2),
                            const Icon(Icons.verified,
                                color: Colors.purple, size: 14),
                          ],
                        ),
                        Text('@$artistUsername',
                            style: GoogleFonts.poppins(
                                color: Colors.white38, fontSize: 12)),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF33354A),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('Follow',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),

            // Artist note
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1F2E),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  desc.isNotEmpty
                      ? desc
                      : 'Thanks for considering me for your commission!\nPlease only start a request if you find the service details and my Terms of Service acceptable.',
                  style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 13,
                      height: 1.55),
                ),
              ),
            ),

            const SizedBox(height: 20),
            _divider(),

            // ══ FORM ══════════════════════════════════════
            _formSection('Your name*', null,
                child: _textField(
                  controller: _nameCtrl,
                  hint: 'Your name',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                )),

            _divider(),

            // Contact details
            _sectionHeader('Your contact details', trailing: 'Required'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Row(
                children: [
                  const Icon(Icons.email_outlined,
                      color: Colors.white38, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    AuthService.currentUser?.email ?? 'your@email.com',
                    style: GoogleFonts.poppins(
                        color: Colors.white70, fontSize: 13),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF33354A),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('Update',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
              child: Row(
                children: [
                  const Icon(Icons.lock_outline,
                      color: Colors.white24, size: 13),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Email is NOT shared with ANYONE. Only used by AVen for request updates.',
                      style: GoogleFonts.poppins(
                          color: Colors.white38,
                          fontSize: 11,
                          height: 1.4),
                    ),
                  ),
                ],
              ),
            ),

            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerRight,
                child: Text('Recommended',
                    style: GoogleFonts.poppins(
                        color: Colors.white38, fontSize: 11)),
              ),
            ),
            const SizedBox(height: 6),
            _socialField(
                Icons.discord, 'Discord', 'Username', _discordCtrl),
            _socialField(Icons.alternate_email, 'twitter.com/',
                'Username', _twitterCtrl),
            _socialField(Icons.camera_alt_outlined,
                'instagram.com/', 'Username', _instagramCtrl),
            _socialField(Icons.tv_outlined, 'twitch.tv/',
                'Username', _twitchCtrl),
            _socialField(Icons.play_circle_outline,
                'youtube.com/', 'Username', _youtubeCtrl),

            _divider(),

            // License usage
            _sectionHeader('How will you be using this commission?*',
                subtitle: 'Choose the licenses you need.'),
            _licenseTile(0, 'Personal', 'Included'),
            _licenseTile(1, 'Commercial: Content', '+50%'),
            _licenseTile(2, 'Commercial: Merchandising', '+100%'),
            const SizedBox(height: 8),

            _divider(),

            // References
            _sectionHeader('References and files',
                subtitle:
                    'Character reference sheets, PSD for rigging, mood boards, sample of poses / angles / expressions, any other relevant files or links.'),
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _outlineButton(Icons.cloud_upload_outlined, 'Upload file',
                      onTap: _pickFile),
                  _outlineButton(Icons.link, 'Add link',
                      onTap: _addLink),
                ],
              ),
            ),
            if (_addedLinks.isNotEmpty)
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: _addedLinks
                      .map((l) => Chip(
                            label: Text(l,
                                style: GoogleFonts.poppins(
                                    color: Colors.white, fontSize: 11)),
                            backgroundColor:
                                const Color(0xFF33354A),
                            deleteIconColor: Colors.white38,
                            onDeleted: () =>
                                setState(() => _addedLinks.remove(l)),
                          ))
                      .toList(),
                ),
              ),
            if (_uploadedFiles.isNotEmpty)
              Padding(
                padding:
                    const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Text(
                    '${_uploadedFiles.length} file(s) selected',
                    style: GoogleFonts.poppins(
                        color: Colors.white38, fontSize: 12)),
              ),

            _divider(),

            // Stream permission
            _sectionHeader(
                'May I publicly stream / share the\nwork with credit?*',
                trailing: 'Choose 1'),
            _radioTile(0, 'Yes'),
            _radioTile(1, 'Not while WIP but final work is ok'),
            _radioTileOther(2, 'Other'),
            const SizedBox(height: 8),

            _divider(),

            // Deadline
            _sectionHeader('Do you have a deadline for this project?',
                subtitle:
                    'Refers to your preferred completion date. Artists are not required to deliver by this date. Once you receive a proposal, make sure the guaranteed delivery date fits with your timeline before accepting. Rush order fees may apply.'),
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: GestureDetector(
                onTap: _pickDeadline,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1F2E),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: const Color(0xFF3A3D52)),
                  ),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _deadline != null
                            ? '${_deadline!.day.toString().padLeft(2, '0')}/${_deadline!.month.toString().padLeft(2, '0')}/${_deadline!.year}'
                            : 'dd/mm/yyyy',
                        style: GoogleFonts.poppins(
                          color: _deadline != null
                              ? Colors.white
                              : Colors.white38,
                          fontSize: 13,
                        ),
                      ),
                      const Icon(Icons.calendar_today_outlined,
                          color: Colors.white38, size: 18),
                    ],
                  ),
                ),
              ),
            ),

            _divider(),

            // Extra info
            _sectionHeader(
                'Extra info - Please keep character\ndescription as brief as possible',
                subtitle:
                    'Pose, traits, multiple characters, add-ons, etc.'),
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: TextFormField(
                controller: _extraCtrl,
                maxLines: 5,
                style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Your answer',
                  hintStyle: GoogleFonts.poppins(
                      color: Colors.white24, fontSize: 13),
                  filled: true,
                  fillColor: const Color(0xFF1E1F2E),
                  contentPadding: const EdgeInsets.all(14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF3A3D52)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFF3A3D52)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(
                        color: Color(0xFFB5FF3A), width: 1.5),
                  ),
                ),
              ),
            ),

            _divider(),

            // Quick math
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1F2E),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(Icons.calculate_outlined,
                        color: Colors.white54, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Quick math',
                          style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 14)),
                      Text('Internal reference use only',
                          style: GoogleFonts.poppins(
                              color: Colors.white38, fontSize: 11)),
                    ],
                  ),
                  const Spacer(),
                  const Icon(Icons.keyboard_arrow_up,
                      color: Colors.white38),
                ],
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Column(
                children: [
                  _priceRow('Base price', 'From service',
                      formatIDR(price)),
                  const SizedBox(height: 10),
                  _priceRow(
                      'Project subtotal',
                      'For all services',
                      formatIDR(_subtotal.toString())),
                ],
              ),
            ),
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 10, 20, 16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline,
                      color: Colors.white38, size: 14),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Note that this is an auto-generated estimate based on your request and should not be considered as the final price of the commission. The artist may quote you a different price after reviewing your request.',
                      style: GoogleFonts.poppins(
                          color: Colors.white38,
                          fontSize: 11,
                          height: 1.5),
                    ),
                  ),
                ],
              ),
            ),

            _divider(),

            // Terms agree
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: Checkbox(
                      value: _agreeTerms,
                      onChanged: (v) =>
                          setState(() => _agreeTerms = v ?? false),
                      activeColor: const Color(0xFFB5FF3A),
                      checkColor: Colors.black,
                      side:
                          const BorderSide(color: Colors.white38),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'I understand that submitting this request does not guarantee that ${ widget.service['artistUsername'] ?? 'the artist'} will accept my commission*',
                      style: GoogleFonts.poppins(
                          color: Colors.white70,
                          fontSize: 13,
                          height: 1.4),
                    ),
                  ),
                ],
              ),
            ),

            // Submit button
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _loading ? null : _placeOrder,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _agreeTerms
                        ? const Color(0xFFB5FF3A)
                        : const Color(0xFF2C2D3E),
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                        const Color(0xFF2C2D3E),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.black))
                      : Text('Submit',
                          style: GoogleFonts.poppins(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: _agreeTerms
                                  ? Colors.black
                                  : Colors.white38)),
                ),
              ),
            ),

            // Footer note
            Padding(
              padding:
                  const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: GoogleFonts.poppins(
                      color: Colors.white38, fontSize: 12),
                  children: const [
                    TextSpan(
                        text:
                            'By submitting a request, you agree to AVen\'s '),
                    TextSpan(
                      text: 'Terms of Service',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          decoration:
                              TextDecoration.underline),
                    ),
                    TextSpan(
                        text: ' and acknowledge you\'ve read our '),
                    TextSpan(
                      text: 'Privacy Policy',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          decoration:
                              TextDecoration.underline),
                    ),
                    TextSpan(text: '.'),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── HELPER WIDGETS ────────────────────────────────────────

  Widget _divider() => const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Divider(color: Colors.white10, height: 1),
      );

  Widget _sectionHeader(String title,
      {String? subtitle, String? trailing}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(title,
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.3)),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Text(trailing,
                    style: GoogleFonts.poppins(
                        color: Colors.white38, fontSize: 11)),
              ]
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle,
                style: GoogleFonts.poppins(
                    color: Colors.white38, fontSize: 12, height: 1.4)),
          ],
        ],
      ),
    );
  }

  Widget _formSection(String title, String? subtitle,
      {required Widget child}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(title, subtitle: subtitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: child,
        ),
      ],
    );
  }

  Widget _textField({
    required TextEditingController controller,
    required String hint,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      style:
          GoogleFonts.poppins(color: Colors.white, fontSize: 13),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(
            color: Colors.white38, fontSize: 13),
        filled: true,
        fillColor: const Color(0xFF1E1F2E),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFF3A3D52)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Color(0xFF3A3D52)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: Color(0xFFB5FF3A), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Colors.redAccent),
        ),
      ),
    );
  }

  Widget _socialField(IconData icon, String prefix, String hint,
      TextEditingController ctrl) {
    return Padding(
      padding:
          const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF1E1F2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF3A3D52)),
        ),
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 12),
              child: Icon(icon, color: Colors.white38, size: 18),
            ),
            if (prefix.length > 2)
              Text(prefix,
                  style: GoogleFonts.poppins(
                      color: Colors.white38, fontSize: 13)),
            Expanded(
              child: TextField(
                controller: ctrl,
                style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: GoogleFonts.poppins(
                      color: Colors.white24, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _licenseDisplayRow(
      bool checked, String label, String badge, Color badgeColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          // Personal → ✓, Commercial → ✗ (tanpa kotak)
          Icon(
            checked ? Icons.check : Icons.close,
            color: checked ? const Color(0xFF4CAF50) : Colors.white38,
            size: 18,
          ),
          const SizedBox(width: 10),
          Text(label,
              style: GoogleFonts.poppins(
                  color: checked ? Colors.white : Colors.white54,
                  fontSize: 13)),
          const Spacer(),
          Text(badge,
              style: GoogleFonts.poppins(
                  color: badgeColor,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _licenseTile(int idx, String label, String badge) {
    final selected = _licenseIndex == idx;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 2),
      child: GestureDetector(
        onTap: () => setState(() => _licenseIndex = idx),
        child: Row(
          children: [
            Icon(
              selected ? Icons.check : Icons.close,
              color: selected ? const Color(0xFF4CAF50) : Colors.white38,
              size: 18,
            ),
            const SizedBox(width: 10),
            Text(label,
                style: GoogleFonts.poppins(
                    color: selected ? Colors.white : Colors.white54,
                    fontSize: 13)),
            const Spacer(),
            Text(badge,
                style: GoogleFonts.poppins(
                    color: selected
                        ? const Color(0xFF4CAF50)
                        : Colors.white38,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }

  Widget _outlineButton(IconData icon, String label,
      {required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
            horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white70, size: 15),
            const SizedBox(width: 6),
            Text(label,
                style: GoogleFonts.poppins(
                    color: Colors.white70, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _radioTile(int idx, String label) {
    final selected = _streamPermission == idx;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
      child: GestureDetector(
        onTap: () => setState(() => _streamPermission = idx),
        child: Row(
          children: [
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: selected
                        ? const Color(0xFFB5FF3A)
                        : Colors.white24,
                    width: 2),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: Color(0xFFB5FF3A),
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 10),
            Text(label,
                style: GoogleFonts.poppins(
                    color: Colors.white, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _radioTileOther(int idx, String hint) {
    final selected = _streamPermission == idx;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => setState(() => _streamPermission = idx),
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: selected
                        ? const Color(0xFFB5FF3A)
                        : Colors.white24,
                    width: 2),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                            color: Color(0xFFB5FF3A),
                            shape: BoxShape.circle),
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _streamOtherCtrl,
              onTap: () => setState(() => _streamPermission = idx),
              style: GoogleFonts.poppins(
                  color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: GoogleFonts.poppins(
                    color: Colors.white38, fontSize: 13),
                filled: true,
                fillColor: const Color(0xFF1E1F2E),
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: Color(0xFF3A3D52)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide:
                      const BorderSide(color: Color(0xFF3A3D52)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                      color: Color(0xFFB5FF3A), width: 1.5),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _priceRow(
      String title, String subtitle, String amount) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600)),
              Text(subtitle,
                  style: GoogleFonts.poppins(
                      color: Colors.white38, fontSize: 11)),
            ],
          ),
        ),
        Text(amount,
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600)),
        const SizedBox(width: 6),
        Text('IDR',
            style: GoogleFonts.poppins(
                color: Colors.white38, fontSize: 13)),
      ],
    );
  }

  // ─── ACTIONS ───────────────────────────────────────────────
  Future<void> _pickFile() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      setState(() => _uploadedFiles.add(picked));
    }
  }

  Future<void> _addLink() async {
    _linkCtrl.clear();
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1E2035),
        title: Text('Add reference link',
            style: GoogleFonts.poppins(
                color: Colors.white, fontWeight: FontWeight.w700)),
        content: TextField(
          controller: _linkCtrl,
          style: GoogleFonts.poppins(
              color: Colors.white, fontSize: 13),
          keyboardType: TextInputType.url,
          decoration: InputDecoration(
            hintText: 'https://...',
            hintStyle: GoogleFonts.poppins(
                color: Colors.white38, fontSize: 13),
            filled: true,
            fillColor: const Color(0xFF33354A),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style: GoogleFonts.poppins(color: Colors.white38)),
          ),
          TextButton(
            onPressed: () {
              final link = _linkCtrl.text.trim();
              if (link.isNotEmpty) {
                setState(() => _addedLinks.add(link));
              }
              Navigator.pop(context);
            },
            child: Text('Add',
                style: GoogleFonts.poppins(
                    color: const Color(0xFFB5FF3A),
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDeadline() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 7)),
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      builder: (_, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFFB5FF3A),
            onPrimary: Colors.black,
            surface: Color(0xFF1E2035),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _deadline = picked);
  }
}






