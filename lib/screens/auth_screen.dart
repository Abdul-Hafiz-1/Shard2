import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
import '../widgets/glass_container.dart';
import '../providers/chat_provider.dart';
import '../models/ai_model.dart';
import 'chat_screen.dart';

class AuthScreen extends StatefulWidget {
  final ChatProvider provider;
  final int initialStep;

  const AuthScreen({
    Key? key,
    required this.provider,
    this.initialStep = 0,
  }) : super(key: key);

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> with SingleTickerProviderStateMixin {
  // Steps: 0 = Sign In, 1 = Onboarding Name, 2 = Onboarding Models
  late int _step;
  bool _isLoading = false;
  bool _obscurePassword = true;

  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passwordCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final Set<String> _selectedModels = {
    'nvidia/nemotron-3-super-120b-a12b:free',
    'minimax/minimax-m2.5:free',
  };

  late final AnimationController _animCtrl;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep;
    _animCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..forward();
    _fade = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  void _nextStep(int step) {
    setState(() {
      _step = step;
      _animCtrl
        ..reset()
        ..forward();
    });
  }

  Future<void> _signIn() async {
    FocusScope.of(context).unfocus();
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;

    if (email.isEmpty || password.isEmpty) {
      _showError('Please enter your email and password.');
      return;
    }

    setState(() => _isLoading = true);
    final error = await widget.provider.signInWithEmail(email, password);
    if (!mounted) return;
    setState(() => _isLoading = false);

    if (error != null) {
      _showError(error);
    } else {
      if (widget.provider.isOnboarded) {
        _goToChat();
      } else {
        _nextStep(1);
      }
    }
  }

  Future<void> _completeOnboarding() async {
    setState(() => _isLoading = true);
    await widget.provider.completeOnboarding(
      name: _nameCtrl.text.trim().isEmpty ? 'User' : _nameCtrl.text.trim(),
      defaultModels: _selectedModels,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    _goToChat();
  }

  void _goToChat() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => ChatScreen(provider: widget.provider),
      ),
      (_) => false,
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: GoogleFonts.outfit(fontSize: 14)),
        backgroundColor: const Color(0xFF4C0519),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 4),
      ),
    );
  }

  String _getInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || name.trim().isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length.clamp(1, 2)).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ShardColors.background,
      body: Stack(
        children: [
          // Ambient glow
          Positioned(
            top: -80,
            left: MediaQuery.of(context).size.width * 0.5 - 180,
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF1F2E6F).withOpacity(0.2),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: FadeTransition(
              opacity: _fade,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: _buildStep(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep() {
    switch (_step) {
      case 0:
        return _buildSignInView();
      case 1:
        return _buildNameStep();
      case 2:
        return _buildModelsStep();
      default:
        return _buildSignInView();
    }
  }

  // ──────── STEP 0 — Sign In / Register ────────
  Widget _buildSignInView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),

        // Back arrow
        if (Navigator.canPop(context))
          IconButton(
            icon: const Icon(Icons.arrow_back_ios_new,
                color: ShardColors.onSurfaceVariant, size: 18),
            onPressed: () => Navigator.of(context).pop(),
            padding: EdgeInsets.zero,
          ),

        const SizedBox(height: 24),

        Text(
          'Welcome to\nShard AI',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 34,
            fontWeight: FontWeight.bold,
            color: ShardColors.primary,
            height: 1.1,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Sign in or create a new account.',
          style: GoogleFonts.outfit(
            fontSize: 15,
            color: ShardColors.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 36),

        // Email field
        _InputField(
          controller: _emailCtrl,
          hint: 'Email address',
          icon: Icons.alternate_email_outlined,
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 12),

        // Password field
        _InputField(
          controller: _passwordCtrl,
          hint: 'Password (min. 6 characters)',
          icon: Icons.lock_outline,
          obscureText: _obscurePassword,
          suffixIcon: IconButton(
            icon: Icon(
              _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
              color: ShardColors.mutedSlate,
              size: 18,
            ),
            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
          ),
        ),
        const SizedBox(height: 24),

        // Sign in button
        _PrimaryButton(
          label: 'Continue',
          isLoading: _isLoading,
          onTap: _signIn,
        ),

        const SizedBox(height: 16),

        Center(
          child: Text(
            'New? We\'ll create your account automatically.',
            style: GoogleFonts.outfit(
              fontSize: 12,
              color: ShardColors.mutedSlate.withOpacity(0.7),
            ),
          ),
        ),

        const SizedBox(height: 32),
      ],
    );
  }

  // ──────── STEP 1 — Name Setup ────────
  Widget _buildNameStep() {
    final name = _nameCtrl.text;
    final initials = _getInitials(name.isEmpty ? '?' : name);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 48),

        // Avatar preview
        Container(
          width: 90,
          height: 90,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              colors: [Color(0xFF60A5FA), Color(0xFF3B82F6)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF3B82F6).withOpacity(0.35),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            initials,
            style: GoogleFonts.spaceGrotesk(
              fontSize: 30,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
        const SizedBox(height: 28),

        Text(
          'What\'s your name?',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: ShardColors.primary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'This is how Shard will address you.',
          textAlign: TextAlign.center,
          style: GoogleFonts.outfit(
            fontSize: 14,
            color: ShardColors.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 32),

        _InputField(
          controller: _nameCtrl,
          hint: 'Your name',
          icon: Icons.person_outline,
          onChanged: (_) => setState(() {}),
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: 24),

        _PrimaryButton(
          label: 'Next',
          isLoading: false,
          onTap: _nameCtrl.text.trim().isEmpty ? null : () => _nextStep(2),
        ),

        const SizedBox(height: 16),

        TextButton(
          onPressed: () {
            _nameCtrl.text = 'User';
            _nextStep(2);
          },
          child: Text(
            'Skip for now',
            style: GoogleFonts.outfit(
              fontSize: 13,
              color: ShardColors.mutedSlate,
            ),
          ),
        ),
      ],
    );
  }

  // ──────── STEP 2 — Model Selection ────────
  Widget _buildModelsStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),

        IconButton(
          icon: const Icon(Icons.arrow_back_ios_new,
              color: ShardColors.onSurfaceVariant, size: 18),
          onPressed: () => _nextStep(1),
          padding: EdgeInsets.zero,
        ),

        const SizedBox(height: 16),

        Text(
          'Choose your\nAI models',
          style: GoogleFonts.spaceGrotesk(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: ShardColors.primary,
            height: 1.1,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Select which engines to activate in your Jury. You can change this anytime.',
          style: GoogleFonts.outfit(
            fontSize: 14,
            color: ShardColors.onSurfaceVariant,
            height: 1.4,
          ),
        ),

        const SizedBox(height: 24),

        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: AIModel.availableModels.length,
          itemBuilder: (context, i) {
            final model = AIModel.availableModels[i];
            final isSel = _selectedModels.contains(model.id);
            return GestureDetector(
              onTap: () => setState(() {
                if (isSel) {
                  if (_selectedModels.length > 1) _selectedModels.remove(model.id);
                } else {
                  _selectedModels.add(model.id);
                }
              }),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  color: isSel ? model.color.withOpacity(0.08) : const Color(0xFF0F1015),
                  border: Border.all(
                    color: isSel
                        ? model.color.withOpacity(0.4)
                        : ShardColors.frostBorder,
                    width: isSel ? 1.5 : 1.0,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isSel
                            ? model.color.withOpacity(0.15)
                            : ShardColors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(model.icon, color: isSel ? model.color : ShardColors.mutedSlate, size: 18),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            model.name,
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: isSel ? model.color : ShardColors.onSurface,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            model.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.outfit(
                              fontSize: 11,
                              color: ShardColors.mutedSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isSel ? model.color : Colors.transparent,
                        border: Border.all(
                          color: isSel ? model.color : ShardColors.mutedSlate,
                          width: 1.5,
                        ),
                      ),
                      child: isSel
                          ? const Icon(Icons.check, color: Colors.white, size: 12)
                          : null,
                    ),
                  ],
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 20),

        _PrimaryButton(
          label: 'Start Chatting',
          isLoading: _isLoading,
          onTap: _completeOnboarding,
        ),

        const SizedBox(height: 32),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscureText;
  final TextInputType keyboardType;
  final Widget? suffixIcon;
  final ValueChanged<String>? onChanged;
  final TextCapitalization textCapitalization;

  const _InputField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscureText = false,
    this.keyboardType = TextInputType.text,
    this.suffixIcon,
    this.onChanged,
    this.textCapitalization = TextCapitalization.none,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF0F1015),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: ShardColors.frostBorder),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Icon(icon, color: ShardColors.mutedSlate, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscureText,
              keyboardType: keyboardType,
              textCapitalization: textCapitalization,
              onChanged: onChanged,
              style: GoogleFonts.outfit(
                fontSize: 15,
                color: ShardColors.primary,
              ),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: GoogleFonts.outfit(
                  fontSize: 15,
                  color: ShardColors.mutedSlate.withOpacity(0.5),
                ),
              ),
            ),
          ),
          if (suffixIcon != null) suffixIcon!,
        ],
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final bool isLoading;
  final VoidCallback? onTap;

  const _PrimaryButton({
    required this.label,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = !isLoading && onTap != null;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: 56,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          color: enabled ? ShardColors.primary : ShardColors.surfaceContainerHigh,
        ),
        alignment: Alignment.center,
        child: isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: ShardColors.onPrimary,
                  strokeWidth: 2.5,
                ),
              )
            : Text(
                label,
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: enabled ? ShardColors.onPrimary : ShardColors.mutedSlate,
                ),
              ),
      ),
    );
  }
}
