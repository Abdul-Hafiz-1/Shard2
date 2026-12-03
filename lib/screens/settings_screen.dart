import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
import '../providers/chat_provider.dart';

class SettingsScreen extends StatefulWidget {
  final ChatProvider provider;

  const SettingsScreen({super.key, required this.provider});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _obscureKey = true;
  bool _hapticFeedback = true;
  bool _saveHistory = true;
  bool _streamTokens = true;
  double _temperature = 0.70;
  double _maxTokens = 4096.0;
  late TextEditingController _keyController;

  final List<Map<String, dynamic>> _personas = [
    {
      'name': 'Titanium Core',
      'color': const Color(0xFF9E86FF),
      'icon': Icons.person_outline,
    },
    {
      'name': 'Obsidian Logic',
      'color': const Color(0xFF60A5FA),
      'icon': Icons.diamond_outlined,
    },
    {
      'name': 'Cybernetic Spark',
      'color': const Color(0xFFD4FF00),
      'icon': Icons.bolt_outlined,
    },
    {
      'name': 'Muted Oracle',
      'color': const Color(0xFF94A3B8),
      'icon': Icons.psychology_outlined,
    },
  ];

  @override
  void initState() {
    super.initState();
    _keyController = TextEditingController(text: widget.provider.apiKey);
  }

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  void _showProfileEditor() {
    final nameController = TextEditingController(text: widget.provider.userName);
    int activeIndex = widget.provider.avatarIndex;
    final isDark = widget.provider.isDarkMode;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 480,
              padding: const EdgeInsets.all(22.0),
              decoration: BoxDecoration(
                color: ShardColors.layer01(isDark),
                borderRadius: BorderRadius.circular(ShardDimensions.r10),
                border: Border.all(color: ShardColors.borderSubtle(isDark)),
                boxShadow: ShardShadows.floating(isDark),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Profile Customization',
                        style: GoogleFonts.inter(
                          color: ShardColors.text(isDark),
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        iconSize: 18,
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(4),
                        icon: Icon(Icons.close_rounded, color: ShardColors.textMuted(isDark)),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Personalize your local identity across multi-model Jury sessions.',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: ShardColors.textMuted(isDark),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Name Input
                  Text(
                    'DISPLAY NAME',
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFAEAEAE) : ShardColors.textMuted(isDark),
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 38,
                    decoration: BoxDecoration(
                      color: ShardColors.layer02(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r6),
                      border: Border.all(color: ShardColors.borderSubtle(isDark)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: TextField(
                      controller: nameController,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: ShardColors.text(isDark),
                      ),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        hintText: 'Enter name...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 13,
                          color: ShardColors.textMuted(isDark),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Personas Avatar Selection
                  Text(
                    'SELECT PERSONA AVATAR',
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: isDark ? const Color(0xFFAEAEAE) : ShardColors.textMuted(isDark),
                      letterSpacing: 0.6,
                    ),
                  ),
                  const SizedBox(height: 8),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.8,
                    ),
                    itemCount: _personas.length,
                    itemBuilder: (context, index) {
                      final p = _personas[index];
                      final isSel = activeIndex == index;
                      return InkWell(
                        onTap: () {
                          setModalState(() {
                            activeIndex = index;
                          });
                        },
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: isSel ? ShardColors.layer03(isDark) : ShardColors.layer02(isDark),
                            borderRadius: BorderRadius.circular(ShardDimensions.r6),
                            border: Border.all(
                              color: isSel ? ShardColors.accentPlus(isDark) : ShardColors.borderSubtle(isDark),
                              width: isSel ? 1.2 : 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                p['icon'],
                                color: isSel ? ShardColors.accentPlus(isDark) : ShardColors.textMuted(isDark),
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  p['name'],
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                                    color: isSel ? ShardColors.text(isDark) : ShardColors.textMuted(isDark),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 22),

                  // Save button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.inter(color: ShardColors.textMuted(isDark), fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          widget.provider.updateProfile(nameController.text, activeIndex);
                          Navigator.of(context).pop();
                          setState(() {});
                        },
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        child: Container(
                          height: 32,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: isDark ? ShardColors.grey50 : ShardColors.grey1200,
                            borderRadius: BorderRadius.circular(ShardDimensions.r6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Save Changes',
                            style: GoogleFonts.inter(
                              color: isDark ? ShardColors.grey1200 : ShardColors.grey50,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showPasswordEditor() {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    bool obscureCurrent = true;
    bool obscureNew = true;
    bool isSaving = false;
    final isDark = widget.provider.isDarkMode;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: ShardColors.layer01(isDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ShardDimensions.r10),
            side: BorderSide(color: ShardColors.borderSubtle(isDark)),
          ),
          title: Text(
            'Change Sync Password',
            style: GoogleFonts.inter(
              color: ShardColors.text(isDark),
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CURRENT PASSWORD',
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFAEAEAE) : ShardColors.textMuted(isDark),
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: 38,
                decoration: BoxDecoration(
                  color: ShardColors.layer02(isDark),
                  borderRadius: BorderRadius.circular(ShardDimensions.r6),
                  border: Border.all(color: ShardColors.borderSubtle(isDark)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: currentController,
                        obscureText: obscureCurrent,
                        style: GoogleFonts.inter(fontSize: 13, color: ShardColors.text(isDark)),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Enter current password',
                          hintStyle: GoogleFonts.inter(fontSize: 12, color: ShardColors.textMuted(isDark)),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    IconButton(
                      iconSize: 16,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                      icon: Icon(
                        obscureCurrent ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: ShardColors.textMuted(isDark),
                      ),
                      onPressed: () => setDialogState(() => obscureCurrent = !obscureCurrent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'NEW PASSWORD',
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: isDark ? const Color(0xFFAEAEAE) : ShardColors.textMuted(isDark),
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: 38,
                decoration: BoxDecoration(
                  color: ShardColors.layer02(isDark),
                  borderRadius: BorderRadius.circular(ShardDimensions.r6),
                  border: Border.all(color: ShardColors.borderSubtle(isDark)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: newController,
                        obscureText: obscureNew,
                        style: GoogleFonts.inter(fontSize: 13, color: ShardColors.text(isDark)),
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'Enter new password',
                          hintStyle: GoogleFonts.inter(fontSize: 12, color: ShardColors.textMuted(isDark)),
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                      ),
                    ),
                    IconButton(
                      iconSize: 16,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(4),
                      icon: Icon(
                        obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                        color: ShardColors.textMuted(isDark),
                      ),
                      onPressed: () => setDialogState(() => obscureNew = !obscureNew),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Cancel', style: GoogleFonts.inter(color: ShardColors.textMuted(isDark), fontSize: 12)),
            ),
            TextButton(
              onPressed: isSaving ? null : () async {
                final current = currentController.text;
                final newPwd = newController.text.trim();
                if (current.isEmpty || newPwd.isEmpty) return;

                final nav = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                setDialogState(() => isSaving = true);
                final success = await widget.provider.changePassword(current, newPwd);
                setDialogState(() => isSaving = false);

                if (mounted) {
                  nav.pop();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        success ? 'Password successfully updated!' : 'Incorrect current password.',
                      ),
                      backgroundColor: success ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                    ),
                  );
                }
              },
              child: isSaving
                  ? SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 1.5, color: ShardColors.accentPlus(isDark)),
                    )
                  : Text('Save', style: GoogleFonts.inter(color: ShardColors.accentPlus(isDark), fontWeight: FontWeight.w600, fontSize: 12)),
            ),
          ],
        ),
      ),
    );
  }

  void _showDefaultJuryEditor() {
    final Set<String> selectedJury = Set.from(widget.provider.selectedModelIds);
    final isDark = widget.provider.isDarkMode;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Center(
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 520,
              padding: const EdgeInsets.all(22.0),
              decoration: BoxDecoration(
                color: ShardColors.layer01(isDark),
                borderRadius: BorderRadius.circular(ShardDimensions.r10),
                border: Border.all(color: ShardColors.borderSubtle(isDark)),
                boxShadow: ShardShadows.floating(isDark),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Configure Default Jury',
                        style: GoogleFonts.inter(color: ShardColors.text(isDark), fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                      IconButton(
                        iconSize: 18,
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(4),
                        icon: Icon(Icons.close_rounded, color: ShardColors.textMuted(isDark)),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Select which models initialize your parallel multi-AI Jury sessions by default.',
                    style: GoogleFonts.inter(fontSize: 12, color: ShardColors.textMuted(isDark)),
                  ),
                  const SizedBox(height: 16),

                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.45,
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: widget.provider.availableModels.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 4),
                      itemBuilder: (context, index) {
                        final model = widget.provider.availableModels[index];
                        final isSel = selectedJury.contains(model.id);

                        return InkWell(
                          onTap: () {
                            setModalState(() {
                              if (isSel) {
                                if (selectedJury.length > 1) {
                                  selectedJury.remove(model.id);
                                }
                              } else {
                                selectedJury.add(model.id);
                              }
                            });
                          },
                          borderRadius: BorderRadius.circular(ShardDimensions.r6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSel ? ShardColors.layer02(isDark) : Colors.transparent,
                              borderRadius: BorderRadius.circular(ShardDimensions.r6),
                              border: Border.all(
                                color: isSel ? ShardColors.accentPlus(isDark).withOpacity(0.4) : Colors.transparent,
                                width: 0.8,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: ShardColors.layer03(isDark),
                                    borderRadius: BorderRadius.circular(ShardDimensions.r4),
                                  ),
                                  child: Icon(model.icon, color: isSel ? model.color : ShardColors.textMuted(isDark), size: 15),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        model.name,
                                        style: GoogleFonts.inter(
                                          color: isSel ? ShardColors.text(isDark) : ShardColors.textMuted(isDark),
                                          fontSize: 12.5,
                                          fontWeight: isSel ? FontWeight.w600 : FontWeight.w400,
                                        ),
                                      ),
                                      Text(
                                        model.providerName,
                                        style: GoogleFonts.ibmPlexMono(fontSize: 10, color: ShardColors.textSubtle(isDark)),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 18,
                                  height: 18,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(ShardDimensions.r4),
                                    color: isSel ? ShardColors.accentPlus(isDark) : Colors.transparent,
                                    border: Border.all(
                                      color: isSel ? ShardColors.accentPlus(isDark) : ShardColors.borderStrong(isDark),
                                      width: 1.2,
                                    ),
                                  ),
                                  child: isSel ? const Icon(Icons.check, color: Colors.black, size: 12) : null,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 18),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.inter(color: ShardColors.textMuted(isDark), fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () {
                          widget.provider.updateDefaultModels(selectedJury);
                          Navigator.of(context).pop();
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Default Jury configuration saved successfully!')),
                          );
                        },
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        child: Container(
                          height: 32,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          decoration: BoxDecoration(
                            color: isDark ? ShardColors.grey50 : ShardColors.grey1200,
                            borderRadius: BorderRadius.circular(ShardDimensions.r6),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Apply Default Models',
                            style: GoogleFonts.inter(
                              color: isDark ? ShardColors.grey1200 : ShardColors.grey50,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showClearConversationsConfirmDialog() {
    final isDark = widget.provider.isDarkMode;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ShardColors.layer01(isDark),
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(ShardDimensions.r10),
            side: BorderSide(color: ShardColors.borderSubtle(isDark))),
        title: Text(
          'Clear Conversations',
          style: GoogleFonts.inter(
            color: ShardColors.text(isDark),
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        content: Text(
          'Are you sure you want to clear all conversations? This action will permanently remove your local chat database.',
          style: GoogleFonts.inter(
            color: ShardColors.textMuted(isDark),
            fontSize: 13,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                color: ShardColors.textMuted(isDark),
                fontSize: 12,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              widget.provider.clearAllSessions();
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All conversations successfully cleared.'),
                  backgroundColor: Color(0xFFEF4444),
                ),
              );
            },
            child: const Text(
              'Clear All',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final activePersona = _personas[widget.provider.avatarIndex];
    final isDark = widget.provider.isDarkMode;
    final isWide = MediaQuery.of(context).size.width >= 700;

    final content = Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 740),
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Navigation Bar
            Row(
              children: [
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(ShardDimensions.r6),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: ShardColors.layer01(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r6),
                      border: Border.all(color: ShardColors.borderSubtle(isDark)),
                    ),
                    alignment: Alignment.center,
                    child: Icon(Icons.arrow_back_rounded, color: ShardColors.text(isDark), size: 16),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  'Settings',
                  style: GoogleFonts.inter(
                    color: ShardColors.text(isDark),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
                const Spacer(),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: ShardColors.layer02(isDark),
                    borderRadius: BorderRadius.circular(ShardDimensions.r6),
                    border: Border.all(color: ShardColors.borderSubtle(isDark)),
                  ),
                  alignment: Alignment.center,
                  child: Icon(activePersona['icon'], color: activePersona['color'], size: 15),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Settings Scrollable Content
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  // SECTION: ACCOUNT
                  _buildSectionHeader('PROFILE & IDENTITY'),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: ShardColors.layer01(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r10),
                      border: Border.all(color: ShardColors.borderSubtle(isDark)),
                      boxShadow: ShardShadows.raised(isDark),
                    ),
                    child: Column(
                      children: [
                        _buildListItem(
                          icon: activePersona['icon'],
                          iconColor: activePersona['color'],
                          title: widget.provider.userName,
                          subtitle: widget.provider.isGuest ? 'Local Profile • Guest Mode' : 'Sync Profile • Connected',
                          onTap: _showProfileEditor,
                        ),
                        Divider(color: ShardColors.borderSubtle(isDark), height: 1, thickness: 1),
                        _buildListItem(
                          icon: Icons.tune_rounded,
                          iconColor: ShardColors.accentPlus(isDark),
                          title: 'Configure Default Jury',
                          subtitle: 'Manage starting parallel inference models',
                          onTap: _showDefaultJuryEditor,
                        ),
                        if (!widget.provider.isGuest) ...[
                          Divider(color: ShardColors.borderSubtle(isDark), height: 1, thickness: 1),
                          _buildListItem(
                            icon: Icons.lock_outline_rounded,
                            iconColor: ShardColors.accentPlus(isDark),
                            title: 'Change Sync Password',
                            subtitle: 'Update your account database credentials',
                            onTap: _showPasswordEditor,
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // SECTION: OPENROUTER API CONFIGURATION
                  _buildSectionHeader('OPENROUTER API ENGINE'),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: ShardColors.layer01(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r10),
                      border: Border.all(color: ShardColors.borderSubtle(isDark)),
                      boxShadow: ShardShadows.raised(isDark),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'API Key Configuration',
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: ShardColors.text(isDark),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                              decoration: BoxDecoration(
                                color: ShardColors.layer02(isDark),
                                borderRadius: BorderRadius.circular(ShardDimensions.r4),
                                border: Border.all(color: ShardColors.borderSubtle(isDark)),
                              ),
                              child: Text(
                                _keyController.text.trim().isNotEmpty ? 'LIVE ENGINE' : 'SIMULATION',
                                style: GoogleFonts.ibmPlexMono(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w600,
                                  color: _keyController.text.trim().isNotEmpty
                                      ? const Color(0xFF10B981)
                                      : ShardColors.accentPlus(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 38,
                          decoration: BoxDecoration(
                            color: ShardColors.layer02(isDark),
                            borderRadius: BorderRadius.circular(ShardDimensions.r6),
                            border: Border.all(color: ShardColors.borderSubtle(isDark)),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _keyController,
                                  obscureText: _obscureKey,
                                  style: GoogleFonts.ibmPlexMono(fontSize: 12, color: ShardColors.text(isDark)),
                                  decoration: InputDecoration(
                                    hintText: 'sk-or-••••••••••••••••••••••••',
                                    hintStyle: GoogleFonts.ibmPlexMono(
                                      color: ShardColors.textMuted(isDark),
                                      fontSize: 12,
                                    ),
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                                  ),
                                  onChanged: (val) {
                                    widget.provider.setApiKey(val);
                                    setState(() {});
                                  },
                                ),
                              ),
                              IconButton(
                                iconSize: 16,
                                constraints: const BoxConstraints(),
                                padding: const EdgeInsets.all(4),
                                icon: Icon(
                                  _obscureKey ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                  color: ShardColors.textMuted(isDark),
                                ),
                                onPressed: () => setState(() => _obscureKey = !_obscureKey),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Enables real concurrent execution across frontier models. If omitted, Shard runs with high-fidelity local simulation.',
                          style: GoogleFonts.inter(
                            color: ShardColors.textMuted(isDark),
                            fontSize: 11.5,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // SECTION: INFERENCE & SAMPLING PARAMETERS (SLIDERS)
                  _buildSectionHeader('INFERENCE & SAMPLING PARAMETERS'),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    decoration: BoxDecoration(
                      color: ShardColors.layer01(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r10),
                      border: Border.all(color: ShardColors.borderSubtle(isDark)),
                      boxShadow: ShardShadows.raised(isDark),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Temperature Slider
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Model Temperature',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: ShardColors.text(isDark),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Balance deterministic precision vs creative diversity',
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      color: ShardColors.textMuted(isDark),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: ShardColors.layer02(isDark),
                                borderRadius: BorderRadius.circular(ShardDimensions.r4),
                                border: Border.all(color: ShardColors.borderSubtle(isDark)),
                              ),
                              child: Text(
                                _temperature.toStringAsFixed(2),
                                style: GoogleFonts.ibmPlexMono(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: ShardColors.accentPlus(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        SliderTheme(
                          data: SliderThemeData(
                            activeTrackColor: ShardColors.accentPlus(isDark),
                            inactiveTrackColor: ShardColors.layer02(isDark),
                            thumbColor: ShardColors.accentPlus(isDark),
                            overlayColor: ShardColors.accentPlus(isDark).withOpacity(0.16),
                            trackHeight: 3.0,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
                          ),
                          child: Slider(
                            value: _temperature,
                            min: 0.0,
                            max: 1.0,
                            divisions: 20,
                            onChanged: (val) {
                              setState(() => _temperature = val);
                            },
                          ),
                        ),
                        Divider(color: ShardColors.borderSubtle(isDark), height: 16, thickness: 1),

                        // Max Tokens Slider
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Max Generation Tokens',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                      color: ShardColors.text(isDark),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Upper boundary on token response lengths per model',
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      color: ShardColors.textMuted(isDark),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: ShardColors.layer02(isDark),
                                borderRadius: BorderRadius.circular(ShardDimensions.r4),
                                border: Border.all(color: ShardColors.borderSubtle(isDark)),
                              ),
                              child: Text(
                                '${_maxTokens.toInt()} TOKENS',
                                style: GoogleFonts.ibmPlexMono(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: ShardColors.accentPlus(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        SliderTheme(
                          data: SliderThemeData(
                            activeTrackColor: ShardColors.accentPlus(isDark),
                            inactiveTrackColor: ShardColors.layer02(isDark),
                            thumbColor: ShardColors.accentPlus(isDark),
                            overlayColor: ShardColors.accentPlus(isDark).withOpacity(0.16),
                            trackHeight: 3.0,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
                            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
                          ),
                          child: Slider(
                            value: _maxTokens,
                            min: 512,
                            max: 8192,
                            divisions: 15,
                            onChanged: (val) {
                              setState(() => _maxTokens = val);
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // SECTION: PREFERENCES (SWITCHES)
                  _buildSectionHeader('APPLICATION PREFERENCES'),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: ShardColors.layer01(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r10),
                      border: Border.all(color: ShardColors.borderSubtle(isDark)),
                      boxShadow: ShardShadows.raised(isDark),
                    ),
                    child: Column(
                      children: [
                        _buildToggleItem(
                          icon: Icons.dark_mode_outlined,
                          title: 'Dark Mode Foundation',
                          subtitle: 'OpenCode calibrated dark grey ramp',
                          value: isDark,
                          onChanged: (_) => widget.provider.toggleTheme(),
                        ),
                        Divider(color: ShardColors.borderSubtle(isDark), height: 1, thickness: 1),
                        _buildToggleItem(
                          icon: Icons.vibration_rounded,
                          title: 'Haptic Feedback',
                          subtitle: 'Tactile responses on actions and submissions',
                          value: _hapticFeedback,
                          onChanged: (val) => setState(() => _hapticFeedback = val),
                        ),
                        Divider(color: ShardColors.borderSubtle(isDark), height: 1, thickness: 1),
                        _buildToggleItem(
                          icon: Icons.history_rounded,
                          title: 'Persist Conversations',
                          subtitle: 'Keep local session history across app relaunches',
                          value: _saveHistory,
                          onChanged: (val) => setState(() => _saveHistory = val),
                        ),
                        Divider(color: ShardColors.borderSubtle(isDark), height: 1, thickness: 1),
                        _buildToggleItem(
                          icon: Icons.stream_rounded,
                          title: 'Stream Response Tokens',
                          subtitle: 'Animate live incoming tokens with realistic cadence',
                          value: _streamTokens,
                          onChanged: (val) => setState(() => _streamTokens = val),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),

                  // SECTION: DATA & STORAGE
                  _buildSectionHeader('DATA & SESSIONS'),
                  const SizedBox(height: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: ShardColors.layer01(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r10),
                      border: Border.all(color: ShardColors.borderSubtle(isDark)),
                      boxShadow: ShardShadows.raised(isDark),
                    ),
                    child: Column(
                      children: [
                        _buildListItem(
                          icon: Icons.delete_outline_rounded,
                          iconColor: const Color(0xFFEF4444),
                          title: 'Clear Conversations',
                          subtitle: 'Permanently purge local conversation history',
                          onTap: _showClearConversationsConfirmDialog,
                        ),
                        Divider(color: ShardColors.borderSubtle(isDark), height: 1, thickness: 1),
                        _buildListItem(
                          icon: Icons.logout_rounded,
                          iconColor: ShardColors.textMuted(isDark),
                          title: 'Sign Out',
                          subtitle: 'Disconnect from current identity profile',
                          onTap: () async {
                            final navigator = Navigator.of(context);
                            await widget.provider.signOut();
                            if (mounted) {
                              navigator.popUntil((route) => route.isFirst);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    final panelFrame = Container(
      decoration: BoxDecoration(
        color: ShardColors.background(isDark),
        borderRadius: BorderRadius.circular(isWide ? ShardDimensions.r10 : 0),
        border: isWide
            ? Border.all(color: ShardColors.borderSubtle(isDark), width: 1.0)
            : null,
        boxShadow: isWide ? ShardShadows.raised(isDark) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );

    return Scaffold(
      backgroundColor: ShardColors.chassis(isDark),
      body: SafeArea(
        child: isWide
            ? Padding(
                padding: const EdgeInsets.all(ShardDimensions.shellInset),
                child: panelFrame,
              )
            : panelFrame,
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    final isDark = widget.provider.isDarkMode;
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 4.0),
      child: Text(
        title.toUpperCase(),
        style: GoogleFonts.ibmPlexMono(
          color: isDark ? const Color(0xFFAEAEAE) : ShardColors.textMuted(isDark),
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildListItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final isDark = widget.provider.isDarkMode;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(ShardDimensions.r6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: ShardColors.layer02(isDark),
                borderRadius: BorderRadius.circular(ShardDimensions.r6),
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: iconColor, size: 16),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: ShardColors.text(isDark),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      color: ShardColors.textMuted(isDark),
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: ShardColors.textMuted(isDark), size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildToggleItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final isDark = widget.provider.isDarkMode;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: ShardColors.layer02(isDark),
              borderRadius: BorderRadius.circular(ShardDimensions.r6),
            ),
            alignment: Alignment.center,
            child: Icon(icon, color: ShardColors.textMuted(isDark), size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: ShardColors.text(isDark),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    color: ShardColors.textMuted(isDark),
                  ),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            activeThumbColor: ShardColors.accentPlus(isDark),
            activeTrackColor: ShardColors.accentPlus(isDark).withOpacity(0.38),
            inactiveThumbColor: isDark ? ShardColors.grey600 : ShardColors.grey400,
            inactiveTrackColor: ShardColors.layer02(isDark),
            onChanged: (val) {
              HapticFeedback.selectionClick();
              onChanged(val);
            },
          ),
        ],
      ),
    );
  }
}
