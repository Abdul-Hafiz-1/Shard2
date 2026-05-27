import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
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

class _AuthScreenState extends State<AuthScreen>
    with SingleTickerProviderStateMixin {
  late int _step;
  bool _isLoading = false;
  bool _obscurePassword = true;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final Set<String> _selectedModels = {
    'nvidia/nemotron-3-super-120b-a12b:free',
    'minimax/minimax-m2.5:free',
  };

  late final AnimationController _stepAnim;
  late final Animation<double> _stepFade;

  @override
  void initState() {
    super.initState();
    _step = widget.initialStep;
    _stepAnim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 400))
      ..forward();
    _stepFade = CurvedAnimation(parent: _stepAnim, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    _stepAnim.dispose();
    super.dispose();
  }

  void _animateToStep(int step) {
    setState(() => _step = step);
    _stepAnim..reset()..forward();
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
      widget.provider.isOnboarded ? _goToChat() : _animateToStep(1);
    }
  }

  Future<void> _completeOnboarding() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      _showError('Please enter your name to personalize your workspace.');
      return;
    }
    setState(() => _isLoading = true);
    await widget.provider.completeOnboarding(
      name: name,
      defaultModels: _selectedModels,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    _goToChat();
  }

  void _goToChat() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => ChatScreen(provider: widget.provider)),
      (_) => false,
    );
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(
        msg,
        style: GoogleFonts.inter(fontSize: 14, color: Colors.white, fontWeight: FontWeight.w500),
      ),
      backgroundColor: Colors.redAccent,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      margin: const EdgeInsets.all(20),
      duration: const Duration(seconds: 4),
    ));
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || name.trim().isEmpty) return '?';
    if (parts.length == 1) {
      return parts[0].substring(0, parts[0].length.clamp(1, 2)).toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.provider.isDarkMode;
    return Scaffold(
      backgroundColor: ShardColors.background(isDark),
      body: SafeArea(
        child: FadeTransition(
          opacity: _stepFade,
          child: Column(
            children: [
              // Header Navigation Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_step > 0)
                      IconButton(
                        icon: Icon(Icons.arrow_back_ios_new_rounded, color: ShardColors.text(isDark), size: 18),
                        onPressed: () => _animateToStep(_step - 1),
                      )
                    else
                      const SizedBox(width: 40),
                    
                    // Brand Header
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isDark ? const Color(0xFF2E3033) : const Color(0xFFF7F7F8),
                            border: Border.all(color: ShardColors.border(isDark)),
                          ),
                          alignment: Alignment.center,
                          child: Icon(Icons.auto_awesome_rounded, color: ShardColors.accentPlus(isDark), size: 12),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Shard',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: ShardColors.text(isDark),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 40),
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
                  child: _buildStepContent(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepContent() {
    switch (_step) {
      case 0:
        return _buildSignInStep();
      case 1:
        return _buildNameStep();
      case 2:
        return _buildModelsStep();
      default:
        return _buildSignInStep();
    }
  }

  // Step 0: Sign In / Register
  Widget _buildSignInStep() {
    final isDark = widget.provider.isDarkMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          'Connect to Workspace',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: ShardColors.text(isDark),
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Enter your email credentials to initialize your private, encrypted dashboard.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: ShardColors.textMuted(isDark),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 32),

        // Input Fields
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: ShardColors.inputBackground(isDark),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ShardColors.border(isDark)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.mail_outline_rounded, color: ShardColors.textMuted(isDark), size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.inter(fontSize: 14.5, color: ShardColors.text(isDark)),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Email address',
                    hintStyle: GoogleFonts.inter(fontSize: 14.5, color: ShardColors.textMuted(isDark).withOpacity(0.5)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        Container(
          height: 52,
          decoration: BoxDecoration(
            color: ShardColors.inputBackground(isDark),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ShardColors.border(isDark)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, color: ShardColors.textMuted(isDark), size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  style: GoogleFonts.inter(fontSize: 14.5, color: ShardColors.text(isDark)),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Password (min. 6 characters)',
                    hintStyle: GoogleFonts.inter(fontSize: 14.5, color: ShardColors.textMuted(isDark).withOpacity(0.5)),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                child: Icon(
                  _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                  color: ShardColors.textMuted(isDark),
                  size: 18,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        // Action Button
        _buildActionButton(
          label: 'Continue',
          isLoading: _isLoading,
          onTap: _signIn,
        ),
        const SizedBox(height: 20),

        Center(
          child: Text(
            'New accounts will be secure-initialized instantly.',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: ShardColors.textMuted(isDark).withOpacity(0.5),
            ),
          ),
        ),
      ],
    );
  }

  // Step 1: Personalized Name Onboarding
  Widget _buildNameStep() {
    final isDark = widget.provider.isDarkMode;
    final name = _nameCtrl.text;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Center(
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ShardColors.accentPlus(isDark).withOpacity(0.15),
              border: Border.all(color: ShardColors.accentPlus(isDark).withOpacity(0.3), width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              _initials(name.isEmpty ? '?' : name),
              style: GoogleFonts.inter(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: ShardColors.accentPlus(isDark),
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'What is your name?',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: ShardColors.text(isDark),
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'We will customize the landing greeting specifically to you.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: ShardColors.textMuted(isDark),
          ),
        ),
        const SizedBox(height: 28),

        Container(
          height: 52,
          decoration: BoxDecoration(
            color: ShardColors.inputBackground(isDark),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ShardColors.border(isDark)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Icon(Icons.person_outline_rounded, color: ShardColors.textMuted(isDark), size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  style: GoogleFonts.inter(fontSize: 14.5, color: ShardColors.text(isDark)),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Enter your name...',
                    hintStyle: GoogleFonts.inter(fontSize: 14.5, color: ShardColors.textMuted(isDark).withOpacity(0.5)),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),

        _buildActionButton(
          label: 'Continue Setup',
          isLoading: false,
          onTap: _nameCtrl.text.trim().isEmpty ? null : () => _animateToStep(2),
        ),
      ],
    );
  }

  // Step 2: Model Setup
  Widget _buildModelsStep() {
    final isDark = widget.provider.isDarkMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text(
          'Activate AI Models',
          style: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: ShardColors.text(isDark),
            letterSpacing: -0.6,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Choose multiple engines to run parallel computations concurrently. You can adjust this later in settings.',
          style: GoogleFonts.inter(
            fontSize: 14,
            color: ShardColors.textMuted(isDark),
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),

        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: AIModel.availableModels.length,
          itemBuilder: (_, i) {
            final model = AIModel.availableModels[i];
            final isSel = _selectedModels.contains(model.id);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: InkWell(
                onTap: () => setState(() {
                  if (isSel) {
                    if (_selectedModels.length > 1) _selectedModels.remove(model.id);
                  } else {
                    _selectedModels.add(model.id);
                  }
                }),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: isSel
                        ? model.color.withOpacity(0.1)
                        : ShardColors.cardBackground(isDark).withOpacity(0.4),
                    border: Border.all(
                      color: isSel ? model.color.withOpacity(0.4) : ShardColors.border(isDark),
                      width: 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color: isSel ? model.color.withOpacity(0.15) : ShardColors.sidebarBackground(isDark),
                        ),
                        child: Icon(model.icon, color: isSel ? model.color : ShardColors.textMuted(isDark), size: 18),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              model.name,
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: ShardColors.text(isDark),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              model.description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: ShardColors.textMuted(isDark),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isSel ? ShardColors.accentPlus(isDark) : Colors.transparent,
                          border: Border.all(
                            color: isSel ? ShardColors.accentPlus(isDark) : ShardColors.border(isDark),
                            width: 1.5,
                          ),
                        ),
                        child: isSel ? const Icon(Icons.check_rounded, color: Colors.white, size: 12) : null,
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        const SizedBox(height: 28),
        _buildActionButton(
          label: 'Finish Setup →',
          isLoading: _isLoading,
          onTap: _completeOnboarding,
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required bool isLoading,
    required VoidCallback? onTap,
  }) {
    final isDark = widget.provider.isDarkMode;
    final enabled = !isLoading && onTap != null;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 52,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: enabled ? ShardColors.text(isDark) : ShardColors.cardBackground(isDark),
          border: enabled ? null : Border.all(color: ShardColors.border(isDark)),
        ),
        alignment: Alignment.center,
        child: isLoading
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(color: ShardColors.background(isDark), strokeWidth: 2.5),
              )
            : Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: enabled ? ShardColors.background(isDark) : ShardColors.textMuted(isDark),
                ),
              ),
      ),
    );
  }
}
