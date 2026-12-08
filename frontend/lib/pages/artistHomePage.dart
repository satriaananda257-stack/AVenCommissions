import 'package:flutter/material.dart';
import 'package:frontend/pages/homePage.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart';
import '../utils/currency_format.dart';
import 'commisArtistPage.dart';
import 'accountPage.dart';
import 'createServicesPage.dart';

class artistHomePage extends StatefulWidget {
  const artistHomePage({super.key});

  @override
  State<artistHomePage> createState() => _artistHomePageState();
}

class _artistHomePageState extends State<artistHomePage> {
  int _selectedTab = 0; // 0=Services, 1=Commissions
  List<Map<String, dynamic>> _services = [];
  bool _loading = true;

  static String get _base {
    if (kIsWeb) return 'http://localhost:5000/api/v1';
    return kIsWeb ? 'http://localhost:5000/api/v1' : 'https://xkfmgs8d-5000.asse.devtunnels.ms/api/v1';
  }

  @override
  void initState() {
    super.initState();
    _loadMyServices();
  }

  Future<void> _loadMyServices() async {
    setState(() => _loading = true);
    try {
      final token = AuthService.currentUser?.token;
      final res = await http.get(
        Uri.parse('$_base/services'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      ).timeout(const Duration(seconds: 10));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final all = List<Map<String, dynamic>>.from(data['data']['services']);
        final myId = AuthService.currentUser?.id;
        final mine = all.where((s) => s['artistId'] == myId).toList();
        setState(() {
          _services = mine;
          _loading = false;
        });
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;

    if (user == null || user.role != 'artist') {
      return Scaffold(
        backgroundColor: const Color(0xFF0D0E1A),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline, color: Colors.white54, size: 64),
                const SizedBox(height: 16),
                Text('Access Denied',
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('You need an Artist account to access this page.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                        color: Colors.white54, fontSize: 14)),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => Navigator.pushReplacement(context,
                      MaterialPageRoute(builder: (_) => const homePage())),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB5FF3A),
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                  child: Text('Back to Home',
                      style: GoogleFonts.poppins(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D0E1A),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(user),
            _buildTabBar(),
            Expanded(
              child: _selectedTab == 0
                  ? _buildServicesTab()
                  : _buildCommissionsTab(),
            ),
          ],
        ),
      ),
    );
  }

  // ─── TOP BAR ─────────────────────────────────────────────
  Widget _buildTopBar(AuthUser user) {
    return Container(
      height: 56,
      color: const Color(0xFF13141F),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const homePage())),
            child: Image.asset(
              'assets/images/logo.png',
              height: 36,
              errorBuilder: (_, e, s) =>
                  const Icon(Icons.brush, color: Color(0xFF2ECC71), size: 24),
            ),
          ),
          // Title tengah
          Expanded(
            child: Text(
              'Artist Dashboard',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  color: Colors.white70,
                  fontWeight: FontWeight.w600,
                  fontSize: 14),
            ),
          ),
          // Avatar → buka accountPage
          GestureDetector(
            onTap: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const accountPage())),
            child: CircleAvatar(
              radius: 16,
              backgroundColor: const Color(0xFF252840),
              child: Text(
                user.username[0].toUpperCase(),
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── TAB BAR ─────────────────────────────────────────────
  Widget _buildTabBar() {
    final tabs = ['Services', 'Orders'];
    return Container(
      color: const Color(0xFF13141F),
      child: Row(
        children: List.generate(tabs.length, (i) {
          final active = _selectedTab == i;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _selectedTab = i),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      color: active
                          ? const Color(0xFFB5FF3A)
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(
                  tabs[i],
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    color: active ? Colors.white : Colors.white38,
                    fontSize: 14,
                    fontWeight:
                        active ? FontWeight.w700 : FontWeight.w400,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  // ─── SERVICES TAB ─────────────────────────────────────────
  Widget _buildServicesTab() {
    return Container(
      color: const Color(0xFFF5F5FA),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('My Services',
                    style: GoogleFonts.poppins(
                        color: Colors.black87,
                        fontSize: 20,
                        fontWeight: FontWeight.w700)),
                ElevatedButton.icon(
                  onPressed: _showCreateServiceDialog,
                  icon: const Icon(Icons.add, size: 16, color: Colors.black),
                  label: Text('Add',
                      style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: Colors.black,
                          fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFB5FF3A),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10)),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    minimumSize: Size.zero,
                  ),
                ),
              ],
            ),
          ),

          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFFB5FF3A)))
                : _services.isEmpty
                    ? _buildEmptyServices()
                    : RefreshIndicator(
                        onRefresh: _loadMyServices,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                          itemCount: _services.length,
                          itemBuilder: (_, i) => _ServiceCard(
                            service: _services[i],
                            onEdit: () {},
                            onDelete: () => _confirmDelete(_services[i]),
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyServices() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.design_services_outlined,
              size: 56, color: Colors.black26),
          const SizedBox(height: 16),
          Text('No services yet',
              style: GoogleFonts.poppins(
                  color: Colors.black54,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Create your first service to start accepting commissions',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                  color: Colors.black38, fontSize: 13)),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _showCreateServiceDialog,
            icon:
                const Icon(Icons.add, size: 16, color: Colors.black),
            label: Text('Create Service',
                style: GoogleFonts.poppins(
                    color: Colors.black, fontWeight: FontWeight.w700)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFB5FF3A),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 12),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  // ─── COMMISSIONS TAB ──────────────────────────────────────
  Widget _buildCommissionsTab() {
    return const CommisArtistPage(embedded: true);
  }

  void _confirmDelete(Map<String, dynamic> service) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16)),
        title: Text('Delete Service',
            style:
                GoogleFonts.poppins(fontWeight: FontWeight.w700)),
        content: Text('Delete "${service['title']}"? This cannot be undone.',
            style: GoogleFonts.poppins(fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel',
                style:
                    GoogleFonts.poppins(color: Colors.black54)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              setState(() => _services
                  .removeWhere((s) => s['id'] == service['id']));
            },
            child: Text('Delete',
                style: GoogleFonts.poppins(
                    color: Colors.red,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _showCreateServiceDialog() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CreateServicesPage()),
    ).then((_) => _loadMyServices());
  }
}

// ─── SERVICE CARD (mobile) ────────────────────────────────
class _ServiceCard extends StatelessWidget {
  final Map<String, dynamic> service;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _ServiceCard(
      {required this.service,
      required this.onEdit,
      required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final thumbnail = service['thumbnail'] as String?;
    final title = service['title'] as String? ?? '';
    final price = service['price']?.toString() ?? '0';

    return Container(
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
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 56,
              height: 56,
              child: thumbnail != null
                  ? Image.network(thumbnail,
                      fit: BoxFit.cover,
                      errorBuilder: (_, e, s) =>
                          const ColoredBox(color: Color(0xFFEEEEF5)))
                  : const ColoredBox(color: Color(0xFFEEEEF5)),
            ),
          ),
          const SizedBox(width: 12),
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
                Text('From ${formatIDR(price)}',
                    style: GoogleFonts.poppins(
                        color: Colors.black38, fontSize: 11)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFFB5FF3A),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('OPEN',
                style: GoogleFonts.poppins(
                    color: Colors.black,
                    fontSize: 10,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 10),
          GestureDetector(
              onTap: onEdit,
              child: const Icon(Icons.edit_outlined,
                  color: Colors.black38, size: 18)),
          const SizedBox(width: 8),
          GestureDetector(
              onTap: onDelete,
              child: const Icon(Icons.delete_outline,
                  color: Colors.black38, size: 18)),
        ],
      ),
    );
  }
}








