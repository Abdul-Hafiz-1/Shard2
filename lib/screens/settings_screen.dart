import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
import '../providers/chat_provider.dart';
import 'splash_screen.dart';

class SettingsScreen extends StatefulWidget {
  final ChatProvider provider;

  const SettingsScreen({Key? key, required this.provider}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _obscureKey = true;
  bool _hapticFeedback = true;
  bool _saveHistory = true;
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

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: ShardColors.sidebarBackground(isDark),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              border: Border.all(color: ShardColors.border(isDark)),
            ),
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: ShardColors.textMuted(isDark).withOpacity(0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Profile Customization',
                  style: GoogleFonts.inter(
                    color: ShardColors.text(isDark),
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Establish your cybernetic identity credentials.',
                  style: ShardTextStyles.bodySm(context).copyWith(
                    color: ShardColors.textMuted(isDark),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Name Input
                Text(
                  'DISPLAY NAME',
                  style: ShardTextStyles.labelCaps(context).copyWith(
                    fontSize: 10,
                    color: ShardColors.textMuted(isDark),
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: ShardColors.background(isDark),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ShardColors.border(isDark)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: nameController,
                    style: ShardTextStyles.bodyLg(context).copyWith(
                      color: ShardColors.text(isDark),
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Enter name...',
                      hintStyle: GoogleFonts.inter(
                        color: ShardColors.textMuted(isDark).withOpacity(0.4),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Personas Avatar Selection
                Text(
                  'SELECT DIGITAL PERSONA',
                  style: ShardTextStyles.labelCaps(context).copyWith(
                    fontSize: 10,
                    color: ShardColors.textMuted(isDark),
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 2.2,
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
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSel ? p['color'].withOpacity(0.15) : ShardColors.cardBackground(isDark).withOpacity(0.4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSel ? p['color'] : ShardColors.border(isDark),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(p['icon'], color: isSel ? p['color'] : ShardColors.textMuted(isDark), size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                p['name'],
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: isSel ? p['color'] : ShardColors.text(isDark),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 32),
                
                // Save button
                InkWell(
                  onTap: () {
                    widget.provider.updateProfile(nameController.text, activeIndex);
                    Navigator.of(context).pop();
                    setState(() {});
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 56,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: ShardColors.text(isDark),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'APPLY CHANGES',
                      style: ShardTextStyles.button(context).copyWith(
                        color: ShardColors.background(isDark),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showPasswordEditor() {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    bool isSaving = false;
    final isDark = widget.provider.isDarkMode;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: ShardColors.sidebarBackground(isDark),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: ShardColors.border(isDark)),
          ),
          title: Text(
            'Change Account Password',
            style: GoogleFonts.inter(color: ShardColors.text(isDark), fontWeight: FontWeight.bold, fontSize: 16),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CURRENT PASSWORD',
                style: ShardTextStyles.labelCaps(context).copyWith(
                  fontSize: 9,
                  color: ShardColors.textMuted(isDark),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: ShardColors.background(isDark),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ShardColors.border(isDark)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: currentController,
                  obscureText: true,
                  style: ShardTextStyles.bodyLg(context).copyWith(fontSize: 14, color: ShardColors.text(isDark)),
                  decoration: const InputDecoration(border: InputBorder.none, hintText: 'Current password'),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'NEW PASSWORD',
                style: ShardTextStyles.labelCaps(context).copyWith(
                  fontSize: 9,
                  color: ShardColors.textMuted(isDark),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: ShardColors.background(isDark),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ShardColors.border(isDark)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: newController,
                  obscureText: true,
                  style: ShardTextStyles.bodyLg(context).copyWith(fontSize: 14, color: ShardColors.text(isDark)),
                  decoration: const InputDecoration(border: InputBorder.none, hintText: 'New password'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('CANCEL', style: ShardTextStyles.button(context).copyWith(color: ShardColors.textMuted(isDark))),
            ),
            TextButton(
              onPressed: isSaving ? null : () async {
                final current = currentController.text;
                final newPwd = newController.text.trim();
                if (current.isEmpty || newPwd.isEmpty) return;
                
                setDialogState(() => isSaving = true);
                final success = await widget.provider.changePassword(current, newPwd);
                setDialogState(() => isSaving = false);
                
                if (mounted) {
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        success ? 'Password successfully changed and synced!' : 'Incorrect current password.',
                      ),
                      backgroundColor: success ? Colors.green : Colors.redAccent,
                    ),
                  );
                }
              },
              child: isSaving
                  ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: ShardColors.text(isDark)))
                  : Text('SAVE', style: ShardTextStyles.button(context).copyWith(color: ShardColors.text(isDark))),
            ),
          ],
        ),
      ),
    );
  }

  void _showDefaultJuryEditor() {
    final Set<String> selectedJury = Set.from(widget.provider.selectedModelIds);
    final isDark = widget.provider.isDarkMode;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          decoration: BoxDecoration(
            color: ShardColors.sidebarBackground(isDark),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: ShardColors.border(isDark)),
          ),
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: ShardColors.textMuted(isDark).withOpacity(0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Configure Default Jury',
                style: GoogleFonts.inter(color: ShardColors.text(isDark), fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Configure which active engines initialize your Jury sessions.',
                style: ShardTextStyles.bodySm(context).copyWith(color: ShardColors.textMuted(isDark)),
              ),
              const SizedBox(height: 20),
              
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.4,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: widget.provider.availableModels.length,
                  itemBuilder: (context, index) {
                    final model = widget.provider.availableModels[index];
                    final isSel = selectedJury.contains(model.id);
                    
                    return Card(
                      color: isSel ? model.color.withOpacity(0.08) : Colors.transparent,
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSel ? model.color.withOpacity(0.3) : ShardColors.border(isDark),
                        ),
                      ),
                      child: CheckboxListTile(
                        value: isSel,
                        activeColor: model.color,
                        checkColor: Colors.black,
                        title: Text(
                          model.name,
                          style: GoogleFonts.inter(
                            color: isSel ? model.color : ShardColors.text(isDark),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          model.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ShardTextStyles.bodySm(context).copyWith(fontSize: 11, color: ShardColors.textMuted(isDark)),
                        ),
                        secondary: Icon(model.icon, color: isSel ? model.color : ShardColors.textMuted(isDark)),
                        onChanged: (val) {
                          setModalState(() {
                            if (val == true) {
                              selectedJury.add(model.id);
                            } else {
                              if (selectedJury.length > 1) {
                                selectedJury.remove(model.id);
                              }
                            }
                          });
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 24),
              
              InkWell(
                onTap: () {
                  widget.provider.updateDefaultModels(selectedJury);
                  Navigator.of(context).pop();
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Default Jury configuration saved successfully!')),
                  );
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 56,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: ShardColors.text(isDark),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'APPLY ENVIRONMENT CHANGES',
                    style: ShardTextStyles.button(context).copyWith(
                      color: ShardColors.background(isDark),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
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
        backgroundColor: ShardColors.sidebarBackground(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ShardColors.border(isDark)),
        ),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 24),
            const SizedBox(width: 12),
            Text(
              'Clear Conversations',
              style: GoogleFonts.inter(
                color: ShardColors.text(isDark),
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to clear all conversations? This action will permanently purge your local encrypted chat database.',
          style: GoogleFonts.inter(
            color: ShardColors.text(isDark).withOpacity(0.8),
            fontSize: 14,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'CANCEL',
              style: GoogleFonts.inter(
                color: ShardColors.textMuted(isDark),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              widget.provider.clearAllSessions();
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('All conversations successfully purged.'),
                  backgroundColor: Colors.redAccent,
                ),
              );
            },
            child: const Text(
              'CLEAR ALL',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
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

    return Scaffold(
      backgroundColor: ShardColors.background(isDark),
      appBar: AppBar(
        backgroundColor: ShardColors.sidebarBackground(isDark),
        elevation: 0,
        centerTitle: false,
        title: Text(
          'SHARD',
          style: GoogleFonts.inter(
            color: ShardColors.text(isDark),
            letterSpacing: 0.5,
            fontWeight: FontWeight.bold,
            fontSize: 15,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: ShardColors.text(isDark)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: activePersona['color'].withOpacity(0.1),
              child: Icon(activePersona['icon'], color: activePersona['color'], size: 18),
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Text(
              'Settings',
              style: GoogleFonts.inter(
                color: ShardColors.text(isDark),
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Configure your artificial intelligence environment and global preferences.',
              style: ShardTextStyles.bodySm(context).copyWith(
                color: ShardColors.textMuted(isDark),
              ),
            ),
            const SizedBox(height: 32),

            // SECTION: ACCOUNT
            _buildSectionHeader('ACCOUNT'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: ShardColors.cardBackground(isDark),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ShardColors.border(isDark)),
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
                  Divider(color: ShardColors.border(isDark), height: 1),
                  _buildListItem(
                    icon: Icons.group_work_outlined,
                    iconColor: ShardColors.accentPlus(isDark),
                    title: 'Configure Default Jury',
                    subtitle: 'Manage active default starting engines',
                    onTap: _showDefaultJuryEditor,
                  ),
                  if (!widget.provider.isGuest) ...[
                    Divider(color: ShardColors.border(isDark), height: 1),
                    _buildListItem(
                      icon: Icons.lock_outline,
                      iconColor: ShardColors.accentPlus(isDark),
                      title: 'Change Sync Password',
                      subtitle: 'Update your cloud database password',
                      onTap: _showPasswordEditor,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // SECTION: OPENROUTER API CONFIGURATION
            _buildSectionHeader('API CONFIGURATION'),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: ShardColors.cardBackground(isDark),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ShardColors.border(isDark)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'OpenRouter API Key',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: ShardColors.text(isDark),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: ShardColors.accentPlus(isDark).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ShardColors.accentPlus(isDark).withOpacity(0.2)),
                        ),
                        child: Text(
                          _keyController.text.trim().isNotEmpty 
                              ? (widget.provider.isGuest ? 'LOCAL ACTIVE' : 'CLOUD SYNCED') 
                              : 'MOCK MODE ACTIVE',
                          style: ShardTextStyles.labelCaps(context).copyWith(
                            fontSize: 9,
                            color: ShardColors.accentPlus(isDark),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Key Input Field
                  Container(
                    height: 56,
                    decoration: BoxDecoration(
                      color: ShardColors.background(isDark),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: ShardColors.border(isDark)),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _keyController,
                            obscureText: _obscureKey,
                            style: ShardTextStyles.bodyLg(context).copyWith(color: ShardColors.text(isDark)),
                            decoration: InputDecoration(
                              hintText: 'sk-or-••••••••••••••••••••••••',
                              hintStyle: ShardTextStyles.bodyLg(context).copyWith(
                                color: ShardColors.textMuted(isDark).withOpacity(0.5),
                              ),
                              border: InputBorder.none,
                            ),
                            onChanged: (val) {
                              widget.provider.setApiKey(val);
                              setState(() {});
                            },
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            _obscureKey ? Icons.visibility : Icons.visibility_off,
                            color: ShardColors.textMuted(isDark),
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureKey = !_obscureKey;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Allows direct communication with real OpenRouter engines. Leave empty to use offline high-fidelity simulator mode.',
                    style: ShardTextStyles.bodySm(context).copyWith(
                      color: ShardColors.textMuted(isDark),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // SECTION: PREFERENCES
            _buildSectionHeader('PREFERENCES'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: ShardColors.cardBackground(isDark),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ShardColors.border(isDark)),
              ),
              child: Column(
                children: [
                  _buildToggleItem(
                    icon: Icons.vibration_outlined,
                    title: 'Haptic Feedback',
                    subtitle: 'Tactile response on interactions',
                    value: _hapticFeedback,
                    onChanged: (val) {
                      setState(() {
                        _hapticFeedback = val;
                      });
                    },
                  ),
                  Divider(color: ShardColors.border(isDark), height: 1),
                  _buildToggleItem(
                    icon: Icons.history_outlined,
                    title: 'Save History',
                    subtitle: 'Sync conversations across devices',
                    value: _saveHistory,
                    onChanged: (val) {
                      setState(() {
                        _saveHistory = val;
                      });
                    },
                  ),
                  Divider(color: ShardColors.border(isDark), height: 1),
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ShardColors.sidebarBackground(isDark),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(Icons.bolt, color: ShardColors.text(isDark), size: 20),
                    ),
                    title: Text(
                      'Inference Speed',
                      style: GoogleFonts.inter(fontSize: 14, color: ShardColors.text(isDark), fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      'Optimized for speed',
                      style: ShardTextStyles.bodySm(context).copyWith(color: ShardColors.textMuted(isDark)),
                    ),
                    trailing: Text(
                      'MAX',
                      style: ShardTextStyles.labelCaps(context).copyWith(
                        color: ShardColors.accentPlus(isDark),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // SECTION: DANGER ZONE
            _buildSectionHeader('DANGER ZONE'),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: ShardColors.cardBackground(isDark),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: ShardColors.border(isDark)),
              ),
              child: Column(
                children: [
                  _buildListItem(
                    icon: Icons.delete_forever_outlined,
                    iconColor: ShardColors.error,
                    title: 'Clear Conversations',
                    subtitle: 'Permanently purge all chat history',
                    onTap: _showClearConversationsConfirmDialog,
                  ),
                  Divider(color: ShardColors.border(isDark), height: 1),
                  _buildListItem(
                    icon: Icons.logout,
                    iconColor: ShardColors.error,
                    title: 'Sign Out',
                    subtitle: 'Sign out of your active session',
                    onTap: () async {
                      final navigator = Navigator.of(context);
                      await widget.provider.signOut();
                      if (mounted) {
                        navigator.pushAndRemoveUntil(
                          MaterialPageRoute(builder: (context) => SplashScreen(provider: widget.provider)),
                          (route) => false,
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(
                'Shard Version 2.4.0 (Stable Build)',
                style: ShardTextStyles.bodySm(context).copyWith(
                  color: ShardColors.textMuted(isDark).withOpacity(0.5),
                ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String label) {
    final isDark = widget.provider.isDarkMode;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Text(
        label,
        style: ShardTextStyles.labelCaps(context).copyWith(
          color: ShardColors.textMuted(isDark).withOpacity(0.6),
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
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.inter(fontSize: 14, color: ShardColors.text(isDark), fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        subtitle,
        style: ShardTextStyles.bodySm(context).copyWith(color: ShardColors.textMuted(isDark)),
      ),
      trailing: Icon(Icons.chevron_right, color: ShardColors.textMuted(isDark), size: 20),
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
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: ShardColors.sidebarBackground(isDark),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: ShardColors.text(isDark), size: 20),
      ),
      title: Text(
        title,
        style: GoogleFonts.inter(fontSize: 14, color: ShardColors.text(isDark), fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        subtitle,
        style: ShardTextStyles.bodySm(context).copyWith(color: ShardColors.textMuted(isDark)),
      ),
      trailing: Switch(
        value: value,
        activeTrackColor: ShardColors.accentPlus(isDark).withOpacity(0.2),
        activeColor: ShardColors.accentPlus(isDark),
        inactiveThumbColor: ShardColors.textMuted(isDark),
        inactiveTrackColor: ShardColors.sidebarBackground(isDark),
        onChanged: onChanged,
      ),
    );
  }
}
