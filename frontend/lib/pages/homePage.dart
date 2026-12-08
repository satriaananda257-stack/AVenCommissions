import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:frontend/services/api_service.dart';
import 'package:frontend/services/auth_service.dart';
import 'package:frontend/widgets/navbar.dart';
import 'package:frontend/widgets/auth_dialog.dart';
import 'package:frontend/pages/notifPage.dart';
import 'package:frontend/pages/accountPage.dart';
import 'package:frontend/pages/commisRequestPage.dart';
import 'package:frontend/pages/cartPage.dart';
import 'package:frontend/widgets/service_detail_dialog.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:frontend/utils/auth_guard.dart';
import 'package:frontend/widgets/artistAccess.dart';

class homePage extends StatefulWidget {
  const homePage({super.key});
  @override
  State<homePage> createState() => _homePageState();
}

class _homePageState extends State<homePage> {
  int _selectedNav = 0;
  int _selectedCategory = 0;
  int _selectedTab = 0;
  String _search = '';

  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _services = [];

  bool _loadingServices = true;
  bool _loadingCategories = true;

  final List<String> _tabs = ['Trending', 'New', 'Latest'];

  @override
  void initState() {
    super.initState();
    _fetchData();
    AuthService.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AuthService.removeListener(_onAuthChanged);
    super.dispose();
  }

  Future<void> _fetchData() async {
    setState(() {
      _loadingServices = true;
      _loadingCategories = true;
    });
    final cats = await ApiService.getCategories();
    final services = await ApiService.getServices();
    if (mounted) {
      setState(() {
        _categories = [{'id': 0, 'name': 'All'}, ...cats];
        _services = services;
        _loadingServices = false;
        _loadingCategories = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredServices {
    final selectedCat = _selectedCategory == 0
        ? null
        : (_categories.length > _selectedCategory
            ? _categories[_selectedCategory]['id']
            : null);
    return _services.where((s) {
      final matchSearch = _search.isEmpty ||
          (s['title'] ?? '').toLowerCase().contains(_search.toLowerCase()) ||
          (s['artistUsername'] ?? '').toLowerCase().contains(_search.toLowerCase());
      final matchCat = selectedCat == null || s['categoryId'] == selectedCat;
      return matchSearch && matchCat;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFF1A1D2E),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          backgroundColor: const Color(0xFF252840),
          color: const Color(0xFFB5FF3A),
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _buildHeader()),
              SliverToBoxAdapter(child: _buildTabBar()),
              _buildServicesGrid(width: width),
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ─── HEADER ───────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      color: const Color(0xFF1A1D2E),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(
            'assets/images/logo.png',
            width: 90,
            height: 90,
            errorBuilder: (_, e, s) =>
                const Icon(Icons.brush, color: Color(0xFF2ECC71), size: 28),
          ),
          const SizedBox(height: 10),
          Text(
            'For the love of human\ncreativity',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          _buildSearchBar(),
          const SizedBox(height: 12),
          SizedBox(
            height: 110,
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
              ),
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _sliderCard('assets/images/sliderPic1.png',
                      title: 'Made for creators',
                      subtitle:
                          'Everything you need for vtubing / streaming, music, game, and content adventures.'),
                  const SizedBox(width: 10),
                  _sliderCard('assets/images/sliderPic2.png',
                      title: 'No Generative AI',
                      subtitle:
                          'Until generative AI is made with Consent, Credit, and Compensation.'),
                  const SizedBox(width: 10),
                  _sliderCard('assets/images/sliderPic3.png',
                      title: 'Verified but private',
                      subtitle: 'Verified artists, commissions, and reviews.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          _buildCategoryChips(),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: const Color(0xFF252840),
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        onChanged: (v) => setState(() => _search = v),
        style: GoogleFonts.poppins(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          hintText: 'Search',
          hintStyle: GoogleFonts.poppins(color: Colors.white38, fontSize: 13),
          prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 18),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    if (_loadingCategories) {
      return SizedBox(
        height: 36,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(
              5,
              (_) => Container(
                margin: const EdgeInsets.only(right: 8),
                width: 80,
                height: 32,
                decoration: BoxDecoration(
                  color: const Color(0xFF252840),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ),
        ),
      );
    }
    return SizedBox(
      height: 36,
      child: ScrollConfiguration(
        behavior: ScrollConfiguration.of(context).copyWith(
          dragDevices: {PointerDeviceKind.touch, PointerDeviceKind.mouse},
        ),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: _categories.length,
          itemBuilder: (_, i) {
            final selected = _selectedCategory == i;
            return GestureDetector(
              onTap: () => setState(() => _selectedCategory = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: selected ? Colors.white12 : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: selected
                        ? Colors.white54
                        : const Color(0xFF3A3D52),
                  ),
                ),
                child: Text(
                  _categories[i]['name'] as String,
                  style: GoogleFonts.poppins(
                    color: selected ? Colors.white : Colors.white54,
                    fontSize: 12,
                    fontWeight:
                        selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  // ─── TAB BAR ──────────────────────────────────────────────
  Widget _buildTabBar() {
    return Container(
      color: const Color(0xFF1A1D2E),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        children: [
          ...List.generate(_tabs.length, (i) {
            final selected = _selectedTab == i;
            return GestureDetector(
              onTap: () => setState(() => _selectedTab = i),
              child: Padding(
                padding: const EdgeInsets.only(right: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _tabs[i],
                      style: GoogleFonts.poppins(
                        color: selected ? Colors.white : Colors.white38,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (selected)
                      Container(
                        height: 2,
                        width: 20,
                        color: const Color(0xFFB5FF3A),
                      ),
                  ],
                ),
              ),
            );
          }),
          const Spacer(),
          TextButton(
            onPressed: () {},
            child: Text(
              'View all',
              style: GoogleFonts.poppins(
                  color: const Color(0xFFB5FF3A), fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ─── SERVICES GRID ────────────────────────────────────────
  Widget _buildServicesGrid({double width = 400}) {
    if (_loadingServices) {
      return SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        sliver: SliverGrid(
          delegate: SliverChildBuilderDelegate(
            (_, __) => _shimmerCard(),
            childCount: 8,
          ),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
        ),
      );
    }

    final filtered = _filteredServices;

    if (filtered.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Center(
            child: Column(
              children: [
                const Icon(Icons.image_not_supported_outlined,
                    color: Colors.white24, size: 48),
                const SizedBox(height: 12),
                Text('No services available yet',
                    style: GoogleFonts.poppins(color: Colors.white38)),
              ],
            ),
          ),
        ),
      );
    }

    // Guard: skip render kalau lebar viewport belum ready
    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth <= 0) return const SliverToBoxAdapter(child: SizedBox.shrink());

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      sliver: SliverMasonryGrid.count(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        itemBuilder: (_, i) => _MasonryServiceCard(
          service: filtered[i],
          onTap: () => requireAuth(context,
              () => ServiceDetailDialog.show(context, filtered[i])),
        ),
        childCount: filtered.length,
      ),
    );
  }

  Widget _shimmerCard() => Container(
        decoration: BoxDecoration(
          color: const Color(0xFF252840),
          borderRadius: BorderRadius.circular(10),
        ),
      );

  // ─── SLIDER CARD ──────────────────────────────────────────
  Widget _sliderCard(
    String imagePath, {
    String? title,
    String? subtitle,
    double width = 260,
    double height = 110,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Stack(
        children: [
          SizedBox(
            width: width,
            height: height,
            child: Image.asset(
              imagePath,
              fit: BoxFit.cover,
              errorBuilder: (_, e, s) => Container(
                color: const Color(0xFF252840),
                child: const Icon(Icons.image, color: Colors.white24, size: 40),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Colors.black.withValues(alpha: 0.72),
                    Colors.black.withValues(alpha: 0.1),
                  ],
                ),
              ),
            ),
          ),
          if (title != null)
            Positioned(
              left: 10,
              top: 10,
              bottom: 10,
              width: 160,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: GoogleFonts.poppins(
                        color: Colors.white70,
                        fontSize: 9,
                        height: 1.4,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ─── BOTTOM NAV ───────────────────────────────────────────
  Widget _buildBottomNav() {
    return MobileBottomNav(
      selectedIndex: _selectedNav,
      profilePictureUrl: AuthService.currentUser?.profilePicture,
      onTap: (i) {
        if (i == 0) {
          AppMenuSheet.show(context);
          return;
        }
        if (i == 1) {
          requireAuth(context, () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const notifPage())));
          return;
        }
        if (i == 2) {
          requireAuth(context, () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const CommisRequestPage())));
          return;
        }
        if (i == 3) {
          requireAuth(context, () => Navigator.push(
              context, MaterialPageRoute(builder: (_) => const cartPage())));
          return;
        }
        if (i == 5) {
          if (AuthService.isLoggedIn) {
            Navigator.push(context,
                MaterialPageRoute(builder: (_) => const accountPage()));
          } else {
            AuthDialog.showLogin(context);
          }
          return;
        }
        setState(() => _selectedNav = i);
      },
    );
  }
}

// ─── MASONRY SERVICE CARD ─────────────────────────────────
class _MasonryServiceCard extends StatelessWidget {
  final Map<String, dynamic> service;
  final VoidCallback onTap;
  const _MasonryServiceCard({required this.service, required this.onTap});

  static const _colors = [
    Color(0xFF2A1A3E),
    Color(0xFF1A2A3E),
    Color(0xFF1A3E2A),
    Color(0xFF3E2A1A),
  ];

  @override
  Widget build(BuildContext context) {
    final colorIndex = ((service['id'] as int? ?? 0)) % _colors.length;
    final thumbnail = service['thumbnail'] as String?;
    final artistUsername = service['artistUsername'] as String? ?? '';
    final artistPicture = service['artistProfilePicture'] as String?;
    final isAvailable = service['isAvailable'] as bool? ?? true;

    // Badge label: OPEN / WAITLIST / nothing
    final String? badgeLabel = isAvailable ? 'OPEN' : 'WAITLIST';
    final Color badgeColor =
        isAvailable ? const Color(0xFFB5FF3A) : const Color(0xFF20D1C8);
    final Color badgeText = Colors.black;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Thumbnail + badge + heart ──────────────────
          Stack(
            children: [
              // Image
              Container(
                decoration: BoxDecoration(
                  color: _colors[colorIndex],
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.hardEdge,
                child: thumbnail != null
                    ? Image.network(
                        thumbnail,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, e, s) => Container(
                          height: 160,
                          color: _colors[colorIndex],
                          child: const Center(
                            child: Icon(Icons.image_outlined,
                                color: Colors.white12, size: 36),
                          ),
                        ),
                      )
                    : Container(
                        height: 160,
                        color: _colors[colorIndex],
                        child: const Center(
                          child: Icon(Icons.image_outlined,
                              color: Colors.white12, size: 36),
                        ),
                      ),
              ),

              // Badge OPEN / WAITLIST — top left
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeLabel ?? '',
                    style: GoogleFonts.poppins(
                      color: badgeText,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),

              // Heart — bottom right
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.45),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.favorite_border,
                      color: Colors.white70, size: 16),
                ),
              ),
            ],
          ),

          // ── Artist info row ────────────────────────────
          if (artistUsername.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(2, 7, 2, 2),
              child: Row(
                children: [
                  // Avatar
                  CircleAvatar(
                    radius: 13,
                    backgroundColor: const Color(0xFF33354A),
                    backgroundImage: artistPicture != null
                        ? NetworkImage(artistPicture)
                        : null,
                    child: artistPicture == null
                        ? Text(
                            artistUsername.isNotEmpty
                                ? artistUsername[0].toUpperCase()
                                : '?',
                            style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w600),
                          )
                        : null,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                artistUsername,
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(Icons.verified,
                                color: Colors.blue, size: 11),
                          ],
                        ),
                        Text(
                          '@$artistUsername',
                          style: GoogleFonts.poppins(
                            color: Colors.white38,
                            fontSize: 10,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}






