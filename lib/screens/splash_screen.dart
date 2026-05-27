import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
import '../providers/chat_provider.dart';
import 'auth_screen.dart';
import 'chat_screen.dart';

class SplashScreen extends StatefulWidget {
  final ChatProvider provider;
  const SplashScreen({Key? key, required this.provider}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final Animation<double> _entranceFade;
  late final Animation<Offset> _entranceSlide;

  int _pageIndex = 0;

  final List<_OnboardPage> _pages = const [
    _OnboardPage(
      tag: 'SHARD COGNITIVE JURY',
      headline: 'Multiple Perspectives\nin Real-time',
      subtext:
          'Shard queries multiple AI engines simultaneously — delivering a structured, side-by-side jury of insights concurrently.',
    ),
    _OnboardPage(
      tag: 'PREMIUM CHATGPT INTERFACE',
      headline: 'Minimalist Tech\nRedefined',
      subtext:
          'Experience state-of-the-art dual light/dark modes, chronological grouped sidebar conversation history, and zero-friction typing.',
    ),
    _OnboardPage(
      tag: '100% LOCAL ENCRYPTION',
      headline: 'Private, Secure\n& Anonymous',
      subtext:
          'Your OpenRouter API credentials remain locally encrypted on your device. Zero telemetry, zero external tracking.',
    ),
  ];

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..forward();
    _entranceFade = CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOut);
    _entranceSlide = Tween<Offset>(
            begin: const Offset(0, 0.05), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutCubic));
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    super.dispose();
  }

  void _goToAuth() {
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, __, ___) => AuthScreen(provider: widget.provider),
      transitionsBuilder: (_, anim, __, child) =>
          FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 300),
    ));
  }

  Future<void> _continueAsGuest() async {
    await widget.provider.loginAsGuest();
    if (!mounted) return;
    if (widget.provider.isOnboarded) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => ChatScreen(provider: widget.provider)),
        (_) => false,
      );
    } else {
      Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) =>
            AuthScreen(provider: widget.provider, initialStep: 1),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.provider.isDarkMode;
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: ShardColors.background(isDark),
      body: FadeTransition(
        opacity: _entranceFade,
        child: SlideTransition(
          position: _entranceSlide,
          child: SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 36),
                
                // Centered Minimalist brand logo (Figma matching)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? const Color(0xFF202123) : const Color(0xFFF7F7F8),
                        border: Border.all(color: ShardColors.border(isDark)),
                      ),
                      alignment: Alignment.center,
                      child: ClipOval(
                        child: Image.asset(
                          'assets/images/shard_logo.png',
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => Icon(
                            Icons.auto_awesome_rounded,
                            color: ShardColors.accentPlus(isDark),
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      'Shard',
                      style: GoogleFonts.inter(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: ShardColors.text(isDark),
                        letterSpacing: -0.8,
                      ),
                    ),
                  ],
                ),

                const Spacer(),

                // Swipeable Carousel PageView
                SizedBox(
                  height: size.height * 0.38,
                  child: PageView.builder(
                    onPageChanged: (i) => setState(() => _pageIndex = i),
                    itemCount: _pages.length,
                    itemBuilder: (_, i) => _OnboardPageView(page: _pages[i], isDark: isDark),
                  ),
                ),

                // Indicator dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_pages.length, (i) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _pageIndex == i ? 18 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: _pageIndex == i
                            ? ShardColors.text(isDark)
                            : ShardColors.text(isDark).withOpacity(0.15),
                      ),
                    );
                  }),
                ),

                const Spacer(),

                // Clean figma onboarding buttons
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                  child: Column(
                    children: [
                      _ChatGPTOnboardButton(
                        label: 'Continue with Email',
                        icon: Icons.mail_outline_rounded,
                        isPrimary: true,
                        isDark: isDark,
                        onTap: _goToAuth,
                      ),
                      const SizedBox(height: 12),
                      _ChatGPTOnboardButton(
                        label: 'Continue as Guest',
                        icon: Icons.person_outline_rounded,
                        isPrimary: false,
                        isDark: isDark,
                        onTap: _continueAsGuest,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'SECURED SANDBOX COGNITIVE PLATFORM',
                        style: GoogleFonts.inter(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                          color: ShardColors.textMuted(isDark).withOpacity(0.4),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardPage {
  final String tag;
  final String headline;
  final String subtext;
  const _OnboardPage({
    required this.tag,
    required this.headline,
    required this.subtext,
  });
}

class _OnboardPageView extends StatelessWidget {
  final _OnboardPage page;
  final bool isDark;
  const _OnboardPageView({required this.page, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // clean tagline
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              color: isDark ? const Color(0xFF2E3033) : const Color(0xFFF7F7F8),
              border: Border.all(color: ShardColors.border(isDark)),
            ),
            child: Text(
              page.tag,
              style: GoogleFonts.inter(
                fontSize: 9.5,
                fontWeight: FontWeight.bold,
                color: ShardColors.text(isDark),
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Headline
          Text(
            page.headline,
            style: GoogleFonts.inter(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: ShardColors.text(isDark),
              height: 1.1,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 12),

          // Subtext card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: ShardColors.cardBackground(isDark),
              border: Border.all(color: ShardColors.border(isDark)),
            ),
            child: Text(
              page.subtext,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: ShardColors.text(isDark).withOpacity(0.7),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChatGPTOnboardButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final bool isDark;
  final VoidCallback onTap;

  const _ChatGPTOnboardButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_ChatGPTOnboardButton> createState() => _ChatGPTOnboardButtonState();
}

class _ChatGPTOnboardButtonState extends State<_ChatGPTOnboardButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bg = widget.isPrimary
        ? ShardColors.text(widget.isDark)
        : ShardColors.cardBackground(widget.isDark);
    final fg = widget.isPrimary
        ? ShardColors.background(widget.isDark)
        : ShardColors.text(widget.isDark);

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 100),
        child: Container(
          height: 52,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: bg,
            border: widget.isPrimary ? null : Border.all(color: ShardColors.border(widget.isDark)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, size: 18, color: fg),
              const SizedBox(width: 10),
              Text(
                widget.label,
                style: GoogleFonts.inter(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
