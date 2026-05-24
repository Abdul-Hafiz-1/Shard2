import 'package:flutter/material.dart';
import '../theme/shard_style.dart';
import '../widgets/glass_container.dart';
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
      'color': ShardColors.primary,
      'icon': Icons.person_outline,
    },
    {
      'name': 'Obsidian Logic',
      'color': ShardColors.secondary,
      'icon': Icons.diamond_outlined,
    },
    {
      'name': 'Cybernetic Spark',
      'color': ShardColors.accent,
      'icon': Icons.bolt_outlined,
    },
    {
      'name': 'Muted Oracle',
      'color': ShardColors.tertiary,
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

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: GlassContainer(
            blur: 40.0,
            borderRadius: 24.0,
            color: ShardColors.obsidianGlass.withOpacity(0.95),
            borderColor: ShardColors.frostBorder,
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
                      color: ShardColors.onSurfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Profile Customization',
                  style: ShardTextStyles.headlineLgMobile(context).copyWith(
                    color: ShardColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Establish your cybernetic identity credentials.',
                  style: ShardTextStyles.bodySm(context),
                ),
                const SizedBox(height: 24),
                
                // Name Input
                Text(
                  'DISPLAY NAME',
                  style: ShardTextStyles.labelCaps(context).copyWith(fontSize: 10),
                ),
                const SizedBox(height: 8),
                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: ShardColors.inputOverlay,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: ShardColors.frostBorder),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: nameController,
                    style: ShardTextStyles.bodyLg(context),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'Enter name...',
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Personas Avatar Selection
                Text(
                  'SELECT DIGITAL PERSONA',
                  style: ShardTextStyles.labelCaps(context).copyWith(fontSize: 10),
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
                          color: isSel ? p['color'].withOpacity(0.15) : ShardColors.surfaceContainerLow.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSel ? p['color'] : ShardColors.frostBorder,
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(p['icon'], color: isSel ? p['color'] : ShardColors.onSurfaceVariant, size: 20),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                p['name'],
                                style: ShardTextStyles.headlineMd(context).copyWith(
                                  fontSize: 12,
                                  color: isSel ? p['color'] : ShardColors.onSurface,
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
                      color: ShardColors.primary,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      'APPLY CHANGES',
                      style: ShardTextStyles.button(context).copyWith(
                        color: ShardColors.onPrimary,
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

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: ShardColors.surfaceContainer,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(
            'Change Account Password',
            style: ShardTextStyles.headlineMd(context).copyWith(color: ShardColors.primary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CURRENT PASSWORD',
                style: ShardTextStyles.labelCaps(context).copyWith(fontSize: 9),
              ),
              const SizedBox(height: 6),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: ShardColors.inputOverlay,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ShardColors.frostBorder),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: currentController,
                  obscureText: true,
                  style: ShardTextStyles.bodyLg(context).copyWith(fontSize: 14),
                  decoration: const InputDecoration(border: InputBorder.none, hintText: 'Current password'),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'NEW PASSWORD',
                style: ShardTextStyles.labelCaps(context).copyWith(fontSize: 9),
              ),
              const SizedBox(height: 6),
              Container(
                height: 48,
                decoration: BoxDecoration(
                  color: ShardColors.inputOverlay,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ShardColors.frostBorder),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: TextField(
                  controller: newController,
                  obscureText: true,
                  style: ShardTextStyles.bodyLg(context).copyWith(fontSize: 14),
                  decoration: const InputDecoration(border: InputBorder.none, hintText: 'New password'),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('CANCEL', style: ShardTextStyles.button(context).copyWith(color: ShardColors.mutedSlate)),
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
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: ShardColors.primary))
                  : Text('SAVE', style: ShardTextStyles.button(context).copyWith(color: ShardColors.primary)),
            ),
          ],
        ),
      ),
    );
  }

  void _showDefaultJuryEditor() {
    final Set<String> selectedJury = Set.from(widget.provider.selectedModelIds);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => GlassContainer(
          blur: 40.0,
          borderRadius: 24.0,
          color: ShardColors.obsidianGlass.withOpacity(0.95),
          borderColor: ShardColors.frostBorder,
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
                    color: ShardColors.onSurfaceVariant.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Configure Default Jury',
                style: ShardTextStyles.headlineLgMobile(context).copyWith(color: ShardColors.primary),
              ),
              const SizedBox(height: 4),
              Text(
                'Configure which active engines initialize your Jury sessions.',
                style: ShardTextStyles.bodySm(context),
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
                          color: isSel ? model.color.withOpacity(0.3) : ShardColors.frostBorder,
                        ),
                      ),
                      child: CheckboxListTile(
                        value: isSel,
                        activeColor: model.color,
                        checkColor: Colors.black,
                        title: Text(
                          model.name,
                          style: ShardTextStyles.headlineMd(context).copyWith(
                            color: isSel ? model.color : ShardColors.onSurface,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          model.description,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ShardTextStyles.bodySm(context).copyWith(fontSize: 11),
                        ),
                        secondary: Icon(model.icon, color: isSel ? model.color : ShardColors.outline),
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
                    color: ShardColors.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'APPLY ENVIRONMENT CHANGES',
                    style: ShardTextStyles.button(context).copyWith(
                      color: ShardColors.onPrimary,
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

  @override
  Widget build(BuildContext context) {
    final activePersona = _personas[widget.provider.avatarIndex];

    return Scaffold(
      backgroundColor: ShardColors.background,
      appBar: AppBar(
        backgroundColor: ShardColors.obsidianGlass,
        elevation: 0,
        centerTitle: false,
        title: Text(
          'SHARD AI',
          style: ShardTextStyles.headlineMd(context).copyWith(
            color: ShardColors.primary,
            letterSpacing: 2.0,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: ShardColors.primary),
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
              style: ShardTextStyles.headlineLg(context).copyWith(
                color: ShardColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Configure your artificial intelligence environment and global preferences.',
              style: ShardTextStyles.bodySm(context),
            ),
            const SizedBox(height: 32),

            // SECTION: ACCOUNT
            _buildSectionHeader('ACCOUNT'),
            const SizedBox(height: 8),
            GlassContainer(
              padding: EdgeInsets.zero,
              borderRadius: 16.0,
              child: Column(
                children: [
                  _buildListItem(
                    icon: activePersona['icon'],
                    iconColor: activePersona['color'],
                    title: widget.provider.userName,
                    subtitle: widget.provider.isGuest ? 'Local Profile • Guest Mode' : 'Cloud Sync Profile • Connected',
                    onTap: _showProfileEditor,
                  ),
                  Divider(color: ShardColors.frostBorder, height: 1),
                  _buildListItem(
                    icon: Icons.group_work_outlined,
                    iconColor: ShardColors.primary,
                    title: 'Configure Default Jury',
                    subtitle: 'Manage active default starting engines',
                    onTap: _showDefaultJuryEditor,
                  ),
                  if (!widget.provider.isGuest) ...[
                    Divider(color: ShardColors.frostBorder, height: 1),
                    _buildListItem(
                      icon: Icons.lock_outline,
                      iconColor: ShardColors.secondary,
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
            GlassContainer(
              padding: const EdgeInsets.all(16.0),
              borderRadius: 16.0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'OpenRouter API Key',
                        style: ShardTextStyles.headlineMd(context).copyWith(
                          fontSize: 14,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: ShardColors.primary.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ShardColors.primary.withOpacity(0.2)),
                        ),
                        child: Text(
                          _keyController.text.trim().isNotEmpty 
                              ? (widget.provider.isGuest ? 'LOCAL ACTIVE' : 'CLOUD SYNCED') 
                              : 'MOCK MODE ACTIVE',
                          style: ShardTextStyles.labelCaps(context).copyWith(
                            fontSize: 9,
                            color: ShardColors.primary,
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
                      color: ShardColors.inputOverlay,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: ShardColors.frostBorder),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _keyController,
                            obscureText: _obscureKey,
                            style: ShardTextStyles.bodyLg(context),
                            decoration: InputDecoration(
                              hintText: 'sk-or-••••••••••••••••••••••••',
                              hintStyle: ShardTextStyles.bodyLg(context).copyWith(
                                color: ShardColors.mutedSlate.withOpacity(0.5),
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
                            color: ShardColors.onSurfaceVariant,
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
                      color: ShardColors.mutedSlate,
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
            GlassContainer(
              padding: EdgeInsets.zero,
              borderRadius: 16.0,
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
                  Divider(color: ShardColors.frostBorder, height: 1),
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
                  Divider(color: ShardColors.frostBorder, height: 1),
                  ListTile(
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ShardColors.surfaceContainerHighest.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.bolt, color: ShardColors.onSurfaceVariant, size: 20),
                    ),
                    title: Text(
                      'Inference Speed',
                      style: ShardTextStyles.headlineMd(context).copyWith(fontSize: 14),
                    ),
                    subtitle: Text(
                      'Optimized for speed',
                      style: ShardTextStyles.bodySm(context),
                    ),
                    trailing: Text(
                      'MAX',
                      style: ShardTextStyles.labelCaps(context).copyWith(
                        color: ShardColors.secondary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Danger Zone Card (Signs out and loads onboarding Splash Screen)
            InkWell(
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
              child: GlassContainer(
                height: 56,
                borderColor: ShardColors.error.withOpacity(0.2),
                color: ShardColors.error.withOpacity(0.04),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.logout, color: ShardColors.error, size: 20),
                    const SizedBox(width: 12),
                    Text(
                      'Sign Out of Shard',
                      style: ShardTextStyles.button(context).copyWith(
                        color: ShardColors.error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(
                'SHARD AI Version 2.4.0 (Stable Build)',
                style: ShardTextStyles.bodySm(context).copyWith(
                  color: ShardColors.mutedSlate.withOpacity(0.5),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8.0),
      child: Text(
        label,
        style: ShardTextStyles.labelCaps(context).copyWith(
          color: ShardColors.primary.withOpacity(0.6),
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
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: iconColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: iconColor, size: 20),
      ),
      title: Text(
        title,
        style: ShardTextStyles.headlineMd(context).copyWith(fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: ShardTextStyles.bodySm(context),
      ),
      trailing: const Icon(Icons.chevron_right, color: ShardColors.onSurfaceVariant, size: 20),
    );
  }

  Widget _buildToggleItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: ShardColors.surfaceContainerHighest.withOpacity(0.3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: ShardColors.onSurfaceVariant, size: 20),
      ),
      title: Text(
        title,
        style: ShardTextStyles.headlineMd(context).copyWith(fontSize: 14),
      ),
      subtitle: Text(
        subtitle,
        style: ShardTextStyles.bodySm(context),
      ),
      trailing: Switch(
        value: value,
        activeTrackColor: ShardColors.primary.withOpacity(0.2),
        inactiveThumbColor: ShardColors.outline,
        inactiveTrackColor: ShardColors.surfaceContainerHighest,
        onChanged: onChanged,
      ),
    );
  }
}
