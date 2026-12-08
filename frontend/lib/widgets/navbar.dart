import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/auth_service.dart';

// ─── MOBILE BOTTOM NAV ────────────────────────────────────────
class MobileBottomNav extends StatefulWidget {
  final int selectedIndex;
  final void Function(int) onTap;
  final String? profilePictureUrl;

  const MobileBottomNav({
    super.key,
    this.selectedIndex = 0,
    required this.onTap,
    this.profilePictureUrl,
  });

  @override
  State<MobileBottomNav> createState() => _MobileBottomNavState();
}

class _MobileBottomNavState extends State<MobileBottomNav> {
  static const _svgIcons = [
    'assets/icons/container.svg',
    'assets/icons/bell.svg',
    'assets/icons/sparkles.svg',
    'assets/icons/cart.svg',
  ];

  @override
  void initState() {
    super.initState();
    AuthService.addListener(_onAuthChanged);
  }

  @override
  void dispose() {
    AuthService.removeListener(_onAuthChanged);
    super.dispose();
  }

  void _onAuthChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final user = AuthService.currentUser;

    return Container(
      height: 64,
      decoration: BoxDecoration(
        color: const Color(0xFF0D0F1A),
        border: Border(
          top: BorderSide(
            color: Colors.white.withValues(alpha: 0.08),
            width: 0.5,
          ),
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalItems = _svgIcons.length + 1;
          final itemW = constraints.maxWidth / totalItems;

          return Row(
            children: [
              ...List.generate(_svgIcons.length, (i) {
                final active = widget.selectedIndex == i;
                return GestureDetector(
                  onTap: () => widget.onTap(i),
                  behavior: HitTestBehavior.opaque,
                  child: SizedBox(
                    width: itemW,
                    height: 64,
                    child: Center(
                      child: SvgPicture.asset(
                        _svgIcons[i],
                        width: 22,
                        height: 22,
                        colorFilter: ColorFilter.mode(
                          active ? Colors.white : Colors.white38,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                );
              }),

              // Profile button (index 5)
              GestureDetector(
                onTap: () => widget.onTap(5),
                behavior: HitTestBehavior.opaque,
                child: SizedBox(
                  width: itemW,
                  height: 64,
                  child: Center(
                    child: user?.profilePicture != null
                        // Logged in + has profile picture
                        ? ClipOval(
                            child: Image.network(
                              user!.profilePicture!,
                              width: 26,
                              height: 26,
                              fit: BoxFit.cover,
                              errorBuilder: (_, e, s) => SvgPicture.asset(
                                'assets/icons/account.svg',
                                width: 24,
                                height: 24,
                                colorFilter: const ColorFilter.mode(
                                    Colors.white70, BlendMode.srcIn),
                              ),
                            ),
                          )
                        : user != null
                            // Logged in, no profile picture
                            ? ClipOval(
                                child: Image.asset(
                                  'assets/images/guestProfile.png',
                                  width: 26,
                                  height: 26,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, e, s) => SvgPicture.asset(
                                    'assets/icons/account.svg',
                                    width: 24,
                                    height: 24,
                                    colorFilter: const ColorFilter.mode(
                                        Colors.white70, BlendMode.srcIn),
                                  ),
                                ),
                              )
                            // Not logged in — show account.svg
                            : SvgPicture.asset(
                                'assets/icons/account.svg',
                                width: 24,
                                height: 24,
                                colorFilter: ColorFilter.mode(
                                  widget.selectedIndex == 5
                                      ? Colors.white
                                      : Colors.white38,
                                  BlendMode.srcIn,
                                ),
                              ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}






