import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import '../services/auth_service.dart';

class EditProfilePage extends StatefulWidget {
  final Map<String, dynamic>? currentProfile;

  const EditProfilePage({super.key, this.currentProfile});

  static Future<bool?> push(BuildContext context,
      {Map<String, dynamic>? currentProfile}) {
    return Navigator.push<bool>(
      context,
      MaterialPageRoute(
          builder: (_) => EditProfilePage(currentProfile: currentProfile)),
    );
  }

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  static String get _base =>
      kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _portfolioCtrl;

  XFile? _profileImageFile;
  XFile? _bannerImageFile;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final p = widget.currentProfile;
    _usernameCtrl = TextEditingController(text: p?['username'] as String? ?? '');
    final artist = p?['artistProfile'] as Map<String, dynamic>?;
    _bioCtrl = TextEditingController(text: artist?['bio'] as String? ?? '');
    _portfolioCtrl = TextEditingController(text: artist?['portfolioUrl'] as String? ?? '');
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    _portfolioCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isProfile) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 85);
    if (picked != null) {
      setState(() {
        if (isProfile) _profileImageFile = picked;
        else _bannerImageFile = picked;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    try {
      final token = AuthService.currentUser!.token;
      final request = http.MultipartRequest('PATCH', Uri.parse('$_base/users/me'))
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['username'] = _usernameCtrl.text.trim()
        ..fields['bio'] = _bioCtrl.text.trim()
        ..fields['portfolioUrl'] = _portfolioCtrl.text.trim();

      if (_profileImageFile != null) {
        final bytes = await _profileImageFile!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'profilePicture', bytes, filename: _profileImageFile!.name));
      }
      if (_bannerImageFile != null) {
        final bytes = await _bannerImageFile!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'bannerImage', bytes, filename: _bannerImageFile!.name));
      }

      final streamed = await request.send().timeout(const Duration(seconds: 20));
      final res = await http.Response.fromStream(streamed);
      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 200 && data['success'] == true) {
        // Update local user data
        final updatedUser = data['data']['user'] as Map<String, dynamic>;
        AuthService.currentUser = AuthUser(
          id: updatedUser['id'] as int,
          username: updatedUser['username'] as String,
          email: updatedUser['email'] as String,
          role: updatedUser['role'] as String,
          profilePicture: updatedUser['profilePicture'] as String?,
          token: AuthService.currentUser!.token,
        );
        if (!mounted) return;
        _showSnack('Profile updated!', isError: false);
        Navigator.pop(context, true);
      } else {
        _showSnack(data['message'] as String? ?? 'Failed to update', isError: true);
      }
    } catch (e) {
      _showSnack('Cannot connect to server', isError: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showSnack(String msg, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.poppins(fontSize: 13)),
      backgroundColor: isError ? const Color(0xFFE53935) : const Color(0xFF43A047),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final isArtist = AuthService.currentUser?.role == 'artist';
    final p = widget.currentProfile;
    final artist = p?['artistProfile'] as Map<String, dynamic>?;
    final currentBanner = artist?['bannerImage'] as String?;
    final currentAvatar = p?['profilePicture'] as String?;

    return Scaffold(
      backgroundColor: const Color(0xFF12131A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF12131A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Edit Profile',
            style: GoogleFonts.poppins(
                color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: _loading ? null : _save,
            child: _loading
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFB5FF3A)))
                : Text('Save',
                    style: GoogleFonts.poppins(
                        color: const Color(0xFFB5FF3A),
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Banner picker ───────────────────────────
              if (isArtist) ...[
                GestureDetector(
                  onTap: () => _pickImage(false),
                  child: Stack(
                    children: [
                      Container(
                        height: 160,
                        width: double.infinity,
                        color: const Color(0xFF1E1F2E),
                        child: _bannerImageFile != null
                            ? kIsWeb
                                ? Image.network(_bannerImageFile!.path, fit: BoxFit.cover)
                                : Image.file(File(_bannerImageFile!.path), fit: BoxFit.cover)
                            : currentBanner != null
                                ? Image.network(currentBanner, fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Image.asset(
                                        'assets/images/guestBanner.webp', fit: BoxFit.cover))
                                : Image.asset('assets/images/guestBanner.webp',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => _bannerPlaceholder()),
                      ),
                      Positioned(
                        bottom: 10, right: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.6),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.camera_alt_outlined,
                                  color: Colors.white, size: 14),
                              const SizedBox(width: 6),
                              Text('Change banner',
                                  style: GoogleFonts.poppins(
                                      color: Colors.white, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // ── Avatar picker ───────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _pickImage(true),
                      child: Stack(
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: const Color(0xFF33354A),
                            backgroundImage: _profileImageFile != null
                                ? (kIsWeb
                                    ? NetworkImage(_profileImageFile!.path)
                                    : FileImage(File(_profileImageFile!.path))
                                        as ImageProvider)
                                : currentAvatar != null
                                    ? NetworkImage(currentAvatar)
                                    : null,
                            child: (_profileImageFile == null && currentAvatar == null)
                                ? Image.asset('assets/images/guestProfile.png',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => Text(
                                      (AuthService.currentUser?.username ?? 'U')[0].toUpperCase(),
                                      style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w700),
                                    ))
                                : null,
                          ),
                          Positioned(
                            bottom: 0, right: 0,
                            child: Container(
                              width: 28, height: 28,
                              decoration: const BoxDecoration(
                                color: Color(0xFFB5FF3A),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.camera_alt,
                                  color: Colors.black, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text('Tap to change\nprofile photo',
                        style: GoogleFonts.poppins(
                            color: Colors.white54, fontSize: 13)),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // ── Form fields ─────────────────────────────
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Username *'),
                    _field(
                      controller: _usernameCtrl,
                      hint: 'Your username',
                      validator: (v) =>
                          (v == null || v.trim().length < 3) ? 'At least 3 characters' : null,
                    ),

                    if (isArtist) ...[
                      const SizedBox(height: 20),
                      _label('Bio'),
                      _field(
                        controller: _bioCtrl,
                        hint: 'Tell people about yourself...',
                        maxLines: 4,
                      ),
                      const SizedBox(height: 20),
                      _label('Portfolio URL'),
                      _field(
                        controller: _portfolioCtrl,
                        hint: 'https://your-portfolio.com',
                        keyboardType: TextInputType.url,
                      ),
                    ],
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bannerPlaceholder() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_photo_alternate_outlined,
                color: Colors.white24, size: 36),
            const SizedBox(height: 8),
            Text('Add banner image',
                style: GoogleFonts.poppins(color: Colors.white38, fontSize: 13)),
          ],
        ),
      );

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(text,
            style: GoogleFonts.poppins(
                color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
      );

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
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
      ),
    );
  }
}
