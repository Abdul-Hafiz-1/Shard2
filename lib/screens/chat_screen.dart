import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../theme/shard_style.dart';
import '../models/chat_message.dart';
import '../providers/chat_provider.dart';
import '../widgets/glass_container.dart';
import '../widgets/atmospheric_glow.dart';
import '../widgets/jury_response_card.dart';
import '../widgets/model_multi_selector.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';

class ChatScreen extends StatefulWidget {
  final ChatProvider provider;
  const ChatScreen({Key? key, required this.provider}) : super(key: key);

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with TickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late ChatProvider _chatProvider;
  bool _isProviderInitialized = false;

  // Tap-to-toggle mic state
  bool _isRecording = false;
  late AnimationController _recordingController;
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;

  // Sidebar collapse state (wide screens)
  bool _isSidebarCollapsed = false;

  final List<Map<String, dynamic>> _allProtocols = [
    {
      'icon': Icons.code,
      'title': 'Audit Contract',
      'prompt': 'Deconstruct this smart contract framework and audit for security leaks.',
    },
    {
      'icon': Icons.compare_arrows,
      'title': 'Compare LLMs',
      'prompt': 'Compare the technical reasoning capabilities and context bounds of Nemotron and Gemini.',
    },
    {
      'icon': Icons.trending_up,
      'title': 'Trend Analysis',
      'prompt': 'Deconstruct global generative AI and prestige market trends for next quarter.',
    },
    {
      'icon': Icons.psychology_outlined,
      'title': 'Jury Brainstorm',
      'prompt': 'Appoint a custom model jury to outline a premium web application structure.',
    },
    {
      'icon': Icons.terminal,
      'title': 'Refactor Code',
      'prompt': 'Optimize this asynchronous network routing model and improve runtime overhead.',
    },
    {
      'icon': Icons.security,
      'title': 'Audit Encryption',
      'prompt': 'Explain the security implications of utilizing zero-knowledge proofs on off-chain storage.',
    },
    {
      'icon': Icons.auto_awesome,
      'title': 'Write UI Spec',
      'prompt': 'Draft a geometric visual specifications guide inspired by modern glassmorphic styling.',
    },
  ];

  late List<Map<String, dynamic>> _randomizedProtocols;

  @override
  void initState() {
    super.initState();
    _recordingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _initSpeech();

    // Shuffle and pick 4 random compact protocols
    _randomizedProtocols = List.from(_allProtocols)..shuffle();
    _randomizedProtocols = _randomizedProtocols.take(4).toList();
  }

  Future<void> _initSpeech() async {
    try {
      final enabled = await _speechToText.initialize(
        onError: (val) => debugPrint('Speech error: $val'),
        onStatus: (val) {
          debugPrint('Speech status: $val');
          // Auto-stop when speech recognition finishes naturally
          if (val == 'done' || val == 'notListening') {
            if (_isRecording && mounted) {
              setState(() {
                _isRecording = false;
              });
              _recordingController.stop();
              _recordingController.reset();
            }
          }
        },
      );
      if (mounted) {
        setState(() {
          _speechEnabled = enabled;
        });
      }
    } catch (e) {
      debugPrint('Speech init failed: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_isProviderInitialized) {
      _chatProvider = widget.provider;
      _chatProvider.addListener(_onStateChanged);
      _isProviderInitialized = true;
    }
  }

  @override
  void dispose() {
    if (_isProviderInitialized) {
      _chatProvider.removeListener(_onStateChanged);
    }
    _messageController.dispose();
    _scrollController.dispose();
    _recordingController.dispose();
    _speechToText.stop();
    super.dispose();
  }

  void _onStateChanged() {
    if (mounted) {
      setState(() {});
      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showApiKeyWarningSheet(BuildContext context, String pendingText) {
    final controller = TextEditingController();
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Padding(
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
              const SizedBox(height: 20),
              Row(
                children: [
                  const Icon(Icons.vpn_key_outlined, color: ShardColors.accent, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'OpenRouter API Key Required',
                      style: ShardTextStyles.headlineLgMobile(context).copyWith(
                        color: ShardColors.primary,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'A valid OpenRouter API key is required to query live AI models. Enter your key below, or use simulated response mode.',
                style: ShardTextStyles.bodySm(context),
              ),
              const SizedBox(height: 20),
              Text(
                'YOUR OPENROUTER API KEY',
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
                  controller: controller,
                  style: ShardTextStyles.bodyLg(context),
                  obscureText: true,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'sk-or-v1-...',
                    hintStyle: ShardTextStyles.bodyLg(context).copyWith(
                      color: ShardColors.mutedSlate.withOpacity(0.4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () {
                        Navigator.of(context).pop();
                        _messageController.clear();
                        _chatProvider.sendMessage(pendingText);
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: ShardColors.surfaceContainerLow.withOpacity(0.4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ShardColors.frostBorder),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'USE SIMULATION',
                          style: ShardTextStyles.button(context).copyWith(
                            color: ShardColors.onSurface,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () async {
                        final key = controller.text.trim();
                        if (key.isNotEmpty) {
                          await _chatProvider.setApiKey(key);
                          Navigator.of(context).pop();
                          _messageController.clear();
                          _chatProvider.sendMessage(pendingText);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: ShardColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'ACTIVATE LIVE',
                          style: ShardTextStyles.button(context).copyWith(
                            color: ShardColors.onPrimary,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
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
    );
  }

  void _submitMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    if (_chatProvider.apiKey.trim().isEmpty) {
      _showApiKeyWarningSheet(context, text);
      return;
    }

    _messageController.clear();
    _chatProvider.sendMessage(text);
  }

  void _openModelSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ModelMultiSelector(provider: _chatProvider),
    );
  }

  void _showModeInfo() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ShardColors.surfaceContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Shard Workspace Modes',
          style: ShardTextStyles.headlineMd(context).copyWith(color: ShardColors.primary),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildModeInfoRow(
              name: 'Jury Mode',
              desc: 'Concurrent parallel queries from multiple selected engines. Responses are generated simultaneously.',
              active: true,
            ),
            Divider(color: ShardColors.frostBorder, height: 24),
            _buildModeInfoRow(
              name: 'Council Mode (Soon)',
              desc: 'AI models discuss your prompt in an interactive round-table conversation to reach a consensus.',
              active: false,
            ),
            Divider(color: ShardColors.frostBorder, height: 24),
            _buildModeInfoRow(
              name: 'Workshop Mode (Soon)',
              desc: 'Sequential task execution. One model outlines, a second codes, and a third audits the output.',
              active: false,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'DISMISS',
              style: ShardTextStyles.button(context).copyWith(color: ShardColors.primary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeInfoRow({required String name, required String desc, required bool active}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          active ? Icons.lens : Icons.lock_outline,
          color: active ? ShardColors.primary : ShardColors.mutedSlate,
          size: 16,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: ShardTextStyles.headlineMd(context).copyWith(
                  fontSize: 14,
                  color: active ? ShardColors.onSurface : ShardColors.mutedSlate,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                desc,
                style: ShardTextStyles.bodySm(context).copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Tap-to-toggle microphone: first tap starts listening, second tap stops
  void _toggleMic() async {
    HapticFeedback.mediumImpact();
    if (_isRecording) {
      // Stop recording
      _recordingController.stop();
      _recordingController.reset();
      setState(() => _isRecording = false);
      if (_speechEnabled) {
        await _speechToText.stop();
      } else {
        _dictationTimer?.cancel();
      }
    } else {
      // Start recording
      setState(() => _isRecording = true);
      _recordingController.repeat(reverse: true);

      if (_speechEnabled) {
        await _speechToText.listen(
          onResult: (result) {
            if (mounted) {
              setState(() {
                _messageController.text = result.recognizedWords;
              });
            }
          },
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
        );
      } else {
        // Simulate dictation (no real speech permission available)
        _simulateDictation();
      }
    }
  }

  Timer? _dictationTimer;
  void _simulateDictation() {
    _messageController.clear();
    // Prompt user typed text shown character by character (no hardcoded content)
    final placeholder = 'Tap the mic icon again to stop and send your message...';
    final chars = placeholder.split('');
    int charIndex = 0;

    _dictationTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) {
      if (!_isRecording) {
        timer.cancel();
        _messageController.clear();
        return;
      }
      if (charIndex < chars.length) {
        if (mounted) {
          setState(() {
            _messageController.text = chars.sublist(0, charIndex + 1).join('');
          });
        }
        charIndex++;
      } else {
        timer.cancel();
      }
    });
  }

  void _copyPromptToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();

    final overlay = OverlayEntry(
      builder: (context) => Center(
        child: Material(
          color: Colors.transparent,
          child: GlassContainer(
            blur: 24.0,
            borderRadius: 20.0,
            color: ShardColors.obsidianGlass.withOpacity(0.85),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check, color: ShardColors.primary, size: 16),
                const SizedBox(width: 8),
                Text(
                  'Prompt Copied',
                  style: ShardTextStyles.labelCaps(context).copyWith(
                    color: ShardColors.primary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    Overlay.of(context).insert(overlay);
    Timer(const Duration(seconds: 2), () {
      overlay.remove();
    });
  }

  // ============================================================
  // GEMINI-STYLE SIDEBAR: Expanded version with recent chats
  // ============================================================
  Widget _buildExpandedSidebar(BuildContext context, {bool isDrawer = false}) {
    final recentPrompts = _chatProvider.userPrompts;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      width: 256,
      color: ShardColors.background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top header row: Logo + title + collapse button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 48, 8, 8),
            child: Row(
              children: [
                // Sparkle / Shard logo
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [ShardColors.accent, ShardColors.primary.withOpacity(0.6)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Icon(Icons.auto_awesome, color: Colors.black, size: 14),
                ),
                const SizedBox(width: 10),
                Text(
                  'Shard AI',
                  style: ShardTextStyles.headlineMd(context).copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.4,
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.menu, color: ShardColors.onSurfaceVariant, size: 20),
                  onPressed: () {
                    if (isDrawer) {
                      Navigator.of(context).pop();
                    } else {
                      setState(() => _isSidebarCollapsed = true);
                    }
                  },
                ),
              ],
            ),
          ),

          // New chat button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: InkWell(
              onTap: () {
                _chatProvider.clearChat();
                if (isDrawer) Navigator.of(context).pop();
              },
              borderRadius: BorderRadius.circular(24),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: ShardColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: ShardColors.frostBorder),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(Icons.edit_outlined, color: ShardColors.primary, size: 16),
                    const SizedBox(width: 10),
                    Text(
                      'New chat',
                      style: ShardTextStyles.bodySm(context).copyWith(
                        color: ShardColors.onSurface,
                        fontWeight: FontWeight.w500,
                        fontSize: 14,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),

          // Search chats
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: ShardColors.onSurfaceVariant, size: 18),
                    const SizedBox(width: 12),
                    Text(
                      'Search chats',
                      style: ShardTextStyles.bodySm(context).copyWith(
                        color: ShardColors.onSurfaceVariant,
                        fontSize: 13,
                        letterSpacing: 0,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Recent section label
          if (recentPrompts.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 16, 6),
              child: Text(
                'RECENT',
                style: ShardTextStyles.labelCaps(context).copyWith(
                  fontSize: 10,
                  color: ShardColors.mutedSlate,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: recentPrompts.length,
                itemBuilder: (context, index) {
                  final prompt = recentPrompts[recentPrompts.length - 1 - index]; // newest first
                  return InkWell(
                    onTap: () {
                      if (isDrawer) Navigator.of(context).pop();
                    },
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      margin: const EdgeInsets.only(bottom: 2),
                      child: Row(
                        children: [
                          const Icon(Icons.chat_bubble_outline, color: ShardColors.mutedSlate, size: 14),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              prompt.content,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: ShardTextStyles.bodySm(context).copyWith(
                                fontSize: 12.5,
                                color: ShardColors.onSurfaceVariant,
                                letterSpacing: 0,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ] else
            Expanded(
              child: Center(
                child: Text(
                  'No recent chats',
                  style: ShardTextStyles.bodySm(context).copyWith(
                    color: ShardColors.mutedSlate.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
              ),
            ),

          // Bottom footer row: Avatar + name + settings
          Divider(color: ShardColors.frostBorder, height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 24),
            child: Row(
              children: [
                // Avatar circle
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: _chatProvider.avatarGradient,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _chatProvider.userInitials,
                    style: ShardTextStyles.labelCaps(context).copyWith(
                      fontSize: 11,
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _chatProvider.userName,
                        overflow: TextOverflow.ellipsis,
                        style: ShardTextStyles.bodySm(context).copyWith(
                          color: ShardColors.onSurface,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                        ),
                      ),
                      Text(
                        _chatProvider.isGuest ? 'Guest' : 'Cloud Synced',
                        style: ShardTextStyles.bodySm(context).copyWith(
                          color: ShardColors.mutedSlate,
                          fontSize: 10,
                          letterSpacing: 0,
                        ),
                      ),
                    ],
                  ),
                ),
                // Settings icon
                IconButton(
                  icon: const Icon(Icons.settings_outlined, color: ShardColors.onSurfaceVariant, size: 18),
                  tooltip: 'Settings',
                  onPressed: () {
                    if (isDrawer) Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => SettingsScreen(provider: _chatProvider),
                      ),
                    );
                  },
                ),
                // Logout icon
                IconButton(
                  icon: const Icon(Icons.logout, color: ShardColors.mutedSlate, size: 18),
                  tooltip: 'Sign out',
                  onPressed: () async {
                    await _chatProvider.signOut();
                    if (mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (context) => SplashScreen(provider: _chatProvider)),
                        (route) => false,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // GEMINI-STYLE COLLAPSED RIBBON (icon-only vertical rail)
  // ============================================================
  Widget _buildCollapsedRail(BuildContext context) {
    return Container(
      width: 72,
      color: ShardColors.background,
      child: Column(
        children: [
          const SizedBox(height: 52),
          // Menu / expand button
          IconButton(
            icon: const Icon(Icons.menu, color: ShardColors.onSurfaceVariant, size: 22),
            tooltip: 'Expand sidebar',
            onPressed: () => setState(() => _isSidebarCollapsed = false),
          ),
          const SizedBox(height: 8),
          // New chat
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: ShardColors.primary, size: 22),
            tooltip: 'New chat',
            onPressed: () => _chatProvider.clearChat(),
          ),
          const SizedBox(height: 8),
          // Search
          IconButton(
            icon: const Icon(Icons.search, color: ShardColors.onSurfaceVariant, size: 22),
            tooltip: 'Search chats',
            onPressed: () {},
          ),
          const Spacer(),
          // Settings
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: ShardColors.onSurfaceVariant, size: 22),
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => SettingsScreen(provider: _chatProvider),
              ),
            ),
          ),
          // Avatar / account
          Padding(
            padding: const EdgeInsets.only(bottom: 24),
            child: GestureDetector(
              onTap: () async {
                await _chatProvider.signOut();
                if (mounted) {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => SplashScreen(provider: _chatProvider)),
                    (route) => false,
                  );
                }
              },
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: _chatProvider.avatarGradient,
                ),
                alignment: Alignment.center,
                child: Text(
                  _chatProvider.userInitials,
                  style: ShardTextStyles.labelCaps(context).copyWith(
                    fontSize: 11,
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWide = screenWidth >= 700;

    final Widget mainChatCanvas = Column(
      children: [
        Expanded(
          child: _chatProvider.userPrompts.isEmpty
              ? _buildWelcomeDashboard()
              : ListView.builder(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(
                    left: 16.0,
                    right: 16.0,
                    top: 16.0,
                    bottom: 120.0,
                  ),
                  itemCount: _chatProvider.userPrompts.length,
                  itemBuilder: (context, index) {
                    final userPrompt = _chatProvider.userPrompts[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildUserBubble(userPrompt),
                        const SizedBox(height: 8),
                        JuryResponseCard(
                          key: ValueKey(userPrompt.responseGroup),
                          promptText: userPrompt.content,
                          responseGroup: userPrompt.responseGroup,
                          provider: _chatProvider,
                        ),
                        const SizedBox(height: 24),
                      ],
                    );
                  },
                ),
        ),
      ],
    );

    Widget scaffoldBody;
    if (isWide) {
      scaffoldBody = Row(
        children: [
          // Collapsible sidebar
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) => SizeTransition(
              axis: Axis.horizontal,
              sizeFactor: animation,
              child: child,
            ),
            child: _isSidebarCollapsed
                ? _buildCollapsedRail(context)
                : _buildExpandedSidebar(context, isDrawer: false),
          ),
          Container(width: 1, color: ShardColors.frostBorder),
          Expanded(
            child: AtmosphericGlow(
              child: SafeArea(
                bottom: false,
                child: mainChatCanvas,
              ),
            ),
          ),
        ],
      );
    } else {
      scaffoldBody = AtmosphericGlow(
        child: SafeArea(
          bottom: false,
          child: mainChatCanvas,
        ),
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: ShardColors.background,

      appBar: isWide
          ? null
          : AppBar(
              backgroundColor: ShardColors.obsidianGlass,
              elevation: 0,
              leading: IconButton(
                icon: const Icon(Icons.menu, color: ShardColors.primary, size: 22),
                onPressed: () => _scaffoldKey.currentState?.openDrawer(),
              ),
              title: GestureDetector(
                onTap: _showModeInfo,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'SHARD AI',
                      style: ShardTextStyles.headlineMd(context).copyWith(
                        color: ShardColors.primary,
                        letterSpacing: 2.0,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: ShardColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: ShardColors.primary.withOpacity(0.2)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.group_work_outlined, color: ShardColors.primary, size: 10),
                          const SizedBox(width: 4),
                          Text(
                            _chatProvider.activeMode.toUpperCase(),
                            style: ShardTextStyles.labelCaps(context).copyWith(
                              fontSize: 8,
                              color: ShardColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: Colors.transparent,
              child: _buildExpandedSidebar(context, isDrawer: true),
            ),

      body: scaffoldBody,

      // Floating input dock
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          left: isWide ? (_isSidebarCollapsed ? 88.0 : 272.0) : 16.0,
          right: 16.0,
          bottom: 20.0,
        ),
        child: GlassContainer(
          blur: 32.0,
          borderRadius: 24.0,
          color: ShardColors.inputOverlay,
          borderColor: ShardColors.frostBorder,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isRecording)
                _buildRecordingFeedbackWaveform()
              else ...[
                Row(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ..._chatProvider.selectedModels.map((model) {
                              return Container(
                                margin: const EdgeInsets.only(right: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: model.color.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: model.color.withOpacity(0.2),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(model.icon, size: 12, color: model.color),
                                    const SizedBox(width: 4),
                                    Text(
                                      model.name,
                                      style: ShardTextStyles.labelCaps(context).copyWith(
                                        fontSize: 9,
                                        color: model.color,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                            InkWell(
                              onTap: _openModelSelector,
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: ShardColors.surfaceContainerHighest.withOpacity(0.5),
                                  border: Border.all(color: ShardColors.frostBorder),
                                ),
                                child: const Icon(
                                  Icons.add,
                                  size: 14,
                                  color: ShardColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Text(
                      '${_chatProvider.selectedModelIds.length} ACTIVE',
                      style: ShardTextStyles.labelCaps(context).copyWith(fontSize: 8),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    // Single-tap toggle mic
                    GestureDetector(
                      onTap: _toggleMic,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _isRecording
                              ? ShardColors.accent.withOpacity(0.15)
                              : ShardColors.surfaceContainerHighest.withOpacity(0.3),
                          border: Border.all(
                            color: _isRecording
                                ? ShardColors.accent.withOpacity(0.4)
                                : Colors.transparent,
                            width: 1.0,
                          ),
                        ),
                        child: Icon(
                          _isRecording ? Icons.mic : Icons.mic_none,
                          color: _isRecording ? ShardColors.accent : ShardColors.primary,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: ShardTextStyles.bodyLg(context).copyWith(fontSize: 15),
                        maxLines: null,
                        keyboardType: TextInputType.multiline,
                        decoration: InputDecoration(
                          hintText: 'Ask concurrently to your selected jury...',
                          hintStyle: ShardTextStyles.bodyLg(context).copyWith(
                            color: ShardColors.mutedSlate.withOpacity(0.5),
                            fontSize: 15,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        ),
                        onSubmitted: (_) => _submitMessage(),
                      ),
                    ),
                    InkWell(
                      onTap: _submitMessage,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: ShardColors.primary,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: ShardColors.primary.withOpacity(0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.arrow_upward,
                          color: ShardColors.onPrimary,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Welcome Dashboard integrated directly into empty chat canvas
  Widget _buildWelcomeDashboard() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 36),
          // Branding Header
          Center(
            child: Column(
              children: [
                ShaderMask(
                  shaderCallback: (bounds) => LinearGradient(
                    colors: [ShardColors.primary, ShardColors.secondary.withOpacity(0.8)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ).createShader(bounds),
                  child: Text(
                    'SHARD AI',
                    style: ShardTextStyles.displayLg(context).copyWith(
                      fontSize: 38,
                      letterSpacing: -1.0,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'How can Shard accelerate your cognitive workflow today?',
                  textAlign: TextAlign.center,
                  style: ShardTextStyles.bodyLg(context).copyWith(
                    color: ShardColors.onSurfaceVariant,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 40),

          Text(
            'QUICK PROTOCOLS',
            style: ShardTextStyles.labelCaps(context).copyWith(
              fontSize: 9,
              color: ShardColors.accent.withOpacity(0.75),
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 10),

          // Shuffled randomized quick protocol grid
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.9,
            children: _randomizedProtocols.map((p) {
              return _buildShortcutCard(
                icon: p['icon'] as IconData,
                title: p['title'] as String,
                prompt: p['prompt'] as String,
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildShortcutCard({
    required IconData icon,
    required String title,
    required String prompt,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          _messageController.text = prompt;
        });
        HapticFeedback.lightImpact();
      },
      borderRadius: BorderRadius.circular(12.0),
      child: GlassContainer(
        padding: const EdgeInsets.all(12.0),
        borderRadius: 12.0,
        borderColor: ShardColors.frostBorder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ShardColors.surfaceContainerHigh.withOpacity(0.5),
                  ),
                  child: Icon(
                    icon,
                    color: ShardColors.accent,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ShardTextStyles.headlineMd(context).copyWith(
                      fontSize: 12,
                      color: ShardColors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Text(
                prompt,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ShardTextStyles.bodySm(context).copyWith(
                  fontSize: 9.5,
                  color: ShardColors.mutedSlate,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // User prompt bubble
  Widget _buildUserBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Align(
        alignment: Alignment.centerRight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            GestureDetector(
              onLongPress: () => _copyPromptToClipboard(message.content),
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.of(context).size.width * 0.8,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: ShardColors.userSurface,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(16),
                    topRight: Radius.circular(16),
                    bottomLeft: Radius.circular(16),
                  ),
                  border: Border.all(color: ShardColors.frostBorder),
                ),
                child: Text(
                  message.content,
                  style: ShardTextStyles.bodyLg(context).copyWith(fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'YOU',
              style: ShardTextStyles.labelCaps(context).copyWith(
                fontSize: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Audio wave pulsing dictation overlay
  Widget _buildRecordingFeedbackWaveform() {
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 12),
              Text(
                'LISTENING... TAP MIC TO STOP',
                style: ShardTextStyles.labelCaps(context).copyWith(
                  color: ShardColors.primary,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          // Pulsing wave lines
          AnimatedBuilder(
            animation: _recordingController,
            builder: (context, child) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(6, (index) {
                  final double pulse = math.sin(_recordingController.value * 2 * math.pi + (index * 0.8));
                  final double height = 10 + 15 * pulse.abs();
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2.0),
                    width: 3.0,
                    height: height,
                    decoration: BoxDecoration(
                      color: ShardColors.accent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }),
              );
            },
          ),
          // Tap to stop
          GestureDetector(
            onTap: _toggleMic,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ShardColors.accent.withOpacity(0.15),
                border: Border.all(color: ShardColors.accent.withOpacity(0.4)),
              ),
              child: const Icon(Icons.stop, color: ShardColors.accent, size: 16),
            ),
          ),
        ],
      ),
    );
  }
}
