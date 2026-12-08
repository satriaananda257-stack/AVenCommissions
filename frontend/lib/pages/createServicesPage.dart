import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';

class CreateServicesPage extends StatefulWidget {
  const CreateServicesPage({super.key});

  static Future<void> push(BuildContext context) {
    return Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateServicesPage()),
    );
  }

  @override
  State<CreateServicesPage> createState() => _CreateServicesPageState();
}

class _CreateServicesPageState extends State<CreateServicesPage> {
  static String get _base {
    if (kIsWeb) return 'http://localhost:5000/api/v1';
    return kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';
  }

  final _formKey = GlobalKey<FormState>();

  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _daysCtrl = TextEditingController();

  List<Map<String, dynamic>> _categories = [];
  int? _selectedCategoryId;
  XFile? _thumbnail;
  bool _loading = false;
  bool _loadingCats = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _daysCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    final cats = await ApiService.getCategories();
    if (mounted) {
      setState(() {
        _categories = cats;
        _loadingCats = false;
      });
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (picked != null) setState(() => _thumbnail = picked);
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      _showSnack('Please select a category first', isError: true);
      return;
    }
    if (_thumbnail == null) {
      _showSnack('Thumbnail is required', isError: true);
      return;
    }

    setState(() => _loading = true);

    try {
      final token = AuthService.currentUser!.token;
      final uri = Uri.parse('$_base/services');
      final request = http.MultipartRequest('POST', uri)
        ..headers['Authorization'] = 'Bearer $token'
        ..fields['categoryId'] = _selectedCategoryId.toString()
        ..fields['title'] = _titleCtrl.text.trim()
        ..fields['description'] = _descCtrl.text.trim()
        ..fields['price'] = _priceCtrl.text.trim()
        ..fields['estimatedDays'] = _daysCtrl.text.trim();

      if (_thumbnail != null) {
        final bytes = await _thumbnail!.readAsBytes();
        request.files.add(http.MultipartFile.fromBytes(
          'thumbnail',
          bytes,
          filename: _thumbnail!.name,
        ));
      }

      final streamedRes = await request.send().timeout(const Duration(seconds: 20));
      final res = await http.Response.fromStream(streamedRes);
      final data = jsonDecode(res.body) as Map<String, dynamic>;

      if (res.statusCode == 201 && data['success'] == true) {
        if (!mounted) return;
        _showSnack('Service created successfully! 🎨', isError: false);
        Navigator.pop(context, true); // return true agar caller bisa refresh
      } else {
        _showSnack(data['message'] ?? 'Failed to create service', isError: true);
      }
    } catch (_) {
      _showSnack('Cannot connect to server', isError: true);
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
    final user = AuthService.currentUser;

    // Guard: hanya artist
    if (user == null || user.role != 'artist') {
      return Scaffold(
        backgroundColor: const Color(0xFF12131A),
        appBar: _appBar(),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, color: Colors.white38, size: 56),
                const SizedBox(height: 16),
                Text('Only Artists can create services.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF12131A),
      appBar: _appBar(),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
          children: [
            // ── Thumbnail picker ───────────────────────
            _label('Thumbnail *'),            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 180,
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1F2E),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: _thumbnail != null
                          ? const Color(0xFFB5FF3A).withValues(alpha: 0.6)
                          : const Color(0xFF3A3D52)),
                ),
                clipBehavior: Clip.hardEdge,
                child: _thumbnail != null
                    ? kIsWeb
                        ? Image.network(_thumbnail!.path, fit: BoxFit.cover)
                        : Image.file(File(_thumbnail!.path), fit: BoxFit.cover)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_photo_alternate_outlined,
                              color: Colors.white38, size: 40),
                          const SizedBox(height: 8),
                          Text('Tap to select image',
                              style: GoogleFonts.poppins(
                                  color: Colors.white38, fontSize: 13)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Title ─────────────────────────────────
            _label('Service Title *'),
            _field(
              controller: _titleCtrl,
              hint: 'e.g.: Halfbody Illustration',
              validator: (v) {
                if (v == null || v.trim().length < 3) {
                  return 'Title must be at least 3 characters';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Category ──────────────────────────────
            _label('Category *'),
            _loadingCats
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFFB5FF3A), strokeWidth: 2))
                : Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1F2E),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF3A3D52)),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: _selectedCategoryId,
                        hint: Text('Select category',
                            style: GoogleFonts.poppins(
                                color: Colors.white38, fontSize: 13)),
                        dropdownColor: const Color(0xFF1E1F2E),
                        isExpanded: true,
                        items: _categories
                            .map((c) => DropdownMenuItem<int>(
                                  value: c['id'] as int,
                                  child: Text(
                                    c['name'] as String,
                                    style: GoogleFonts.poppins(
                                        color: Colors.white, fontSize: 13),
                                  ),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedCategoryId = v),
                      ),
                    ),
                  ),
            const SizedBox(height: 16),

            // ── Description ───────────────────────────
            _label('Description *'),
            _field(
              controller: _descCtrl,
              hint: 'Describe what you offer...',
              maxLines: 5,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Description is required' : null,
            ),
            const SizedBox(height: 16),

            // ── Price ─────────────────────────────────
            _label('Price (Rp) *'),
            _field(
              controller: _priceCtrl,
              hint: 'e.g.: 2500000',
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Price is required';
                final n = double.tryParse(v.trim());
                if (n == null || n <= 0) return 'Invalid price';
                return null;
              },
            ),
            const SizedBox(height: 16),

            // ── Estimated Days ────────────────────────
            _label('Estimated Completion (days) *'),
            _field(
              controller: _daysCtrl,
              hint: 'e.g.: 7',
              keyboardType: TextInputType.number,
              validator: (v) {
                if (v == null || v.trim().isEmpty) return 'Estimate is required';
                final n = int.tryParse(v.trim());
                if (n == null || n <= 0) return 'Must be a positive number';
                return null;
              },
            ),
            const SizedBox(height: 32),

            // ── Submit ────────────────────────────────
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
                    : Text('Create Service',
                        style: GoogleFonts.poppins(
                            fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── HELPERS ───────────────────────────────────────────────
  AppBar _appBar() {
    return AppBar(
      backgroundColor: const Color(0xFF12131A),
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new,
            color: Colors.white, size: 18),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text('Create Service',
          style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 16)),
      centerTitle: true,
    );
  }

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
        hintStyle:
            GoogleFonts.poppins(color: Colors.white38, fontSize: 13),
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
          borderSide:
              const BorderSide(color: Color(0xFFB5FF3A), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        errorStyle: GoogleFonts.poppins(fontSize: 11),
      ),
    );
  }
}






