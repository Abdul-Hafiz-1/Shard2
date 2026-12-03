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
import '../widgets/jury_response_card.dart';
import '../widgets/model_multi_selector.dart';
import 'settings_screen.dart';
import 'splash_screen.dart';
import 'updates_faq_screen.dart';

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

  // Speech & dictation state
  bool _isRecording = false;
  late AnimationController _recordingController;
  final SpeechToText _speechToText = SpeechToText();
  bool _speechEnabled = false;

  int _recordingDuration = 0;
  Timer? _recordingTimer;
  Timer? _dictationTimer;
  String _preRecordingText = '';
  int _dictationCharIndex = 0;
  List<String> _dictationChars = [];
  final List<String> _dictationSuggestions = [
    'Analyze rate-limit 429 and 403 API interceptors',
    'Draft parallel Jury response comparing Claude and Gemini',
    'Build a sequential Workshop agent state machine',
    'Create a glassmorphism theme using HSL custom styling',
  ];

  // Sidebar collapse state
  bool _isSidebarCollapsed = false;

  // Attachment state variables
  String? _attachedFileName;
  IconData? _attachedFileIcon;
  Color? _attachedFileColor;
  Uint8List? _attachedFileBytes;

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
    _recordingTimer?.cancel();
    _dictationTimer?.cancel();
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
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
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

    _chatProvider.sendMessage(
      finalPrompt,
      fileBytes: bytesToSend,
      fileName: nameToSend,
    );
  }

  void _showApiKeyWarningSheet(BuildContext context, String pendingText) {
    final isDark = _chatProvider.isDarkMode;
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: 460,
            padding: const EdgeInsets.all(24.0),
            decoration: BoxDecoration(
              color: ShardColors.layer01(isDark),
              borderRadius: BorderRadius.circular(ShardDimensions.r12),
              border: Border.all(color: ShardColors.borderBase(isDark)),
              boxShadow: ShardShadows.floating(isDark),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: ShardColors.accentPlus(isDark).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                      ),
                      child: Icon(
                        Icons.key_rounded,
                        color: ShardColors.accentPlus(isDark),
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'OpenRouter API Key Required',
                      style: GoogleFonts.inter(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: ShardColors.text(isDark),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'To query live LLM engines (Gemini, Claude, GPT-4o, DeepSeek), provide your OpenRouter key. Keys remain local to your device.',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    height: 1.45,
                    color: ShardColors.textMuted(isDark),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  height: 38,
                  decoration: BoxDecoration(
                    color: ShardColors.layer02(isDark),
                    borderRadius: BorderRadius.circular(ShardDimensions.r6),
                    border: Border.all(color: ShardColors.borderSubtle(isDark)),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TextField(
                    controller: controller,
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 12,
                      color: ShardColors.text(isDark),
                    ),
                    obscureText: true,
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      hintText: 'sk-or-v1-...',
                      hintStyle: GoogleFonts.ibmPlexMono(
                        fontSize: 12,
                        color: ShardColors.textMuted(isDark),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () {
                          Navigator.of(context).pop();
                          _messageController.clear();
                          _chatProvider.sendMessage(pendingText);
                        },
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        child: Container(
                          height: 34,
                          decoration: BoxDecoration(
                            color: ShardColors.layer02(isDark),
                            borderRadius: BorderRadius.circular(
                              ShardDimensions.r6,
                            ),
                            border: Border.all(
                              color: ShardColors.borderSubtle(isDark),
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Use Simulation',
                            style: GoogleFonts.inter(
                              color: ShardColors.text(isDark),
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final key = controller.text.trim();
                          if (key.isNotEmpty) {
                            await _chatProvider.setApiKey(key);
                            if (context.mounted) {
                              Navigator.of(context).pop();
                              _messageController.clear();
                              _chatProvider.sendMessage(pendingText);
                            }
                          }
                        },
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        child: Container(
                          height: 34,
                          decoration: BoxDecoration(
                            color: isDark
                                ? ShardColors.grey50
                                : ShardColors.grey1200,
                            borderRadius: BorderRadius.circular(
                              ShardDimensions.r6,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            'Activate Live Key',
                            style: GoogleFonts.inter(
                              color: isDark
                                  ? ShardColors.grey1200
                                  : ShardColors.grey50,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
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
      ),
    );
  }

  void _openModelSelector() {
    final double screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth >= 700) {
      showDialog(
        context: context,
        builder: (context) => ModelMultiSelector(provider: _chatProvider),
      );
    } else {
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (context) => ModelMultiSelector(provider: _chatProvider),
      );
    }
  }

  void _toggleMic() async {
    HapticFeedback.mediumImpact();
    if (_isRecording) {
      _stopRecording(cancel: false);
    } else {
      _preRecordingText = _messageController.text;
      _recordingDuration = 0;
      _dictationCharIndex = 0;

      setState(() {
        _isRecording = true;
      });
      _recordingController.repeat(reverse: true);

      _recordingTimer?.cancel();
      _recordingTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted && _isRecording) {
          setState(() {
            _recordingDuration++;
          });
        } else {
          timer.cancel();
        }
      });

      if (_speechEnabled) {
        final String existingText = _messageController.text;
        await _speechToText.listen(
          onResult: (result) {
            if (mounted) {
              setState(() {
                if (existingText.trim().isEmpty) {
                  _messageController.text = result.recognizedWords;
                } else {
                  _messageController.text =
                      '$existingText ${result.recognizedWords}';
                }
              });
            }
          },
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
        );
      } else {
        Future.delayed(const Duration(milliseconds: 400), () {
          if (mounted && _isRecording && _dictationCharIndex == 0) {
            final randomPrompt =
                _dictationSuggestions[math.Random().nextInt(
                  _dictationSuggestions.length,
                )];
            _startSimulatedDictation(randomPrompt);
          }
        });
      }
    }
  }

  void _stopRecording({required bool cancel}) async {
    _recordingTimer?.cancel();
    _dictationTimer?.cancel();
    if (_speechEnabled) {
      await _speechToText.stop();
    }
    _recordingController.stop();
    _recordingController.reset();

    if (mounted) {
      setState(() {
        _isRecording = false;
        if (cancel) {
          _messageController.text = _preRecordingText;
        }
      });
    }
    HapticFeedback.mediumImpact();
  }

  void _startSimulatedDictation(String targetText) {
    final String existingText = _messageController.text;
    final String prefix = existingText.trim().isEmpty ? '' : '$existingText ';

    _dictationChars = targetText.split('');
    _dictationCharIndex = 0;

    _dictationTimer?.cancel();
    _dictationTimer = Timer.periodic(const Duration(milliseconds: 35), (timer) {
      if (!mounted || !_isRecording) {
        timer.cancel();
        return;
      }
      if (_dictationCharIndex < _dictationChars.length) {
        _dictationCharIndex++;
        final currentSnippet = _dictationChars
            .sublist(0, _dictationCharIndex)
            .join('');
        setState(() {
          _messageController.text = '$prefix$currentSnippet';
        });
      } else {
        timer.cancel();
        _stopRecording(cancel: false);
      }
    });
  }

  Future<void> _pickFile(
    FileType type,
    List<String>? allowedExtensions,
    IconData icon,
    Color color,
  ) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: type,
        allowedExtensions: allowedExtensions,
        withData: true,
      );
      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        setState(() {
          _attachedFileName = file.name;
          _attachedFileIcon = icon;
          _attachedFileColor = color;
          _attachedFileBytes = file.bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error picking file: $e'),
            backgroundColor: ShardColors.errorContainer,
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
          color: ShardColors.layer01(isDark),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(ShardDimensions.r12),
          ),
          border: Border.all(color: ShardColors.borderBase(isDark)),
        ),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: ShardColors.textMuted(isDark).withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Attach Files & Documents',
              style: GoogleFonts.inter(
                color: ShardColors.text(isDark),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Upload image, video, or context documents for multimodal analysis.',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: ShardColors.textMuted(isDark),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _buildAttachmentOption(
                  icon: Icons.image_outlined,
                  color: const Color(0xFF60A5FA),
                  label: 'Image',
                  onTap: () => _pickFile(
                    FileType.image,
                    null,
                    Icons.image_outlined,
                    const Color(0xFF60A5FA),
                  ),
                ),
                const SizedBox(width: 8),
                _buildAttachmentOption(
                  icon: Icons.videocam_outlined,
                  color: const Color(0xFFF87171),
                  label: 'Video',
                  onTap: () => _pickFile(
                    FileType.video,
                    null,
                    Icons.videocam_outlined,
                    const Color(0xFFF87171),
                  ),
                ),
                const SizedBox(width: 8),
                _buildAttachmentOption(
                  icon: Icons.description_outlined,
                  color: const Color(0xFFFBBF24),
                  label: 'Document',
                  onTap: () => _pickFile(
                    FileType.custom,
                    ['pdf', 'doc', 'docx', 'txt', 'md'],
                    Icons.description_outlined,
                    const Color(0xFFFBBF24),
                  ),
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
        borderRadius: BorderRadius.circular(ShardDimensions.r6),
        child: Container(
          height: 64,
          decoration: BoxDecoration(
            color: ShardColors.layer02(isDark),
            borderRadius: BorderRadius.circular(ShardDimensions.r6),
            border: Border.all(color: ShardColors.borderSubtle(isDark)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: 6),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: ShardColors.text(isDark),
                  fontWeight: FontWeight.w500,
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Prompt copied to clipboard',
          style: GoogleFonts.inter(fontSize: 12),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ShardColors.layer02(_chatProvider.isDarkMode),
      ),
    );
  }

  // The sidebar is intentionally quiet: it supports navigation without
  // competing with the conversation in the main column.
  Widget _buildExpandedSidebar(BuildContext context, {bool isDrawer = false}) {
    final isDark = _chatProvider.isDarkMode;
    return Container(
      width: ShardDimensions.sidebarWidth,
      decoration: BoxDecoration(
        color: ShardColors.sidebarBackground(isDark),
        border: Border(
          right: BorderSide(
            color: ShardColors.borderSubtle(isDark),
            width: 1.0,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: New Session Pill + Sidebar Collapse Button (OpenCode Desktop style)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () {
                      _chatProvider.clearChat();
                      if (isDrawer) Navigator.of(context).pop();
                    },
                    hoverColor: isDark
                        ? const Color(0xFF1F1F1F)
                        : ShardColors.layer02(isDark),
                    borderRadius: BorderRadius.circular(ShardDimensions.r6),
                    child: Container(
                      height: 32,
                      decoration: BoxDecoration(
                        color: ShardColors.layer01(isDark),
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        border: Border.all(
                          color: ShardColors.borderSubtle(isDark),
                          width: 1.0,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          Icon(
                            Icons.add_rounded,
                            color: ShardColors.text(isDark),
                            size: 15,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'New chat',
                              style: GoogleFonts.inter(
                                color: ShardColors.text(isDark),
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF161616)
                                  : ShardColors.layer02(isDark),
                              borderRadius: BorderRadius.circular(
                                ShardDimensions.r4,
                              ),
                              border: Border.all(
                                color: ShardColors.borderSubtle(isDark),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              'Ctrl+N',
                              style: GoogleFonts.ibmPlexMono(
                                color: ShardColors.textMuted(isDark),
                                fontSize: 9,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (!isDrawer) ...[
                  const SizedBox(width: 6),
                  Tooltip(
                    message: 'Collapse sidebar',
                    child: InkWell(
                      onTap: () => setState(() => _isSidebarCollapsed = true),
                      hoverColor: isDark
                          ? const Color(0xFF1F1F1F)
                          : ShardColors.layer02(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r6),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: ShardColors.layer01(isDark),
                          borderRadius: BorderRadius.circular(
                            ShardDimensions.r6,
                          ),
                          border: Border.all(
                            color: ShardColors.borderSubtle(isDark),
                            width: 1.0,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.view_sidebar_outlined,
                          size: 15,
                          color: ShardColors.textMuted(isDark),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 6),

          // Date-grouped dynamic session threads
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildHistoryBucketSection('TODAY'),
                _buildHistoryBucketSection('YESTERDAY'),
                _buildHistoryBucketSection('PREVIOUS 7 DAYS'),
                _buildHistoryBucketSection('LAST 30 DAYS'),
              ],
            ),
          ),

          Divider(color: ShardColors.borderSubtle(isDark), height: 1),

          // Bottom Navigation Options
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 12),
            child: Column(
              children: [
                _buildSidebarModeDropdown(context),
                const SizedBox(height: 4),
                _buildSidebarOption(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  onTap: () {
                    if (isDrawer) Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            SettingsScreen(provider: _chatProvider),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 2),
                _buildSidebarOption(
                  icon: Icons.help_outline_rounded,
                  label: 'Updates & FAQ',
                  onTap: () {
                    if (isDrawer) Navigator.of(context).pop();
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) =>
                            UpdatesFaqScreen(provider: _chatProvider),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 2),
                _buildSidebarOption(
                  icon: isDark
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  label: isDark ? 'Light mode' : 'Dark mode',
                  onTap: () => _chatProvider.toggleTheme(),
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

    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141414) : ShardColors.layer02(isDark),
        borderRadius: BorderRadius.circular(ShardDimensions.r6),
        border: Border.all(color: ShardColors.borderSubtle(isDark), width: 0.8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: activeMode,
          dropdownColor: ShardColors.layer01(isDark),
          icon: Icon(
            Icons.unfold_more_rounded,
            color: ShardColors.textMuted(isDark),
            size: 14,
          ),
          isExpanded: true,
          style: GoogleFonts.inter(
            color: ShardColors.text(isDark),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _chatProvider.setMode(newValue);
              });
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
                      Icon(
                        itemIcon,
                        color: ShardColors.accentPlus(isDark),
                        size: 14,
                      ),
                      const SizedBox(width: 8),
                      Text(value),
                    ],
                  ),
                );
              })
              .toList(),
        ),
      ),
    );
  }

  Widget _buildSidebarOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final isDark = _chatProvider.isDarkMode;
    return InkWell(
      onTap: onTap,
      hoverColor: isDark
          ? const Color(0xFF1F1F1F)
          : ShardColors.layer02(isDark),
      borderRadius: BorderRadius.circular(ShardDimensions.r6),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(icon, color: ShardColors.textMuted(isDark), size: 15),
            const SizedBox(width: 9),
            Text(
              label,
              style: GoogleFonts.inter(
                color: ShardColors.text(isDark),
                fontSize: 12.5,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryBucketSection(String headerLabel) {
    final isDark = _chatProvider.isDarkMode;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final sessions = _chatProvider.sessions.where((s) {
      final sessionDay = DateTime(
        s.updatedAt.year,
        s.updatedAt.month,
        s.updatedAt.day,
      );
      final diffDays = today.difference(sessionDay).inDays;
      if (headerLabel == 'TODAY') return diffDays <= 0;
      if (headerLabel == 'YESTERDAY') return diffDays == 1;
      if (headerLabel == 'PREVIOUS 7 DAYS')
        return diffDays > 1 && diffDays <= 7;
      if (headerLabel == 'LAST 30 DAYS') return diffDays > 7 && diffDays <= 30;
      return false;
    }).toList();

    if (sessions.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 8, top: 14, bottom: 4),
          child: Text(
            headerLabel,
            style: GoogleFonts.ibmPlexMono(
              color: isDark
                  ? const Color(0xFFAEAEAE)
                  : ShardColors.textMuted(isDark),
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.6,
            ),
          ),
        ),
        ...sessions.map((s) => _buildSessionRow(s)),
      ],
    );
  }

  Widget _buildSessionRow(ChatSession session) {
    final isDark = _chatProvider.isDarkMode;
    final isCurrent = session.id == _chatProvider.activeSessionId;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: InkWell(
        onTap: () {
          _chatProvider.setActiveSession(session.id);
        },
        hoverColor: isDark
            ? const Color(0xFF1F1F1F)
            : ShardColors.layer02(isDark),
        borderRadius: BorderRadius.circular(ShardDimensions.r6),
        child: Container(
          height: ShardDimensions.sessionRowHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: isCurrent
                ? (isDark
                      ? const Color(0xFF242424)
                      : ShardColors.layer01(isDark))
                : Colors.transparent,
            borderRadius: BorderRadius.circular(ShardDimensions.r6),
          ),
          child: Row(
            children: [
              if (isCurrent) ...[
                Container(
                  width: 2.5,
                  height: 14,
                  decoration: BoxDecoration(
                    color: ShardColors.accentPlus(isDark),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: Text(
                  session.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: isCurrent
                        ? ShardColors.text(isDark)
                        : ShardColors.textMuted(isDark),
                    fontSize: 13,
                    fontWeight: isCurrent ? FontWeight.w500 : FontWeight.w400,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Session options',
                icon: Icon(
                  Icons.more_horiz_rounded,
                  color: ShardColors.textMuted(isDark),
                  size: 14,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                color: ShardColors.layer01(isDark),
                elevation: 4,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(ShardDimensions.r6),
                  side: BorderSide(color: ShardColors.borderSubtle(isDark)),
                ),
                onSelected: (val) {
                  if (val == 'rename') {
                    _showRenameDialog(session);
                  } else if (val == 'delete') {
                    _chatProvider.deleteSession(session.id);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'rename',
                    height: 32,
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit_outlined,
                          size: 14,
                          color: ShardColors.text(isDark),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Rename',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: ShardColors.text(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    height: 32,
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete_outline_rounded,
                          size: 14,
                          color: Color(0xFFEF4444),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Delete',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                      ],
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

  void _showRenameDialog(ChatSession session) {
    final isDark = _chatProvider.isDarkMode;
    final controller = TextEditingController(text: session.title);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: ShardColors.layer01(isDark),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShardDimensions.r10),
          side: BorderSide(color: ShardColors.borderBase(isDark)),
        ),
        title: Text(
          'Rename Session',
          style: GoogleFonts.inter(
            color: ShardColors.text(isDark),
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Container(
          height: 38,
          decoration: BoxDecoration(
            color: ShardColors.layer02(isDark),
            borderRadius: BorderRadius.circular(ShardDimensions.r6),
            border: Border.all(color: ShardColors.borderSubtle(isDark)),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: TextField(
            controller: controller,
            autofocus: true,
            style: GoogleFonts.inter(
              color: ShardColors.text(isDark),
              fontSize: 13,
            ),
            decoration: const InputDecoration(
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.symmetric(vertical: 10),
            ),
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
              final newTitle = controller.text.trim();
              if (newTitle.isNotEmpty) {
                _chatProvider.renameSession(session.id, newTitle);
              }
              Navigator.of(context).pop();
            },
            child: Text(
              'Save',
              style: GoogleFonts.inter(
                color: ShardColors.accentPlus(isDark),
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Collapsed Sidebar Ribbon
  Widget _buildCollapsedRail(BuildContext context) {
    final isDark = _chatProvider.isDarkMode;
    return Container(
      width: 44,
      decoration: BoxDecoration(
        color: ShardColors.sidebarBackground(isDark),
        border: Border(
          right: BorderSide(
            color: ShardColors.borderSubtle(isDark),
            width: 1.0,
          ),
        ),
      ),
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        children: [
          IconButton(
            tooltip: 'Expand sidebar',
            iconSize: 18,
            icon: Icon(
              Icons.keyboard_double_arrow_right_rounded,
              color: ShardColors.textMuted(isDark),
            ),
            onPressed: () => setState(() => _isSidebarCollapsed = false),
          ),
          const SizedBox(height: 8),
          IconButton(
            tooltip: 'New session (Ctrl+N)',
            iconSize: 16,
            icon: Icon(Icons.add_rounded, color: ShardColors.text(isDark)),
            onPressed: () => _chatProvider.clearChat(),
          ),
        ],
      ),
    );
  }

  // --- Main Workspace ---
  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isWide = screenWidth >= 800;
    final isDark = _chatProvider.isDarkMode;

    final Widget timelineContent = _chatProvider.messages.isEmpty
        ? _buildWelcomeEmptyState(screenWidth)
        : ListView.builder(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(
              left: 20.0,
              right: 20.0,
              top: 24.0,
              bottom: 16.0,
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
                  const SizedBox(height: 24),
                ],
              );
            },
          );

    // One uninterrupted canvas: messages and composer share the same reading column.
    final Widget sessionPanel = Container(
      decoration: BoxDecoration(
        color: ShardColors.background(isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Scrollable Timeline Canvas
            Expanded(
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: ShardDimensions.maxSessionWidth,
                  ),
                  child: timelineContent,
                ),
              ),
            ),

            // Pinned composer: the next action stays in reach at all times.
            Padding(
              padding: const EdgeInsets.fromLTRB(16.0, 8.0, 16.0, 14.0),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: ShardDimensions.maxSessionWidth,
                  ),
                  child: _buildFloatingDock(isDark),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    Widget scaffoldBody;
    if (isWide) {
      scaffoldBody = Container(
        color: ShardColors.background(isDark),
        child: Row(
          children: [
            // Sidebar
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: _isSidebarCollapsed
                  ? _buildCollapsedRail(context)
                  : _buildExpandedSidebar(context, isDrawer: false),
            ),
            Expanded(
              child: sessionPanel,
            ),
          ],
        ),
      );
    } else {
      scaffoldBody = Container(
        color: ShardColors.chassis(isDark),
        child: Stack(
          children: [
            sessionPanel,
            Positioned(
              top: 14,
              left: 14,
              child: InkWell(
                onTap: () => _scaffoldKey.currentState?.openDrawer(),
                borderRadius: BorderRadius.circular(ShardDimensions.r6),
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: ShardColors.layer01(isDark),
                    borderRadius: BorderRadius.circular(ShardDimensions.r6),
                    border: Border.all(color: ShardColors.borderSubtle(isDark)),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.menu_rounded,
                    color: ShardColors.text(isDark),
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final Widget bodyWithShortcuts = CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () {
          _chatProvider.clearChat();
        },
      },
      child: Focus(autofocus: true, child: scaffoldBody),
    );

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: ShardColors.chassis(isDark),
      drawer: isWide
          ? null
          : Drawer(
              backgroundColor: Colors.transparent,
              child: _buildExpandedSidebar(context, isDrawer: true),
            ),
      body: bodyWithShortcuts,
    );
  }

  // --- Conversation composer ---
  Widget _buildFloatingDock(bool isDark) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Stop Generation Pill
        if (_chatProvider.isGenerating) ...[
          InkWell(
            onTap: _chatProvider.stopGeneration,
            borderRadius: BorderRadius.circular(ShardDimensions.r6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF242424)
                    : ShardColors.layer01(isDark),
                borderRadius: BorderRadius.circular(ShardDimensions.r6),
                border: Border.all(
                  color: const Color(0xFFEF4444).withOpacity(0.5),
                ),
                boxShadow: ShardShadows.floating(isDark),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFEF4444),
                      shape: BoxShape.rectangle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Stop Generating',
                    style: GoogleFonts.inter(
                      color: ShardColors.text(isDark),
                      fontWeight: FontWeight.w500,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],

        // The Dock Container
        Container(
          decoration: BoxDecoration(
            color: ShardColors.layer02(isDark),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: ShardColors.borderSubtle(isDark),
              width: 1.0,
            ),
            boxShadow: isDark ? null : ShardShadows.raised(isDark),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Stack(
              children: [
                // Subtle top hairline highlight
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 1,
                  child: Container(
                    color: isDark
                        ? const Color(0x1AFFFFFF)
                        : const Color(0x10000000),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Attached File Chip
                      if (_attachedFileName != null) ...[
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2E2E2E)
                                    : ShardColors.layer02(isDark),
                                borderRadius: BorderRadius.circular(
                                  ShardDimensions.r4,
                                ),
                                border: Border.all(
                                  color: ShardColors.borderSubtle(isDark),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    _attachedFileIcon,
                                    color: _attachedFileColor,
                                    size: 13,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _attachedFileName!,
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      color: ShardColors.text(isDark),
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _attachedFileName = null;
                                        _attachedFileIcon = null;
                                        _attachedFileColor = null;
                                        _attachedFileBytes = null;
                                      });
                                    },
                                    child: const Icon(
                                      Icons.close_rounded,
                                      color: Color(0xFFEF4444),
                                      size: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],

                      // Voice Dictation Deck with live waveform
                      if (_isRecording) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF2E2E2E)
                                : ShardColors.layer02(isDark),
                            borderRadius: BorderRadius.circular(
                              ShardDimensions.r6,
                            ),
                            border: Border.all(
                              color: ShardColors.borderSubtle(isDark),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFEF4444),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'REC',
                                style: GoogleFonts.ibmPlexMono(
                                  color: const Color(0xFFEF4444),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                '${_recordingDuration ~/ 60}:${(_recordingDuration % 60).toString().padLeft(2, '0')}',
                                style: GoogleFonts.ibmPlexMono(
                                  color: ShardColors.text(isDark),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF3A3A3A)
                                      : ShardColors.layer03(isDark),
                                  borderRadius: BorderRadius.circular(
                                    ShardDimensions.r4,
                                  ),
                                ),
                                child: Text(
                                  'WHISPER V3',
                                  style: GoogleFonts.ibmPlexMono(
                                    color: ShardColors.textMuted(isDark),
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              AnimatedBuilder(
                                animation: _recordingController,
                                builder: (context, child) {
                                  return Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(8, (index) {
                                      final double pulse = math.sin(
                                        _recordingController.value *
                                                2 *
                                                math.pi +
                                            (index * 0.5),
                                      );
                                      final double height =
                                          3 + 10 * pulse.abs();
                                      return Container(
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 1.0,
                                        ),
                                        width: 2.0,
                                        height: height,
                                        decoration: BoxDecoration(
                                          color: ShardColors.accentPlus(isDark),
                                          borderRadius: BorderRadius.circular(
                                            2,
                                          ),
                                        ),
                                      );
                                    }),
                                  );
                                },
                              ),
                              const SizedBox(width: 12),
                              Tooltip(
                                message: 'Cancel',
                                child: InkWell(
                                  onTap: () => _stopRecording(cancel: true),
                                  borderRadius: BorderRadius.circular(
                                    ShardDimensions.r4,
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.all(3),
                                    child: Icon(
                                      Icons.close_rounded,
                                      color: Color(0xFFEF4444),
                                      size: 14,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Tooltip(
                                message: 'Done',
                                child: InkWell(
                                  onTap: () => _stopRecording(cancel: false),
                                  borderRadius: BorderRadius.circular(
                                    ShardDimensions.r4,
                                  ),
                                  child: const Padding(
                                    padding: EdgeInsets.all(3),
                                    child: Icon(
                                      Icons.check_rounded,
                                      color: Color(0xFF10B981),
                                      size: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Multi-line Prompt Text Area with Enter to Submit
                      CallbackShortcuts(
                        bindings: {
                          const SingleActivator(LogicalKeyboardKey.enter): () {
                            if (!HardwareKeyboard.instance.isShiftPressed) {
                              _submitMessage();
                            }
                          },
                          const SingleActivator(
                            LogicalKeyboardKey.enter,
                            control: true,
                          ): () {
                            _submitMessage();
                          },
                        },
                        child: TextField(
                          controller: _messageController,
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            height: 1.45,
                            color: ShardColors.text(isDark),
                          ),
                          maxLines: 5,
                          minLines: 1,
                          keyboardType: TextInputType.multiline,
                          decoration: InputDecoration(
                            hintText: _isRecording
                                ? 'Listening via Whisper...'
                                : 'Message Shard...',
                            hintStyle: GoogleFonts.inter(
                              color: ShardColors.textMuted(isDark),
                              fontSize: 13,
                            ),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 4,
                            ),
                          ),
                          onSubmitted: (_) => _submitMessage(),
                        ),
                      ),

                      const SizedBox(height: 8),

                      // Bottom Dock Toolbar
                      Row(
                        children: [
                          // Model Selector Pill (OpenCode style: 26px height, r6, #2E2E2E)
                          InkWell(
                            onTap: _openModelSelector,
                            borderRadius: BorderRadius.circular(
                              ShardDimensions.r6,
                            ),
                            child: Container(
                              height: 26,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF2E2E2E)
                                    : ShardColors.layer02(isDark),
                                borderRadius: BorderRadius.circular(
                                  ShardDimensions.r6,
                                ),
                                border: Border.all(
                                  color: ShardColors.borderSubtle(isDark),
                                  width: 0.8,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.auto_awesome,
                                    size: 10,
                                    color: ShardColors.accentPlus(isDark),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _chatProvider.selectedModelIds.length == 1
                                        ? _chatProvider
                                              .selectedModels
                                              .first
                                              .name
                                        : 'Jury: ${_chatProvider.selectedModelIds.length} models',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: ShardColors.text(isDark),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.unfold_more_rounded,
                                    size: 11,
                                    color: ShardColors.textMuted(isDark),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          // Attachment Icon Button
                          Tooltip(
                            message: 'Attach files',
                            child: InkWell(
                              onTap: _openAttachmentPicker,
                              borderRadius: BorderRadius.circular(
                                ShardDimensions.r6,
                              ),
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    ShardDimensions.r6,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  Icons.attachment_rounded,
                                  size: 15,
                                  color: ShardColors.textMuted(isDark),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 4),

                          // Mic Icon Button
                          Tooltip(
                            message: _isRecording
                                ? 'Stop dictation'
                                : 'Voice dictation',
                            child: InkWell(
                              onTap: _toggleMic,
                              borderRadius: BorderRadius.circular(
                                ShardDimensions.r6,
                              ),
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    ShardDimensions.r6,
                                  ),
                                  color: _isRecording
                                      ? ShardColors.accentPlus(
                                          isDark,
                                        ).withOpacity(0.15)
                                      : Colors.transparent,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  _isRecording
                                      ? Icons.mic_rounded
                                      : Icons.mic_none_rounded,
                                  size: 15,
                                  color: _isRecording
                                      ? ShardColors.accentPlus(isDark)
                                      : ShardColors.textMuted(isDark),
                                ),
                              ),
                            ),
                          ),

                          const Spacer(),

                          // 28x28 Send Action Button (#F9FAFB surface, black arrow, transforms into red stop square during generation)
                          Tooltip(
                            message: _chatProvider.isGenerating
                                ? 'Stop generation'
                                : 'Send message (Enter)',
                            child: InkWell(
                              onTap: _chatProvider.isGenerating
                                  ? _chatProvider.stopGeneration
                                  : _submitMessage,
                              borderRadius: BorderRadius.circular(
                                ShardDimensions.r6,
                              ),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 140),
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: _chatProvider.isGenerating
                                      ? (isDark
                                            ? const Color(0xFF2E2E2E)
                                            : const Color(
                                                0xFFEF4444,
                                              ).withOpacity(0.12))
                                      : (isDark
                                            ? const Color(0xFFF9FAFB)
                                            : const Color(0xFF080808)),
                                  borderRadius: BorderRadius.circular(
                                    ShardDimensions.r6,
                                  ),
                                  border: _chatProvider.isGenerating
                                      ? Border.all(
                                          color: const Color(
                                            0xFFEF4444,
                                          ).withOpacity(0.6),
                                          width: 1.0,
                                        )
                                      : null,
                                  boxShadow: !_chatProvider.isGenerating
                                      ? ShardShadows.raised(isDark)
                                      : null,
                                ),
                                alignment: Alignment.center,
                                child: _chatProvider.isGenerating
                                    ? Container(
                                        width: 9,
                                        height: 9,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFEF4444),
                                          borderRadius: BorderRadius.circular(
                                            1.5,
                                          ),
                                        ),
                                      )
                                    : Icon(
                                        Icons.arrow_upward_rounded,
                                        color: isDark
                                            ? const Color(0xFF080808)
                                            : const Color(0xFFF9FAFB),
                                        size: 16,
                                      ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // --- Welcome Empty State (OpenCode Desktop style) ---
  Widget _buildWelcomeEmptyState(double screenWidth) {
    final isDark = _chatProvider.isDarkMode;
    final bool isDesktop = screenWidth >= 640;

    return Center(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 32.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: ShardDimensions.maxSessionWidth,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: isDesktop ? 46 : 42,
                height: isDesktop ? 46 : 42,
                decoration: BoxDecoration(
                  color: ShardColors.layer02(isDark),
                  shape: BoxShape.circle,
                  border: Border.all(color: ShardColors.borderSubtle(isDark)),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.auto_awesome_rounded,
                  color: ShardColors.text(isDark),
                  size: 21,
                ),
              ),

              const SizedBox(height: 18),

              Text(
                'How can Shard help?',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: isDesktop ? 26 : 22,
                  fontWeight: FontWeight.w600, // Inter semi-bold
                  color: ShardColors.text(isDark),
                  letterSpacing: -0.6,
                ),
              ),

              const SizedBox(height: 6),

              Text(
                'Compare frontier models, build an answer, or explore an idea.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: ShardColors.textMuted(isDark),
                  height: 1.4,
                ),
              ),

              const SizedBox(height: 32),

              // 2x2 Grid of Starter Cards (#242424, r8, subtle border)
              if (isDesktop)
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _StarterCardWidget(
                            icon: Icons.compare_arrows_rounded,
                            title: 'Model Comparison',
                            prompt:
                                'Compare Gemini 2.5 Pro vs Claude 3.7 Sonnet on complex coding and architectural trade-offs.',
                            isDark: isDark,
                            onTap: () => _applyStarterPrompt(
                              'Compare Gemini 2.5 Pro vs Claude 3.7 Sonnet on complex coding and architectural trade-offs.',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StarterCardWidget(
                            icon: Icons.terminal_rounded,
                            title: 'Debug & Interceptors',
                            prompt:
                                'Analyze rate-limit 429 and 403 API interceptors with backoff retry logic.',
                            isDark: isDark,
                            onTap: () => _applyStarterPrompt(
                              'Analyze rate-limit 429 and 403 API interceptors with backoff retry logic.',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _StarterCardWidget(
                            icon: Icons.hub_outlined,
                            title: 'System Design',
                            prompt:
                                'Draft a parallel Jury evaluation comparing event-driven microservices vs modular monoliths.',
                            isDark: isDark,
                            onTap: () => _applyStarterPrompt(
                              'Draft a parallel Jury evaluation comparing event-driven microservices vs modular monoliths.',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StarterCardWidget(
                            icon: Icons.auto_awesome_outlined,
                            title: 'Quantization & Inference',
                            prompt:
                                'Synthesize the latest advancements in local AI inference engines and quantization techniques.',
                            isDark: isDark,
                            onTap: () => _applyStarterPrompt(
                              'Synthesize the latest advancements in local AI inference engines and quantization techniques.',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              else
                Column(
                  children: [
                    _StarterCardWidget(
                      icon: Icons.compare_arrows_rounded,
                      title: 'Model Comparison',
                      prompt:
                          'Compare Gemini 2.5 Pro vs Claude 3.7 Sonnet on complex coding and architectural trade-offs.',
                      isDark: isDark,
                      onTap: () => _applyStarterPrompt(
                        'Compare Gemini 2.5 Pro vs Claude 3.7 Sonnet on complex coding and architectural trade-offs.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _StarterCardWidget(
                      icon: Icons.terminal_rounded,
                      title: 'Debug & Interceptors',
                      prompt:
                          'Analyze rate-limit 429 and 403 API interceptors with backoff retry logic.',
                      isDark: isDark,
                      onTap: () => _applyStarterPrompt(
                        'Analyze rate-limit 429 and 403 API interceptors with backoff retry logic.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _StarterCardWidget(
                      icon: Icons.hub_outlined,
                      title: 'System Design',
                      prompt:
                          'Draft a parallel Jury evaluation comparing event-driven microservices vs modular monoliths.',
                      isDark: isDark,
                      onTap: () => _applyStarterPrompt(
                        'Draft a parallel Jury evaluation comparing event-driven microservices vs modular monoliths.',
                      ),
                    ),
                    const SizedBox(height: 10),
                    _StarterCardWidget(
                      icon: Icons.auto_awesome_outlined,
                      title: 'Quantization & Inference',
                      prompt:
                          'Synthesize the latest advancements in local AI inference engines and quantization techniques.',
                      isDark: isDark,
                      onTap: () => _applyStarterPrompt(
                        'Synthesize the latest advancements in local AI inference engines and quantization techniques.',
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

  void _applyStarterPrompt(String prompt) {
    setState(() {
      _messageController.text = prompt;
    });
    HapticFeedback.lightImpact();
  }

  // --- User Chat Bubble (OpenCode style) ---
  Widget _buildUserBubble(ChatMessage message) {
    final isDark = _chatProvider.isDarkMode;
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.fileName != null) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF2E2E2E)
                    : ShardColors.layer02(isDark),
                borderRadius: BorderRadius.circular(ShardDimensions.r4),
                border: Border.all(color: ShardColors.borderSubtle(isDark)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.attachment_rounded,
                    size: 12,
                    color: ShardColors.accentPlus(isDark),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    message.fileName!,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      color: ShardColors.text(isDark),
                    ),
                  ),
                ],
              ),
            ),
          ],
          GestureDetector(
            onLongPress: () => _copyPromptToClipboard(message.content),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 620),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF242424)
                    : ShardColors.layer01(isDark),
                borderRadius: BorderRadius.circular(ShardDimensions.r10),
                border: Border.all(
                  color: ShardColors.borderSubtle(isDark),
                  width: 1.0,
                ),
                boxShadow: ShardShadows.raised(isDark),
              ),
              child: SelectableText(
                message.content,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: ShardColors.text(isDark),
                  height: 1.45,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'YOU',
            style: GoogleFonts.ibmPlexMono(
              fontSize: 8.5,
              fontWeight: FontWeight.w600,
              color: ShardColors.textMuted(isDark),
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tactile starter card with desktop hover state (#242424, r8, subtle border)
class _StarterCardWidget extends StatefulWidget {
  final IconData icon;
  final String title;
  final String prompt;
  final bool isDark;
  final VoidCallback onTap;

  const _StarterCardWidget({
    Key? key,
    required this.icon,
    required this.title,
    required this.prompt,
    required this.isDark,
    required this.onTap,
  }) : super(key: key);

  @override
  State<_StarterCardWidget> createState() => _StarterCardWidgetState();
}

class _StarterCardWidgetState extends State<_StarterCardWidget> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _isHovered
                ? (isDark
                      ? const Color(0xFF2E2E2E)
                      : ShardColors.layer02(isDark))
                : (isDark
                      ? const Color(0xFF242424)
                      : ShardColors.layer01(isDark)),
            borderRadius: BorderRadius.circular(ShardDimensions.r8),
            border: Border.all(
              color: _isHovered
                  ? ShardColors.borderStrong(isDark)
                  : ShardColors.borderSubtle(isDark),
              width: 1.0,
            ),
            boxShadow: _isHovered ? ShardShadows.raised(isDark) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0xFF2E2E2E)
                          : ShardColors.layer02(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r4),
                      border: Border.all(
                        color: ShardColors.borderSubtle(isDark),
                        width: 0.5,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      widget.icon,
                      size: 12,
                      color: _isHovered
                          ? ShardColors.accentPlus(isDark)
                          : ShardColors.text(isDark),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.title,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: ShardColors.text(isDark),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(
                    Icons.arrow_forward_rounded,
                    size: 11,
                    color: _isHovered
                        ? ShardColors.text(isDark)
                        : ShardColors.textMuted(isDark),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                widget.prompt,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                  color: ShardColors.textMuted(isDark),
                  height: 1.35,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
