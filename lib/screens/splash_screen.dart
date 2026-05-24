import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
import '../providers/chat_provider.dart';
import 'auth_screen.dart';

/// Full-screen premium onboarding / landing screen.
/// Shows once. After login the user is routed to ChatScreen.
class SplashScreen extends StatefulWidget {
  final ChatProvider provider;
  const SplashScreen({Key? key, required this.provider}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _fadeCtrl;
  late final AnimationController _slideCtrl;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  int _featureIndex = 0;

  final List<_FeatureSlide> _features = const [
    _FeatureSlide(
      icon: Icons.bolt,
      headline: 'Multiple AI\nModels at Once',
      sub: 'Ask your question once. Get answers from Gemini, GPT, Nemotron and more — simultaneously.',
    ),
    _FeatureSlide(
      icon: Icons.compare_arrows,
      headline: 'Compare &\nChoose the Best',
      sub: 'Side-by-side jury view lets you see which model gives the most accurate response.',
    ),
    _FeatureSlide(
      icon: Icons.lock_outline,
      headline: 'Your Keys,\nYour Control',
      sub: 'Use your own OpenRouter API key. Nothing is stored on our servers.',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
      ..forward();
    _slideCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 700))
      ..forward();
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero).animate(
      CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic),
    );
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    _slideCtrl.dispose();
    super.dispose();
  }

  void _goToAuth() {
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => AuthScreen(provider: widget.provider),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 500),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;

    return Scaffold(
      backgroundColor: ShardColors.background,
      body: Stack(
        children: [
          // Gradient background
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF0A0C1B),
                  Color(0xFF07080B),
                ],
              ),
            ),
          ),

          // Subtle top-center indigo bloom
          Positioned(
            top: -100,
            left: size.width * 0.5 - 200,
            child: Container(
              width: 400,
              height: 400,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF2D3A8C).withOpacity(0.25),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const SizedBox(height: 52),

                      // Logo + wordmark
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                colors: [ShardColors.accent, const Color(0xFF3B82F6)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: const Icon(Icons.auto_awesome, color: Colors.black, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Shard AI',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: ShardColors.primary,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ],
                      ),

                      const Spacer(),

                      // Feature cards carousel
                      SizedBox(
                        height: size.height * 0.38,
                        child: PageView.builder(
                          onPageChanged: (i) => setState(() => _featureIndex = i),
                          itemCount: _features.length,
                          itemBuilder: (_, i) => _FeatureCard(feature: _features[i]),
                        ),
                      ),

                      const SizedBox(height: 20),

                      // Page dots
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(_features.length, (i) {
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            width: _featureIndex == i ? 20 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(3),
                              color: _featureIndex == i
                                  ? ShardColors.primary
                                  : ShardColors.mutedSlate.withOpacity(0.4),
                            ),
                          );
                        }),
                      ),

                      const Spacer(),

                      // CTA buttons
                      _PillButton(
                        label: 'Continue with Email',
                        icon: Icons.email_outlined,
                        isPrimary: true,
                        onTap: _goToAuth,
                      ),
                      const SizedBox(height: 12),
                      _PillButton(
                        label: 'Continue as Guest',
                        icon: Icons.person_outline,
                        isPrimary: false,
                        onTap: () async {
                          await widget.provider.loginAsGuest();
                          if (mounted) {
                            if (widget.provider.isOnboarded) {
                              Navigator.of(context).pushReplacementNamed('/chat');
                            } else {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                  builder: (_) => AuthScreen(
                                    provider: widget.provider,
                                    initialStep: 1,
                                  ),
                                ),
                              );
                            }
                          }
                        },
                      ),

                      const SizedBox(height: 28),
                      Text(
                        'By continuing you agree to our Terms of Service',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: ShardColors.mutedSlate.withOpacity(0.5),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _FeatureSlide {
  final IconData icon;
  final String headline;
  final String sub;
  const _FeatureSlide({required this.icon, required this.headline, required this.sub});
}

class _FeatureCard extends StatelessWidget {
  final _FeatureSlide feature;
  const _FeatureCard({required this.feature});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: const Color(0xFF0F1015),
          border: Border.all(color: ShardColors.frostBorder),
        ),
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: ShardColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: ShardColors.frostBorder),
              ),
              child: Icon(feature.icon, color: ShardColors.accent, size: 24),
            ),
            const Spacer(),
            Text(
              feature.headline,
              style: GoogleFonts.spaceGrotesk(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: ShardColors.primary,
                height: 1.15,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              feature.sub,
              style: GoogleFonts.outfit(
                fontSize: 14,
                color: ShardColors.onSurfaceVariant,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PillButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;
  const _PillButton({
    required this.label,
    required this.icon,
    required this.isPrimary,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 56,
          decoration: BoxDecoration(
            color: isPrimary ? ShardColors.primary : const Color(0xFF1A1B22),
            borderRadius: BorderRadius.circular(28),
            border: isPrimary ? null : Border.all(color: ShardColors.frostBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: isPrimary ? ShardColors.onPrimary : ShardColors.onSurface,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isPrimary ? ShardColors.onPrimary : ShardColors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
