import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../services/auth_service.dart';
import '../widgets/auth_dialog.dart';

class FormArtistRequestPage extends StatefulWidget {
  const FormArtistRequestPage({super.key});

  static Future<void> push(BuildContext context) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const FormArtistRequestPage()),
    );
  }

  @override
  State<FormArtistRequestPage> createState() =>
      _FormArtistRequestPageState();
}

class _FormArtistRequestPageState extends State<FormArtistRequestPage> {
  static const _formspreeUrl = 'https://formspree.io/f/mbgyjndw';

  final _formKey = GlobalKey<FormState>();

  // Controllers
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _portfolioCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _socialCtrl;

  String _artStyle = '';
  bool _agreeTerms = false;
  bool _loading = false;
  bool _submitted = false;

  static const _artStyles = [
    'Illustration',
    'Character Design',
    'VTuber / Live2D',
    'Furry / Anthro',
    'Fanart',
    'Comic / Manga',
    'YCH',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    final user = AuthService.currentUser;
    _nameCtrl = TextEditingController(text: user?.username ?? '');
    _emailCtrl = TextEditingController(text: user?.email ?? '');
    _usernameCtrl = TextEditingController(text: user?.username ?? '');
    _portfolioCtrl = TextEditingController();
    _bioCtrl = TextEditingController();
    _socialCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _usernameCtrl.dispose();
    _portfolioCtrl.dispose();
    _bioCtrl.dispose();
    _socialCtrl.dispose();
    super.dispose();
  }

  // ─── SUBMIT ────────────────────────────────────────────────
  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreeTerms) {
      _showSnack('You must agree to the terms & conditions first.',
          isError: true);
      return;
    }

    setState(() => _loading = true);

    try {
      final user = AuthService.currentUser;
      final res = await http.post(
        Uri.parse(_formspreeUrl),
        headers: {'Content-Type': 'application/json', 'Accept': 'application/json'},
        body: jsonEncode({
          'name': _nameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'username': _usernameCtrl.text.trim(),
          'user_id': user?.id.toString() ?? '-',
          'portfolio_url': _portfolioCtrl.text.trim(),
          'art_style': _artStyle,
          'bio': _bioCtrl.text.trim(),
          'social_media': _socialCtrl.text.trim(),
          'subject': '[Artist Request] ${_usernameCtrl.text.trim()} ingin menjadi Artist',
          'message':
              'User ${_usernameCtrl.text.trim()} (ID: ${user?.id ?? "-"}, email: ${_emailCtrl.text.trim()}) '
              'meminta role upgrade ke Artist.\n\n'
              'Portfolio: ${_portfolioCtrl.text.trim()}\n'
              'Art Style: $_artStyle\n'
              'Bio: ${_bioCtrl.text.trim()}\n'
              'Social Media: ${_socialCtrl.text.trim()}',
        }),
      ).timeout(const Duration(seconds: 15));

      if (res.statusCode == 200 || res.statusCode == 201) {
        setState(() => _submitted = true);
      } else {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _showSnack(
            data['error'] as String? ?? 'Failed to submit form. Please try again.',
            isError: true);
      }
    } catch (_) {
      _showSnack('Cannot connect to server.', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
        backgroundColor:
            isError ? const Color(0xFFE53935) : const Color(0xFF43A047),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  // ─── BUILD ─────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF12131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12131A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Artist Request',
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16),
        ),
        centerTitle: true,
      ),
      body: _submitted ? _buildSuccess() : _buildForm(),
    );
  }

  // ─── SUCCESS STATE ─────────────────────────────────────────
  Widget _buildSuccess() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: Color(0xFF1E3A28),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  color: Color(0xFFB5FF3A), size: 44),
            ),
            const SizedBox(height: 24),
            Text(
              'Request Submitted! 🎨',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 12),
            Text(
              'An admin will review your request and contact you via email.\n\nUsually processed within 1-3 business days.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  color: Colors.white54, fontSize: 13.5, height: 1.6),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB5FF3A),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: Text('Back',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700, fontSize: 14)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── FORM ──────────────────────────────────────────────────
  Widget _buildForm() {
    final user = AuthService.currentUser;

    // Redirect if not logged in
    if (user == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline,
                  color: Colors.white38, size: 56),
              const SizedBox(height: 16),
              Text('Please log in first',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('You need to log in to submit an artist request.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      color: Colors.white54, fontSize: 13)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => AuthDialog.showLogin(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFB5FF3A),
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                ),
                child: Text('Log in',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700, fontSize: 14)),
              ),
            ],
          ),
        ),
      );
    }

    // Already artist
    if (user.role == 'artist') {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.verified, color: Color(0xFFB5FF3A), size: 64),
              const SizedBox(height: 16),
              Text('You are already an Artist ✨',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Text('Your account is already an artist. No need to submit a request again.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                      color: Colors.white54, fontSize: 13)),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2C2D3E),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 32, vertical: 14),
                ),
                child: Text('Back',
                    style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w700, fontSize: 14)),
              ),
            ],
          ),
        ),
      );
    }

    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          // ── Info banner ────────────────────────────────
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF1A2A1E),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: const Color(0xFFB5FF3A).withValues(alpha: 0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline,
                    color: Color(0xFFB5FF3A), size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Admin will review this form and upgrade your role to Artist.',
                    style: GoogleFonts.poppins(
                        color: Colors.white70, fontSize: 12, height: 1.5),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Nama ──────────────────────────────────────
          _label('Full Name *'),
          _field(
            controller: _nameCtrl,
            hint: 'Your name',
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Name is required' : null,
          ),
          const SizedBox(height: 16),

          // ── Email ─────────────────────────────────────
          _label('Email *'),
          _field(
            controller: _emailCtrl,
            hint: 'email@example.com',
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email is required';
              if (!v.contains('@')) return 'Invalid email';
              return null;
            },
          ),
          const SizedBox(height: 16),

          // ── Username ──────────────────────────────────
          _label('AVen Username *'),
          _field(
            controller: _usernameCtrl,
            hint: 'Your AVen account username',
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Username is required' : null,
          ),
          const SizedBox(height: 16),

          // ── Portfolio ─────────────────────────────────
          _label('Portfolio Link *'),
          _field(
            controller: _portfolioCtrl,
            hint: 'https://twitter.com/username or portfolio link',
            keyboardType: TextInputType.url,
            validator: (v) =>
                (v == null || v.trim().isEmpty)
                    ? 'Portfolio is required'
                    : null,
          ),
          const SizedBox(height: 16),

          // ── Art Style ─────────────────────────────────
          _label('Art Style *'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1F2E),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF3A3D52)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _artStyle.isEmpty ? null : _artStyle,
                hint: Text('Select art style',
                    style: GoogleFonts.poppins(
                        color: Colors.white38, fontSize: 13)),
                dropdownColor: const Color(0xFF1E1F2E),
                isExpanded: true,
                items: _artStyles
                    .map((s) => DropdownMenuItem(
                          value: s,
                          child: Text(s,
                              style: GoogleFonts.poppins(
                                  color: Colors.white, fontSize: 13)),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _artStyle = v ?? ''),
              ),
            ),
          ),
          if (_artStyle.isEmpty && _loading)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text('Art style is required',
                  style: GoogleFonts.poppins(
                      color: Colors.redAccent, fontSize: 11)),
            ),
          const SizedBox(height: 16),

          // ── Bio ───────────────────────────────────────
          _label('About You (Bio)'),
          _field(
            controller: _bioCtrl,
            hint:
                'Tell us a bit about yourself, your art experience, and your specialty...',
            maxLines: 4,
          ),
          const SizedBox(height: 16),

          // ── Social Media ──────────────────────────────
          _label('Social Media / Other Contact'),
          _field(
            controller: _socialCtrl,
            hint: '@username Twitter, Instagram, etc',
          ),
          const SizedBox(height: 24),

          // ── Terms checkbox ────────────────────────────
          Row(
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
                  side: const BorderSide(color: Colors.white38),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'I confirm that the information I provided is accurate and I understand the review process takes 1-3 business days.',
                  style: GoogleFonts.poppins(
                      color: Colors.white54, fontSize: 12, height: 1.5),
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),

          // ── Submit button ─────────────────────────────
          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: _loading ? null : _submit,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB5FF3A),
                foregroundColor: Colors.black,
                disabledBackgroundColor: const Color(0xFF2C2D3E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
              ),
              child: _loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.5, color: Colors.black),
                    )
                  : Text(
                      'Submit Request',
                      style: GoogleFonts.poppins(
                          fontSize: 15, fontWeight: FontWeight.w700),
                    ),
            ),
          ),
          const SizedBox(height: 12),

          // ── Note ──────────────────────────────────────
          Text(
            'This form is submitted to admin via Formspree.\nAdmin will contact you via email.',
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
                color: Colors.white24, fontSize: 11, height: 1.5),
          ),
        ],
      ),
    );
  }

  // ─── HELPERS ───────────────────────────────────────────────
  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text,
          style: GoogleFonts.poppins(
              color: Colors.white70,
              fontSize: 13,
              fontWeight: FontWeight.w600)),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 13),
        filled: true,
        fillColor: const Color(0xFF1E1F2E),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF3A3D52)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFF3A3D52)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFB5FF3A), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        errorStyle: GoogleFonts.poppins(fontSize: 11),
      ),
    );
  }
}






