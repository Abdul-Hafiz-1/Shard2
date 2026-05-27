import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import '../theme/shard_style.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../providers/chat_provider.dart';
import '../widgets/glass_container.dart';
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

  // Tap-to-toggle speech state
  bool _isRecording = false;
  late AnimationController _recordingController;
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;

  // Sidebar collapse state
  bool _isSidebarCollapsed = false;

  // Attachment state variables
  String? _attachedFileName;
  IconData? _attachedFileIcon;
  Color? _attachedFileColor;
  Uint8List? _attachedFileBytes;

  // Figma ChatGPT examples columns
  final List<String> _examples = [
    '"Explain quantum computing in simple terms"',
    '"Got any creative ideas for a 10 year old\'s birthday?"',
    '"How do I make an HTTP request in Javascript?"',
  ];

  final List<String> _capabilities = [
    'Remembers what user said earlier in the conversation',
    'Allows user to provide follow-up corrections',
    'Trained to decline inappropriate requests',
  ];

  final List<String> _limitations = [
    'May occasionally generate incorrect information',
    'May occasionally produce harmful instructions or biased content',
    'Limited knowledge of world and events after 2021',
  ];

  @override
  void initState() {
    super.initState();
    _recordingController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      final enabled = await _speechToText.initialize(
        onError: (val) => debugPrint('Speech error: $val'),
        onStatus: (val) {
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
    final isDark = _chatProvider.isDarkMode;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Padding(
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
              const SizedBox(height: 20),
              Row(
                children: [
                  Icon(Icons.vpn_key_outlined, color: ShardColors.accent(isDark), size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'OpenRouter API Key Required',
                      style: GoogleFonts.inter(
                        color: ShardColors.text(isDark),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'A valid OpenRouter API key is required to query live AI models. Enter your key below, or use simulated response mode.',
                style: ShardTextStyles.bodySm(context).copyWith(
                  color: ShardColors.textMuted(isDark),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'YOUR OPENROUTER API KEY',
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
                  controller: controller,
                  style: ShardTextStyles.bodyLg(context).copyWith(
                    color: ShardColors.text(isDark),
                  ),
                  obscureText: true,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'sk-or-v1-...',
                    hintStyle: ShardTextStyles.bodyLg(context).copyWith(
                      color: ShardColors.textMuted(isDark).withOpacity(0.4),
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
                          color: ShardColors.cardBackground(isDark),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: ShardColors.border(isDark)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'USE SIMULATION',
                          style: ShardTextStyles.button(context).copyWith(
                            color: ShardColors.text(isDark),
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
                          color: ShardColors.text(isDark),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'ACTIVATE LIVE',
                          style: ShardTextStyles.button(context).copyWith(
                            color: ShardColors.background(isDark),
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
    
    String finalPrompt = text;
    if (_attachedFileName != null) {
      finalPrompt = '[$_attachedFileName] $text';
    }

    final bytesToSend = _attachedFileBytes;
    final nameToSend = _attachedFileName;

    setState(() {
      _attachedFileName = null;
      _attachedFileIcon = null;
      _attachedFileColor = null;
      _attachedFileBytes = null;
    });

    _chatProvider.sendMessage(finalPrompt, fileBytes: bytesToSend, fileName: nameToSend);
  }

  void _openModelSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => ModelMultiSelector(provider: _chatProvider),
    );
  }

  Timer? _dictationTimer;
  int _dictationCharIndex = 0;
  List<String> _dictationChars = [];

  void _toggleMic() async {
    HapticFeedback.mediumImpact();
    if (_isRecording) {
      if (_speechEnabled) {
        await _speechToText.stop();
      } else {
        _dictationTimer?.cancel();
      }
      _recordingController.stop();
      _recordingController.reset();
      setState(() => _isRecording = false);
    } else {
      setState(() => _isRecording = true);
      _recordingController.repeat(reverse: true);

      if (_speechEnabled) {
        final String existingText = _messageController.text;
        await _speechToText.listen(
          onResult: (result) {
            if (mounted) {
              setState(() {
                if (existingText.trim().isEmpty) {
                  _messageController.text = result.recognizedWords;
                } else {
                  _messageController.text = '$existingText ${result.recognizedWords}';
                }
              });
            }
          },
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
        );
      } else {
        _startSimulatedDictation();
      }
    }
  }

  void _startSimulatedDictation() {
    final List<String> prompts = [
      "Analyze the visual aesthetics of the Shard landing dashboard and outline a responsive glassmorphism side navigation drawer.",
      "Compare open-source models with proprietary engines on code intelligence, focusing on 403 and 429 API error handling.",
      "Chain a Workshop sequence where an Elite Frontend Critic, a Senior Rust Engineer, and a Tech Writer design a Whisper-AI simulation.",
      "Draft a sequential design system using HSL tailored colors, premium dark modes, and dynamic micro-animations for an AI agent hub.",
      "Compare the model availability check accuracy between OpenRouter models under parallel rate-limiting scenarios."
    ];
    final randomPrompt = prompts[math.Random().nextInt(prompts.length)];
    final String existingText = _messageController.text;
    final String prefix = existingText.trim().isEmpty ? '' : '$existingText ';

    _dictationChars = randomPrompt.split('');
    _dictationCharIndex = 0;

    _dictationTimer?.cancel();
    _dictationTimer = Timer.periodic(const Duration(milliseconds: 35), (timer) {
      if (!_isRecording) {
        timer.cancel();
        return;
      }
      if (_dictationCharIndex < _dictationChars.length) {
        if (mounted) {
          setState(() {
            _messageController.text = prefix + _dictationChars.sublist(0, _dictationCharIndex + 1).join('');
          });
        }
        _dictationCharIndex++;
      } else {
        timer.cancel();
        if (mounted) {
          setState(() {
            _isRecording = false;
            _recordingController.stop();
            _recordingController.reset();
          });
        }
      }
    });
  }

  void _pickFile(FileType type, List<String>? allowedExtensions, IconData icon, Color color) async {
    try {
      final FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: type,
        allowedExtensions: allowedExtensions,
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        final platformFile = result.files.first;
        setState(() {
          _attachedFileName = platformFile.name;
          _attachedFileIcon = icon;
          _attachedFileColor = color;
          _attachedFileBytes = platformFile.bytes;
        });
      }
    } catch (e) {
      debugPrint('Error picking file: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pick file: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _openAttachmentPicker() {
    final isDark = _chatProvider.isDarkMode;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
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
              'Attach Files & Assets',
              style: GoogleFonts.inter(color: ShardColors.text(isDark), fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Ring 2.6 and Shard VL vision engines accept and process images, videos, or documents.',
              style: ShardTextStyles.bodySm(context).copyWith(color: ShardColors.textMuted(isDark)),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _buildAttachmentOption(
                  icon: Icons.image_rounded,
                  color: Colors.blueAccent,
                  label: 'Image',
                  onTap: () => _pickFile(FileType.image, null, Icons.image_rounded, Colors.blueAccent),
                ),
                const SizedBox(width: 12),
                _buildAttachmentOption(
                  icon: Icons.video_collection_rounded,
                  color: Colors.redAccent,
                  label: 'Video',
                  onTap: () => _pickFile(FileType.video, null, Icons.video_collection_rounded, Colors.redAccent),
                ),
                const SizedBox(width: 12),
                _buildAttachmentOption(
                  icon: Icons.description_rounded,
                  color: Colors.amber,
                  label: 'Document',
                  onTap: () => _pickFile(FileType.custom, ['pdf', 'doc', 'docx', 'txt', 'md'], Icons.description_rounded, Colors.amber),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) {
    final isDark = _chatProvider.isDarkMode;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 80,
          decoration: BoxDecoration(
            color: ShardColors.cardBackground(isDark),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: ShardColors.border(isDark)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 8),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  color: ShardColors.text(isDark),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _copyPromptToClipboard(String text) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    final isDark = _chatProvider.isDarkMode;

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
                Icon(Icons.check, color: ShardColors.accent(isDark), size: 16),
                const SizedBox(width: 8),
                Text(
                  'Prompt Copied',
                  style: ShardTextStyles.labelCaps(context).copyWith(
                    color: ShardColors.accent(isDark),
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

  Widget _buildExpandedSidebar(BuildContext context, {bool isDrawer = false}) {
    final isDark = _chatProvider.isDarkMode;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      width: 256,
      color: ShardColors.sidebarBackground(isDark),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: Clipped Shard Logo + Title + Collapse sidebar custom button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 48, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: ShardColors.accentPlus(isDark).withOpacity(0.3), width: 1.5),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/shard_logo.png',
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.auto_awesome_rounded,
                        color: ShardColors.accentPlus(isDark),
                        size: 18,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Shard',
                    style: GoogleFonts.inter(
                      color: ShardColors.text(isDark),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                if (!isDrawer) ...[
                  IconButton(
                    tooltip: 'Collapse sidebar',
                    icon: Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.rotationY(math.pi),
                      child: Image.asset(
                        'assets/images/open_sidebar.png',
                        width: 18,
                        height: 18,
                        color: ShardColors.textMuted(isDark),
                        errorBuilder: (context, error, stackTrace) => Icon(
                          Icons.chevron_left_rounded,
                          color: ShardColors.textMuted(isDark),
                          size: 20,
                        ),
                      ),
                    ),
                    onPressed: () => setState(() => _isSidebarCollapsed = true),
                  ),
                ],
              ],
            ),
          ),

          // New Chat Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: InkWell(
              onTap: () {
                _chatProvider.clearChat();
                if (isDrawer) Navigator.of(context).pop();
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 44,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1E1E22) : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: ShardColors.border(isDark)),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add, color: ShardColors.text(isDark), size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'New chat',
                      style: GoogleFonts.inter(
                        color: ShardColors.text(isDark),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Date-grouped dynamic history threads (clean ChatGPT style)
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildHistoryBucketSection('Today'),
                _buildHistoryBucketSection('Yesterday'),
                _buildHistoryBucketSection('3 days ago'),
                _buildHistoryBucketSection('7 days ago'),
                _buildHistoryBucketSection('Last 30 days'),
              ],
            ),
          ),

          // Divider before bottom options
          Divider(color: ShardColors.border(isDark), height: 1),

          // Bottom Navigation Options (exactly matching Figma)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Column(
              children: [
                // Mode selector styled in the bottom menu block
                _buildSidebarModeDropdown(context),
                const SizedBox(height: 4),
                // Light mode / Dark mode toggle
                _buildSidebarOption(
                  icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
                  label: isDark ? 'Light mode' : 'Dark mode',
                  onTap: () => _chatProvider.toggleTheme(),
                ),
                // My Account
                _buildSidebarOption(
                  icon: Icons.person_outline_rounded,
                  label: 'My account',
                  onTap: () {
                    if (isDrawer) Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => SettingsScreen(provider: _chatProvider),
                      ),
                    );
                  },
                ),
                // Updates & FAQ
                _buildSidebarOption(
                  icon: Icons.open_in_new_rounded,
                  label: 'Updates & FAQ',
                  onTap: () {},
                ),
                // Log out
                _buildSidebarOption(
                  icon: Icons.logout_rounded,
                  label: 'Log out',
                  onTap: () async {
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

  Widget _buildSidebarModeDropdown(BuildContext context) {
    final isDark = _chatProvider.isDarkMode;
    final activeMode = _chatProvider.activeMode;
    IconData modeIcon;
    if (activeMode == 'Jury') {
      modeIcon = Icons.gavel_rounded;
    } else if (activeMode == 'Council') {
      modeIcon = Icons.forum_rounded;
    } else if (activeMode == 'Workshop') {
      modeIcon = Icons.engineering_rounded;
    } else {
      modeIcon = Icons.support_agent_rounded;
    }

    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: activeMode,
          dropdownColor: ShardColors.sidebarBackground(isDark),
          icon: Icon(Icons.keyboard_arrow_up_rounded, color: ShardColors.textMuted(isDark), size: 16),
          isExpanded: true,
          style: GoogleFonts.inter(
            color: ShardColors.text(isDark),
            fontSize: 13.5,
            fontWeight: FontWeight.w400,
          ),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _chatProvider.setMode(newValue);
              });
              
              String desc = '';
              if (newValue == 'Jury') {
                desc = 'Jury: Send prompt to multiple models in parallel & compare.';
              } else if (newValue == 'Council') {
                desc = 'Council: Models debate each other over multiple rounds.';
              } else if (newValue == 'Workshop') {
                desc = 'Workshop: Chain model roles (writer, critic) sequentially.';
              } else if (newValue == 'Agent') {
                desc = 'Agent: AI takes real-world actions after user approval.';
              }
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(desc),
                  backgroundColor: ShardColors.accentPlus(isDark),
                  duration: const Duration(seconds: 3),
                ),
              );
            }
          },
          items: <String>['Jury', 'Council', 'Workshop', 'Agent']
              .map<DropdownMenuItem<String>>((String value) {
            IconData itemIcon;
            if (value == 'Jury') {
              itemIcon = Icons.gavel_rounded;
            } else if (value == 'Council') {
              itemIcon = Icons.forum_rounded;
            } else if (value == 'Workshop') {
              itemIcon = Icons.engineering_rounded;
            } else {
              itemIcon = Icons.support_agent_rounded;
            }
            return DropdownMenuItem<String>(
              value: value,
              child: Row(
                children: [
                  Icon(itemIcon, color: ShardColors.text(isDark), size: 18),
                  const SizedBox(width: 14),
                  Text(
                    value,
                    style: GoogleFonts.inter(
                      color: ShardColors.text(isDark),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  // Sidebar link rows
  Widget _buildSidebarOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final isDark = _chatProvider.isDarkMode;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              Icon(icon, color: ShardColors.text(isDark), size: 18),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    color: ShardColors.text(isDark),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // History date buckets
  Widget _buildHistoryBucketSection(String bucketName) {
    final bucketSessions = _chatProvider.getSessionsForBucket(bucketName);
    if (bucketSessions.isEmpty) return const SizedBox.shrink();

    final isDark = _chatProvider.isDarkMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 6, left: 6),
          child: Text(
            bucketName.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              color: ShardColors.textMuted(isDark).withOpacity(0.5),
              letterSpacing: 0.5,
            ),
          ),
        ),
        ...bucketSessions.map((session) {
          final isSel = _chatProvider.activeSessionId == session.id;
          return Padding(
            padding: const EdgeInsets.only(bottom: 2),
            child: GestureDetector(
              onSecondaryTapUp: (details) => _showConversationContextMenu(context, session, details.globalPosition),
              onLongPressStart: (details) => _showConversationContextMenu(context, session, details.globalPosition),
              child: InkWell(
                onTap: () {
                  _chatProvider.setActiveSession(session.id);
                  if (Navigator.canPop(context)) Navigator.of(context).pop();
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: isSel ? ShardColors.cardBackground(isDark) : Colors.transparent,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        color: isSel ? ShardColors.text(isDark) : ShardColors.textMuted(isDark),
                        size: 14,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          session.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isSel ? ShardColors.text(isDark) : ShardColors.text(isDark).withOpacity(0.8),
                            fontWeight: isSel ? FontWeight.w500 : FontWeight.normal,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ],
    );
  }

  void _showConversationContextMenu(BuildContext context, ChatSession session, Offset position) {
    final isDark = _chatProvider.isDarkMode;
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;

    showMenu(
      context: context,
      position: RelativeRect.fromRect(
        position & const Size(40, 40),
        Offset.zero & overlay.size,
      ),
      color: ShardColors.sidebarBackground(isDark),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: ShardColors.border(isDark)),
      ),
      items: [
        PopupMenuItem(
          value: 'rename',
          child: Row(
            children: [
              Icon(Icons.edit_outlined, color: ShardColors.text(isDark), size: 16),
              const SizedBox(width: 10),
              Text(
                'Rename Chat',
                style: GoogleFonts.inter(color: ShardColors.text(isDark), fontSize: 13),
              ),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 16),
              const SizedBox(width: 10),
              Text(
                'Delete Chat',
                style: GoogleFonts.inter(color: Colors.redAccent, fontSize: 13),
              ),
            ],
          ),
        ),
      ],
    ).then((value) {
      if (value == 'rename') {
        _promptRenameConversation(session);
      } else if (value == 'delete') {
        _chatProvider.deleteSession(session.id);
      }
    });
  }

  void _promptRenameConversation(ChatSession session) {
    final isDark = _chatProvider.isDarkMode;
    final controller = TextEditingController(text: session.title);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ShardColors.sidebarBackground(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: ShardColors.border(isDark)),
        ),
        title: Text(
          'Rename Conversation',
          style: GoogleFonts.inter(color: ShardColors.text(isDark), fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Container(
          height: 48,
          decoration: BoxDecoration(
            color: ShardColors.background(isDark),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ShardColors.border(isDark)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: TextField(
            controller: controller,
            autofocus: true,
            style: GoogleFonts.inter(color: ShardColors.text(isDark), fontSize: 14),
            decoration: const InputDecoration(border: InputBorder.none, hintText: 'New title'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('CANCEL', style: GoogleFonts.inter(color: ShardColors.textMuted(isDark))),
          ),
          TextButton(
            onPressed: () {
              final newTitle = controller.text.trim();
              if (newTitle.isNotEmpty) {
                _chatProvider.renameSession(session.id, newTitle);
              }
              Navigator.of(context).pop();
            },
            child: Text('RENAME', style: GoogleFonts.inter(color: ShardColors.accentPlus(isDark), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  // Collapsed Sidebar Ribbon ( ChatGPT style)
  Widget _buildCollapsedRail(BuildContext context) {
    final isDark = _chatProvider.isDarkMode;
    return Container(
      width: 44,
      color: ShardColors.sidebarBackground(isDark),
      child: Column(
        children: [
          const SizedBox(height: 48),
          IconButton(
            tooltip: 'Expand sidebar',
            icon: Image.asset(
              'assets/images/open_sidebar.png',
              width: 18,
              height: 18,
              color: ShardColors.textMuted(isDark),
              errorBuilder: (context, error, stackTrace) => Icon(
                Icons.chevron_right_rounded,
                color: ShardColors.textMuted(isDark),
                size: 20,
              ),
            ),
            onPressed: () => setState(() => _isSidebarCollapsed = false),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWide = screenWidth >= 800;
    final isDark = _chatProvider.isDarkMode;

    final Widget mainChatCanvas = Column(
      children: [
        // Message lists or figma ChatGPT columns
        Expanded(
          child: _chatProvider.messages.isEmpty
              ? _buildChatGPTLandingDashboard(screenWidth)
              : ListView.builder(
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.only(
                    left: 20.0,
                    right: 20.0,
                    top: 24.0,
                    bottom: 140.0,
                  ),
                  itemCount: _chatProvider.userPrompts.length,
                  itemBuilder: (context, index) {
                    final userPrompt = _chatProvider.userPrompts[index];
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildUserBubble(userPrompt),
                        const SizedBox(height: 12),
                        JuryResponseCard(
                          key: ValueKey(userPrompt.responseGroup),
                          promptText: userPrompt.content,
                          responseGroup: userPrompt.responseGroup,
                          provider: _chatProvider,
                        ),
                        const SizedBox(height: 28),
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
          // Sidebar
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            transitionBuilder: (child, animation) => SizeTransition(
              axis: Axis.horizontal,
              sizeFactor: animation,
              child: child,
            ),
            child: _isSidebarCollapsed
                ? _buildCollapsedRail(context)
                : _buildExpandedSidebar(context, isDrawer: false),
          ),
          Container(width: 1, color: ShardColors.border(isDark)),
          Expanded(
            child: Container(
              color: ShardColors.background(isDark),
              child: SafeArea(
                bottom: false,
                child: mainChatCanvas,
              ),
            ),
          ),
        ],
      );
    } else {
      scaffoldBody = Stack(
        children: [
          Container(
            color: ShardColors.background(isDark),
            child: SafeArea(
              bottom: false,
              child: mainChatCanvas,
            ),
          ),
          Positioned(
            top: 16,
            left: 16,
            child: InkWell(
              onTap: () => _scaffoldKey.currentState?.openDrawer(),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: ShardColors.sidebarBackground(isDark).withOpacity(0.85),
                  shape: BoxShape.circle,
                  border: Border.all(color: ShardColors.border(isDark)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.12),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Image.asset(
                  'assets/images/open_sidebar.png',
                  width: 18,
                  height: 18,
                  color: ShardColors.text(isDark),
                  errorBuilder: (context, error, stackTrace) => Icon(
                    Icons.menu,
                    color: ShardColors.text(isDark),
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: ShardColors.background(isDark),
      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: Colors.transparent,
              child: _buildExpandedSidebar(context, isDrawer: true),
            ),
      body: scaffoldBody,

      // Floating Input Box Capsule (exactly matching ChatGPT Figma)
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: Padding(
        padding: EdgeInsets.only(
          left: isWide ? (_isSidebarCollapsed ? 64.0 : 272.0) : 16.0,
          right: 16.0,
          bottom: 24.0,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: ShardColors.inputBackground(isDark),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: ShardColors.border(isDark)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_attachedFileName != null) ...[
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: ShardColors.cardBackground(isDark),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: ShardColors.border(isDark)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_attachedFileIcon, color: _attachedFileColor, size: 14),
                          const SizedBox(width: 8),
                          Text(
                            _attachedFileName!,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: ShardColors.text(isDark),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                _attachedFileName = null;
                                _attachedFileIcon = null;
                                _attachedFileColor = null;
                                _attachedFileBytes = null;
                              });
                            },
                            child: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              // Visualizer feedback row when voice typing is active
              if (_isRecording) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'WHISPER AI TRANSCRIBING...',
                        style: GoogleFonts.inter(
                          color: ShardColors.accentPlus(isDark),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const Spacer(),
                      // Pulsing waveform micro anim
                      AnimatedBuilder(
                        animation: _recordingController,
                        builder: (context, child) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(4, (index) {
                              final double pulse = math.sin(_recordingController.value * 2 * math.pi + (index * 0.7));
                              final double height = 6 + 10 * pulse.abs();
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                                width: 2.0,
                                height: height,
                                decoration: BoxDecoration(
                                  color: ShardColors.accentPlus(isDark),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              );
                            }),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                Divider(color: ShardColors.border(isDark).withOpacity(0.3), height: 1),
                const SizedBox(height: 8),
              ],

              // TextField (ALWAYS visible so they can watch real-time transcribing!)
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: GoogleFonts.inter(fontSize: 15, color: ShardColors.text(isDark)),
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      decoration: InputDecoration(
                        hintText: _isRecording ? 'Listening via Whisper-AI...' : 'Type message...',
                        hintStyle: GoogleFonts.inter(
                          color: ShardColors.textMuted(isDark).withOpacity(0.5),
                          fontSize: 15,
                        ),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      onSubmitted: (_) => _submitMessage(),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              
              // Capsule Bottom tools
              Row(
                children: [
                  // Mic toggle
                  GestureDetector(
                    onTap: _toggleMic,
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _isRecording
                            ? ShardColors.accent(isDark).withOpacity(0.15)
                            : ShardColors.text(isDark).withOpacity(0.05),
                      ),
                      child: Icon(
                        _isRecording ? Icons.mic_rounded : Icons.mic_none_rounded,
                        color: _isRecording ? ShardColors.accent(isDark) : ShardColors.textMuted(isDark),
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Attachment Clip icon
                  IconButton(
                    icon: Icon(Icons.attachment_rounded, color: ShardColors.textMuted(isDark), size: 18),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: _openAttachmentPicker,
                  ),
                  const SizedBox(width: 14),
                  // Selected Models badge
                  InkWell(
                    onTap: _openModelSelector,
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF40414F) : const Color(0xFFF7F7F8),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: ShardColors.border(isDark)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome, size: 10, color: ShardColors.accentPlus(isDark)),
                          const SizedBox(width: 4),
                          Text(
                            '${_chatProvider.selectedModels.first.name} + ${_chatProvider.selectedModelIds.length - 1} more',
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              fontWeight: FontWeight.bold,
                              color: ShardColors.text(isDark),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  
                  // Dynamic Send / Stop Generation Button
                  InkWell(
                    onTap: _chatProvider.isGenerating ? _chatProvider.stopGeneration : _submitMessage,
                    borderRadius: BorderRadius.circular(8),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _chatProvider.isGenerating ? Colors.redAccent.withOpacity(0.12) : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: _chatProvider.isGenerating ? Border.all(color: Colors.redAccent.withOpacity(0.3)) : null,
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        _chatProvider.isGenerating ? Icons.stop_rounded : Icons.send_rounded,
                        color: _chatProvider.isGenerating ? Colors.redAccent : ShardColors.text(isDark).withOpacity(0.7),
                        size: _chatProvider.isGenerating ? 16 : 18,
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

  // Figma ChatGPT Center Landing Dashboard structure
  Widget _buildChatGPTLandingDashboard(double screenWidth) {
    final isDark = _chatProvider.isDarkMode;
    final bool isWide = screenWidth >= 800;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(height: 20),

          // Brand Logo: BuildHub Circular Geometric Logo with Plus Badge (Figma Matching)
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
                      size: 24,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'Shard',
                style: GoogleFonts.inter(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: ShardColors.text(isDark),
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: ShardColors.accentPlus(isDark),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  'JURY',
                  style: GoogleFonts.inter(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),

          // 3-Column layout: Examples, Capabilities, Limitations
          isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildPRDColumn(
                        icon: Icons.wb_sunny_outlined,
                        title: 'Examples',
                        items: _examples,
                        isClickable: true,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: _buildPRDColumn(
                        icon: Icons.electric_bolt_outlined,
                        title: 'Capabilities',
                        items: _capabilities,
                        isClickable: false,
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: _buildPRDColumn(
                        icon: Icons.warning_amber_rounded,
                        title: 'Limitations',
                        items: _limitations,
                        isClickable: false,
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _buildPRDColumn(
                      icon: Icons.wb_sunny_outlined,
                      title: 'Examples',
                      items: _examples,
                      isClickable: true,
                    ),
                    const SizedBox(height: 24),
                    _buildPRDColumn(
                      icon: Icons.electric_bolt_outlined,
                      title: 'Capabilities',
                      items: _capabilities,
                      isClickable: false,
                    ),
                    const SizedBox(height: 24),
                    _buildPRDColumn(
                      icon: Icons.warning_amber_rounded,
                      title: 'Limitations',
                      items: _limitations,
                      isClickable: false,
                    ),
                  ],
                ),
          const SizedBox(height: 120),
        ],
      ),
    );
  }

  // Helper widget to compile figma columns
  Widget _buildPRDColumn({
    required IconData icon,
    required String title,
    required List<String> items,
    required bool isClickable,
  }) {
    final isDark = _chatProvider.isDarkMode;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: ShardColors.text(isDark), size: 24),
        const SizedBox(height: 10),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: ShardColors.text(isDark),
          ),
        ),
        const SizedBox(height: 20),
        ...items.map((text) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: isClickable
                  ? () {
                      // Remove surrounding quotes for typing
                      String cleanText = text;
                      if (text.startsWith('"') && text.endsWith('"')) {
                        cleanText = text.substring(1, text.length - 1);
                      }
                      setState(() {
                        _messageController.text = cleanText;
                      });
                      HapticFeedback.lightImpact();
                    }
                  : null,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: ShardColors.cardBackground(isDark),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: ShardColors.text(isDark),
                    height: 1.35,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ],
    );
  }

  // User chat bubble
  Widget _buildUserBubble(ChatMessage message) {
    final isDark = _chatProvider.isDarkMode;
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onLongPress: () => _copyPromptToClipboard(message.content),
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.76,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF40414F) : const Color(0xFFF7F7F8),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ShardColors.border(isDark)),
              ),
              child: SelectableText(
                message.content,
                style: GoogleFonts.inter(fontSize: 14.5, color: ShardColors.text(isDark), height: 1.45),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'YOU',
            style: ShardTextStyles.labelCaps(context).copyWith(
              fontSize: 8,
              color: ShardColors.accentPlus(isDark),
            ),
          ),
        ],
      ),
    );
  }

  // Recording waveform pulsing
  Widget _buildRecordingFeedbackWaveform() {
    final isDark = _chatProvider.isDarkMode;
    return Container(
      height: 48,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: Colors.redAccent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                'LISTENING... TAP MIC TO STOP',
                style: GoogleFonts.inter(
                  color: ShardColors.accentPlus(isDark),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          AnimatedBuilder(
            animation: _recordingController,
            builder: (context, child) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(5, (index) {
                  final double pulse = math.sin(_recordingController.value * 2 * math.pi + (index * 0.7));
                  final double height = 8 + 14 * pulse.abs();
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2.0),
                    width: 2.5,
                    height: height,
                    decoration: BoxDecoration(
                      color: ShardColors.accentPlus(isDark),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  );
                }),
              );
            },
          ),
          GestureDetector(
            onTap: _toggleMic,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: ShardColors.accentPlus(isDark).withOpacity(0.15),
                border: Border.all(color: ShardColors.accentPlus(isDark).withOpacity(0.3)),
              ),
              child: Icon(Icons.stop_rounded, color: ShardColors.accentPlus(isDark), size: 14),
            ),
          ),
        ],
      ),
    );
  }
}
