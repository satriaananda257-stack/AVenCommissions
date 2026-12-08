import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'homePage.dart';
import 'accountPage.dart';
import 'cartPage.dart';
import 'notifPage.dart';
import '../services/api_service.dart';
import '../widgets/service_detail_dialog_art.dart';
import '../utils/auth_guard.dart';

class commisPage extends StatefulWidget {
  const commisPage({super.key});

  @override
  State<commisPage> createState() => _commisPageState();
}

class _commisPageState extends State<commisPage> {
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _services = [];
  bool _loadingCategories = true;
  bool _loadingServices = true;

  final List<Color> _color1 = [
    const Color(0xFFE57373), const Color(0xFFBA68C8), const Color(0xFF4DB6AC),
    const Color(0xFF64B5F6), const Color(0xFFF06292), const Color(0xFFFFD54F),
  ];
  final List<Color> _color2 = [
    const Color(0xFFF48FB1), const Color(0xFF9C27B0), const Color(0xFF009688),
    const Color(0xFF1976D2), const Color(0xFFC2185B), const Color(0xFFFFB300),
  ];
  final List<IconData> _icons = [
    Icons.image, Icons.person, Icons.view_in_ar, Icons.sentiment_satisfied,
    Icons.wifi, Icons.star, Icons.play_circle_fill, Icons.mic,
    Icons.text_fields, Icons.local_mall, Icons.verified, Icons.add,
  ];

  @override
  void initState() {
    super.initState();
    _fetchData();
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

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFF14151F),
      body: RefreshIndicator(
        onRefresh: _fetchData,
        backgroundColor: const Color(0xFF252840),
        color: const Color(0xFFB5FF3A),
        child: _buildBody(width),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBody(double width) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.eco, color: Color(0xFFB5FF3A), size: 28),
                    const SizedBox(width: 4),
                    Text('vgen',
                        style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold)),
                    const Spacer(),
                    const Icon(Icons.search, color: Colors.white, size: 24),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Commission human artists+',
                    style: GoogleFonts.poppins(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w600)),
              ],
            ),
          ),

          // Categories horizontal scroll
          _loadingCategories
              ? const SizedBox(
                  height: 70,
                  child: Center(
                    child: CircularProgressIndicator(
                        color: Color(0xFFB5FF3A)),
                  ),
                )
              : SizedBox(
                  height: 70,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      return Container(
                        width: 120,
                        margin: const EdgeInsets.only(right: 12),
                        child: _buildCategoryCard(
                            _categories[index], index),
                      );
                    },
                  ),
                ),

          const SizedBox(height: 16),

          // Masonry Grid (2 columns)
          if (_loadingServices)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(
                    color: Color(0xFFB5FF3A)),
              ),
            )
          else if (_services.isEmpty)
            Center(
              child: Text('No services available yet',
                  style: GoogleFonts.poppins(color: Colors.white54)),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: MasonryGridView.count(
                crossAxisCount: 2,
                mainAxisSpacing: 16,
                crossAxisSpacing: 16,
                itemCount: _services.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemBuilder: (context, index) {
                  return _buildServiceCard(_services[index]);
                },
              ),
            ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildCategoryCard(Map<String, dynamic> cat, int index) {
    final colorIndex = index % _color1.length;
    final color1 = _color1[colorIndex];
    final color2 = _color2[colorIndex];
    final icon = _icons[colorIndex];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color1, color2],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            top: -10,
            child: Icon(icon,
                size: 80, color: Colors.white.withValues(alpha: 0.15)),
          ),
          Positioned(
            left: 12,
            top: 12,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 16, color: Colors.white),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 12,
            child: Text(
              cat['name'] as String? ?? 'Unknown',
              style: GoogleFonts.poppins(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServiceCard(Map<String, dynamic> service) {
    final thumbnail = service['thumbnail'] as String?;
    final title = service['title'] as String? ?? 'No Title';
    final artist = service['artistUsername'] as String? ?? 'Unknown';

    return GestureDetector(
      onTap: () => requireAuth(context, () => ServiceDetailDialog.show(context, service)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: thumbnail != null
                    ? Image.network(
                        thumbnail,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          height: 160,
                          color: const Color(0xFF262736),
                          child: const Center(
                            child: Icon(Icons.image, color: Colors.white24),
                          ),
                        ),
                      )
                    : Container(
                        height: 160,
                        color: const Color(0xFF262736),
                        child: const Center(
                          child: Icon(Icons.image, color: Colors.white24),
                        ),
                      ),
              ),
              Positioned(
                top: 10,
                left: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFB5FF3A),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text('OPEN',
                      style: GoogleFonts.poppins(
                          color: Colors.black,
                          fontSize: 10,
                          fontWeight: FontWeight.w700)),
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.bookmark_border,
                      color: Colors.white, size: 16),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: GoogleFonts.poppins(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const CircleAvatar(
                radius: 10,
                backgroundColor: Colors.white24,
                child: Icon(Icons.person, size: 12, color: Colors.white),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(artist,
                    style: GoogleFonts.poppins(
                        color: Colors.white70, fontSize: 11),
                    overflow: TextOverflow.ellipsis),
              ),
              const Icon(Icons.star, color: Colors.white, size: 12),
              const SizedBox(width: 2),
              Text('5.0',
                  style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0F1A),
        border: Border(
          top: BorderSide(
              color: Colors.white.withValues(alpha: 0.08), width: 0.5),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white54),
            onPressed: () => Navigator.pushReplacement(
                context, MaterialPageRoute(builder: (_) => const homePage())),
          ),
          IconButton(
            icon:
                const Icon(Icons.notifications_none, color: Colors.white54),
            onPressed: () => Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => const notifPage())),
          ),
          const Icon(Icons.auto_awesome, color: Colors.white),
          IconButton(
            icon: const Icon(Icons.shopping_bag_outlined,
                color: Colors.white54),
            onPressed: () => Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => const cartPage())),
          ),
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white54),
            onPressed: () => Navigator.pushReplacement(context,
                MaterialPageRoute(builder: (_) => const accountPage())),
          ),
        ],
      ),
    );
  }
}






