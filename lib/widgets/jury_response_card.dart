import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:markdown/markdown.dart' as md;
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
import '../models/chat_message.dart';
import '../providers/chat_provider.dart';

class JuryResponseCard extends StatefulWidget {
  final String promptText;
  final String responseGroup;
  final ChatProvider provider;

  const JuryResponseCard({
    super.key,
    required this.promptText,
    required this.responseGroup,
    required this.provider,
  });

  @override
  State<JuryResponseCard> createState() => _JuryResponseCardState();
}

class _JuryResponseCardState extends State<JuryResponseCard> {
  int _activeIndex = 0;
  bool _isComparing = false;

  @override
  void initState() {
    super.initState();
    widget.provider.addListener(_onProviderChanged);
  }

  @override
  void didUpdateWidget(JuryResponseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.provider != widget.provider) {
      oldWidget.provider.removeListener(_onProviderChanged);
      widget.provider.addListener(_onProviderChanged);
    }
  }

  @override
  void dispose() {
    widget.provider.removeListener(_onProviderChanged);
    super.dispose();
  }

  void _onProviderChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final replies = widget.provider.getRepliesForGroup(widget.responseGroup);
    if (replies.isEmpty) return const SizedBox.shrink();

    if (_activeIndex >= replies.length) _activeIndex = 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!_isComparing) _buildHeaderTabs(replies),
        const SizedBox(height: 8),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: _isComparing
              ? _buildComparisonView(replies)
              : _buildStandardPageView(replies),
        ),
      ],
    );
  }

  /// Multi-model response tabs header: 28px height, r6 radius, model color dot,
  /// model name in Inter 12px, live streaming indicator spinner, and side-by-side comparison matrix toggle.
  Widget _buildHeaderTabs(List<ChatMessage> replies) {
    final isDark = widget.provider.isDarkMode;
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(replies.length, (i) {
                final reply = replies[i];
                final isSel = _activeIndex == i;
                final bool isStreaming = reply.status == MessageStatus.typing;

                return Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _activeIndex = i;
                      });
                    },
                    borderRadius: BorderRadius.circular(ShardDimensions.r6),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: isSel
                            ? ShardColors.layer02(isDark)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        border: Border.all(
                          color: isSel
                              ? ShardColors.borderStrong(isDark)
                              : ShardColors.borderSubtle(isDark),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: reply.modelColor,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Text(
                            reply.senderName,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: isSel ? FontWeight.w500 : FontWeight.w400,
                              color: isSel
                                  ? ShardColors.text(isDark)
                                  : ShardColors.textMuted(isDark),
                            ),
                          ),
                          if (isStreaming) ...[
                            const SizedBox(width: 7),
                            SizedBox(
                              width: 9,
                              height: 9,
                              child: CircularProgressIndicator(
                                strokeWidth: 1.5,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  ShardColors.accentPlus(isDark),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        if (replies.length > 1) ...[
          _buildNavArrows(replies),
          const SizedBox(width: 6),
        ],
        _buildCompareToggle(),
      ],
    );
  }

  Widget _buildNavArrows(List<ChatMessage> replies) {
    final isDark = widget.provider.isDarkMode;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(4),
          icon: Icon(Icons.chevron_left, color: ShardColors.textMuted(isDark), size: 16),
          onPressed: _activeIndex > 0
              ? () => setState(() {
                    _activeIndex--;
                  })
              : null,
        ),
        IconButton(
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(4),
          icon: Icon(Icons.chevron_right, color: ShardColors.textMuted(isDark), size: 16),
          onPressed: _activeIndex < replies.length - 1
              ? () => setState(() {
                    _activeIndex++;
                  })
              : null,
        ),
      ],
    );
  }

  Widget _buildCompareToggle() {
    final isDark = widget.provider.isDarkMode;
    return Tooltip(
      message: _isComparing ? 'Standard View' : 'Side-by-Side Comparison Matrix',
      child: InkWell(
        onTap: () => setState(() => _isComparing = !_isComparing),
        borderRadius: BorderRadius.circular(ShardDimensions.r6),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(ShardDimensions.r6),
            color: _isComparing
                ? ShardColors.layer02(isDark)
                : Colors.transparent,
            border: Border.all(
              color: _isComparing
                  ? ShardColors.borderStrong(isDark)
                  : ShardColors.borderSubtle(isDark),
              width: 0.8,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            _isComparing ? Icons.view_agenda_outlined : Icons.view_column_outlined,
            size: 14,
            color: _isComparing
                ? ShardColors.accentPlus(isDark)
                : ShardColors.textMuted(isDark),
          ),
        ),
      ),
    );
  }

  Widget _buildStandardPageView(List<ChatMessage> replies) {
    return ResponsePanel(
      key: ValueKey(replies[_activeIndex].id),
      reply: replies[_activeIndex],
      provider: widget.provider,
      promptText: widget.promptText,
      responseGroup: widget.responseGroup,
    );
  }

  Widget _buildComparisonView(List<ChatMessage> replies) {
    final isDark = widget.provider.isDarkMode;
    return SizedBox(
      key: const ValueKey('compare'),
      height: 480,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.compare_arrows_rounded,
                      size: 14,
                      color: ShardColors.accentPlus(isDark),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'JURY COMPARISON MATRIX',
                      style: ShardTextStyles.labelCaps(context).copyWith(
                        color: ShardColors.textMuted(isDark),
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
                _buildCompareToggle(),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: replies.length,
              itemBuilder: (context, i) {
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: ResponsePanel(
                    key: ValueKey(replies[i].id),
                    reply: replies[i],
                    provider: widget.provider,
                    promptText: widget.promptText,
                    responseGroup: widget.responseGroup,
                    fixedWidth: 420,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ResponsePanel extends StatefulWidget {
  final ChatMessage reply;
  final ChatProvider provider;
  final String promptText;
  final String responseGroup;
  final double? fixedWidth;

  const ResponsePanel({
    super.key,
    required this.reply,
    required this.provider,
    required this.promptText,
    required this.responseGroup,
    this.fixedWidth,
  });

  @override
  State<ResponsePanel> createState() => _ResponsePanelState();
}

class _ResponsePanelState extends State<ResponsePanel> {
  bool _isHovered = false;
  final Map<String, bool> _thinkingExpanded = {};

  @override
  void initState() {
    super.initState();
    widget.provider.addListener(_onProviderChanged);
  }

  @override
  void didUpdateWidget(ResponsePanel old) {
    super.didUpdateWidget(old);
    if (old.provider != widget.provider) {
      old.provider.removeListener(_onProviderChanged);
      widget.provider.addListener(_onProviderChanged);
    }
  }

  @override
  void dispose() {
    widget.provider.removeListener(_onProviderChanged);
    super.dispose();
  }

  void _onProviderChanged() {
    if (mounted) setState(() {});
  }

  void _copy(String text) {
    Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.mediumImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Copied to clipboard',
          style: GoogleFonts.inter(fontSize: 12),
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        backgroundColor: ShardColors.layer02(widget.provider.isDarkMode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.provider.isDarkMode;
    final replies = widget.provider.getRepliesForGroup(widget.responseGroup);
    final reply = replies.firstWhere(
      (m) => m.id == widget.reply.id,
      orElse: () => widget.reply,
    );

    final bool isTyping = reply.status == MessageStatus.typing;

    String thinkingText = '';
    String answerText = reply.content;

    // Parse thoughts from both <thinking> and <think> syntax
    if (reply.content.contains('<thinking>')) {
      final start = reply.content.indexOf('<thinking>');
      final end = reply.content.indexOf('</thinking>');
      if (end != -1) {
        thinkingText = reply.content.substring(start + 10, end).trim();
        answerText = (reply.content.substring(0, start) + reply.content.substring(end + 11)).trim();
      } else {
        thinkingText = reply.content.substring(start + 10).trim();
        answerText = reply.content.substring(0, start).trim();
      }
    } else if (reply.content.contains('<think>')) {
      final start = reply.content.indexOf('<think>');
      final end = reply.content.indexOf('</think>');
      if (end != -1) {
        thinkingText = reply.content.substring(start + 7, end).trim();
        answerText = (reply.content.substring(0, start) + reply.content.substring(end + 8)).trim();
      } else {
        thinkingText = reply.content.substring(start + 7).trim();
        answerText = reply.content.substring(0, start).trim();
      }
    }

    final bool hasThoughts = thinkingText.isNotEmpty;
    final bool isExpanded = _thinkingExpanded[reply.id] ?? false;
    final bool useFlex = widget.fixedWidth != null;

    // Compute estimated duration in seconds
    String thinkingLabel;
    if (isTyping && answerText.isEmpty) {
      thinkingLabel = 'Thinking Process...';
    } else {
      final words = thinkingText.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
      final double estimatedSeconds = (words / 24.0).clamp(0.8, 14.2);
      thinkingLabel = 'Thinking Process (${estimatedSeconds.toStringAsFixed(1)} seconds)';
    }

    final Widget answerBody = isTyping && answerText.isEmpty && !hasThoughts
        ? ShimmerLoadingPanel(modelColor: reply.modelColor)
        : answerText.isNotEmpty
            ? ShardMarkdownBody(data: answerText, isDark: isDark)
            : !isTyping
                ? Text(
                    'No response received. Check your API key and model availability.',
                    style: GoogleFonts.inter(
                      color: ShardColors.textMuted(isDark),
                      fontStyle: FontStyle.italic,
                      fontSize: 12.5,
                    ),
                  )
                : const SizedBox.shrink();

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onLongPress: answerText.isEmpty ? null : () => _copy(answerText),
        child: Container(
          width: widget.fixedWidth,
          margin: const EdgeInsets.only(bottom: 4),
          constraints: const BoxConstraints(minHeight: 110),
          decoration: BoxDecoration(
            color: ShardColors.layer01(isDark),
            borderRadius: BorderRadius.circular(ShardDimensions.r10),
            border: Border.all(
              color: ShardColors.borderSubtle(isDark),
              width: 1.0,
            ),
            boxShadow: ShardShadows.raised(isDark),
          ),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: useFlex ? MainAxisSize.max : MainAxisSize.min,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: reply.modelColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        reply.senderName,
                        style: GoogleFonts.inter(
                          color: ShardColors.text(isDark),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      if (isTyping) ...[
                        _TypingDot(color: reply.modelColor),
                        const SizedBox(width: 6),
                      ],
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: ShardColors.layer02(isDark),
                          borderRadius: BorderRadius.circular(ShardDimensions.r4),
                          border: Border.all(
                            color: ShardColors.borderSubtle(isDark),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          isTyping ? 'STREAMING' : 'READY',
                          style: GoogleFonts.ibmPlexMono(
                            color: isTyping
                                ? ShardColors.accentPlus(isDark)
                                : ShardColors.textMuted(isDark),
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Collapsible Thought Chain: "Thinking Process (X seconds)"
              // with clean accordion arrow, monospace subtle text, #2E2E2E layer02 background, and r6 radius.
              if (hasThoughts) ...[
                Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: ShardColors.layer02(isDark), // #2E2E2E in dark mode
                    borderRadius: BorderRadius.circular(ShardDimensions.r6),
                    border: Border.all(
                      color: ShardColors.borderSubtle(isDark),
                      width: 0.8,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      InkWell(
                        onTap: () => setState(() {
                          _thinkingExpanded[reply.id] = !isExpanded;
                        }),
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.psychology_outlined,
                                    color: ShardColors.textMuted(isDark),
                                    size: 14,
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    thinkingLabel,
                                    style: GoogleFonts.ibmPlexMono(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: ShardColors.textMuted(isDark),
                                    ),
                                  ),
                                  if (isTyping && answerText.isEmpty) ...[
                                    const SizedBox(width: 6),
                                    SizedBox(
                                      width: 8,
                                      height: 8,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 1.2,
                                        valueColor: AlwaysStoppedAnimation<Color>(
                                          ShardColors.accentPlus(isDark),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Icon(
                                isExpanded
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: ShardColors.textMuted(isDark),
                                size: 16,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isExpanded) ...[
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(
                              top: BorderSide(
                                color: ShardColors.borderSubtle(isDark),
                                width: 0.8,
                              ),
                            ),
                          ),
                          child: SelectableText(
                            thinkingText,
                            style: GoogleFonts.ibmPlexMono(
                              fontSize: 11.5,
                              height: 1.5,
                              color: ShardColors.textMuted(isDark),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],

              // Answer Body
              useFlex
                  ? Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: answerBody,
                        ),
                      ),
                    )
                  : Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: answerBody,
                    ),

              // Action row
              Divider(color: ShardColors.borderSubtle(isDark), height: 1),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AnimatedOpacity(
                    opacity: _isHovered ? 1.0 : 0.4,
                    duration: const Duration(milliseconds: 150),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          iconSize: 15,
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(5),
                          icon: Icon(
                            Icons.copy_outlined,
                            color: ShardColors.textMuted(isDark),
                          ),
                          tooltip: 'Copy response',
                          onPressed:
                              answerText.isEmpty ? null : () => _copy(answerText),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          iconSize: 15,
                          constraints: const BoxConstraints(),
                          padding: const EdgeInsets.all(5),
                          icon: Icon(
                            Icons.refresh_outlined,
                            color: ShardColors.textMuted(isDark),
                          ),
                          tooltip: 'Regenerate response',
                          onPressed: isTyping
                              ? null
                              : () => widget.provider.regenerateModelReply(
                                    widget.responseGroup,
                                    reply.sender,
                                    widget.promptText,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    'SHARD JURY ENGINE',
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w500,
                      color: ShardColors.textSubtle(isDark),
                      letterSpacing: 0.5,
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
}

class _TypingDot extends StatefulWidget {
  final Color color;
  const _TypingDot({required this.color});
  @override
  State<_TypingDot> createState() => _TypingDotState();
}

class _TypingDotState extends State<_TypingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: 0.4 + 0.6 * _ctrl.value),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

class ShimmerLoadingPanel extends StatefulWidget {
  final Color modelColor;
  const ShimmerLoadingPanel({super.key, required this.modelColor});

  @override
  State<ShimmerLoadingPanel> createState() => _ShimmerLoadingPanelState();
}

class _ShimmerLoadingPanelState extends State<ShimmerLoadingPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) => Opacity(
        opacity: 0.4 + 0.4 * _ctrl.value,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                RotationTransition(
                  turns: _ctrl,
                  child: Icon(Icons.auto_awesome, color: widget.modelColor, size: 13),
                ),
                const SizedBox(width: 8),
                Text(
                  'GENERATING TOKENS...',
                  style: GoogleFonts.ibmPlexMono(
                    color: widget.modelColor,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _bar(1.0),
            const SizedBox(height: 8),
            _bar(0.75),
            const SizedBox(height: 8),
            _bar(0.5),
          ],
        ),
      ),
    );
  }

  Widget _bar(double widthFactor) {
    return FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 8,
        decoration: BoxDecoration(
          color: widget.modelColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(ShardDimensions.r4),
        ),
      ),
    );
  }
}

/// Clean Markdown typography: Inter font with exact line-heights (1.55),
/// muted blockquotes with left border, and clean bullet lists.
class ShardMarkdownBody extends StatelessWidget {
  final String data;
  final bool isDark;

  const ShardMarkdownBody({
    super.key,
    required this.data,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = ShardColors.text(isDark);
    final textMuted = ShardColors.textMuted(isDark);
    final borderColor = ShardColors.borderSubtle(isDark);

    return MarkdownBody(
      data: data,
      selectable: true,
      builders: {
        'code': ShardCodeElementBuilder(isDark: isDark),
      },
      styleSheet: MarkdownStyleSheet(
        p: GoogleFonts.inter(
          fontSize: 14.0,
          height: 1.55,
          fontWeight: FontWeight.w400,
          color: textColor,
        ),
        pPadding: const EdgeInsets.only(bottom: 8.0),
        h1: GoogleFonts.inter(
          fontSize: 20.0,
          height: 1.35,
          fontWeight: FontWeight.w600,
          color: textColor,
          letterSpacing: -0.4,
        ),
        h1Padding: const EdgeInsets.only(top: 10.0, bottom: 6.0),
        h2: GoogleFonts.inter(
          fontSize: 16.5,
          height: 1.35,
          fontWeight: FontWeight.w600,
          color: textColor,
          letterSpacing: -0.3,
        ),
        h2Padding: const EdgeInsets.only(top: 8.0, bottom: 4.0),
        h3: GoogleFonts.inter(
          fontSize: 14.5,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        h3Padding: const EdgeInsets.only(top: 6.0, bottom: 2.0),
        code: GoogleFonts.ibmPlexMono(
          fontSize: 12.0,
          color: ShardColors.accentPlus(isDark),
          backgroundColor: Colors.transparent,
        ),
        codeblockDecoration: BoxDecoration(
          color: ShardColors.layer02(isDark),
          borderRadius: BorderRadius.circular(ShardDimensions.r6),
          border: Border.all(color: borderColor, width: 0.8),
        ),
        codeblockPadding: const EdgeInsets.all(12),
        blockquote: GoogleFonts.inter(
          fontSize: 13.0,
          height: 1.55,
          color: textMuted,
        ),
        blockquoteDecoration: BoxDecoration(
          color: ShardColors.layer02(isDark).withValues(alpha: 0.35),
          borderRadius: const BorderRadius.only(
            topRight: Radius.circular(ShardDimensions.r6),
            bottomRight: Radius.circular(ShardDimensions.r6),
          ),
          border: Border(
            left: BorderSide(
              color: ShardColors.borderStrong(isDark),
              width: 3.0,
            ),
          ),
        ),
        blockquotePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        listBullet: GoogleFonts.inter(
          fontSize: 14.0,
          height: 1.55,
          color: textMuted,
        ),
        listBulletPadding: const EdgeInsets.only(right: 8),
        listIndent: 22.0,
        horizontalRuleDecoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: borderColor, width: 1.0),
          ),
        ),
        tableHead: GoogleFonts.inter(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
        tableBody: GoogleFonts.inter(
          fontSize: 12.5,
          height: 1.4,
          color: textColor,
        ),
        tableBorder: TableBorder.all(
          color: borderColor,
          width: 0.8,
        ),
        tableCellsPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        tableColumnWidth: const FlexColumnWidth(),
      ),
    );
  }
}

class ShardCodeElementBuilder extends MarkdownElementBuilder {
  final bool isDark;
  ShardCodeElementBuilder({required this.isDark});

  @override
  Widget? visitElementAfter(md.Element element, TextStyle? preferredStyle) {
    final text = element.textContent;
    final isCodeBlock = element.attributes['class'] != null || text.contains('\n');
    final language = element.attributes['class']?.replaceFirst('language-', '') ?? '';

    if (!isCodeBlock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          color: ShardColors.layer02(isDark),
          borderRadius: BorderRadius.circular(ShardDimensions.r4),
          border: Border.all(color: ShardColors.borderSubtle(isDark), width: 0.6),
        ),
        child: Text(
          text,
          style: GoogleFonts.ibmPlexMono(
            fontSize: 12.0,
            color: ShardColors.accentPlus(isDark),
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }

    return ShardCodeBlockCard(
      code: text,
      language: language,
      isDark: isDark,
    );
  }
}

/// Code Block Cards: #2E2E2E background, r6 radius, hairline border,
/// 28px top toolbar in #3A3A3A with language tag in IBM Plex Mono and copy button with checkmark feedback.
class ShardCodeBlockCard extends StatefulWidget {
  final String code;
  final String language;
  final bool isDark;

  const ShardCodeBlockCard({
    super.key,
    required this.code,
    required this.language,
    required this.isDark,
  });

  @override
  State<ShardCodeBlockCard> createState() => _ShardCodeBlockCardState();
}

class _ShardCodeBlockCardState extends State<ShardCodeBlockCard> {
  bool _copied = false;
  Timer? _copyTimer;

  void _copy() {
    Clipboard.setData(ClipboardData(text: widget.code));
    HapticFeedback.lightImpact();
    _copyTimer?.cancel();
    setState(() => _copied = true);
    _copyTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  @override
  void dispose() {
    _copyTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lang = widget.language.trim().isNotEmpty
        ? widget.language.trim().toLowerCase()
        : 'code';

    // In dark mode:
    // card background is #2E2E2E (layer02 / grey900)
    // toolbar background is #3A3A3A (layer03 / grey800)
    final cardBg = ShardColors.layer02(widget.isDark);
    final toolbarBg = ShardColors.layer03(widget.isDark);
    final borderColor = ShardColors.borderSubtle(widget.isDark);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(ShardDimensions.r6),
        border: Border.all(color: borderColor, width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: toolbarBg,
              border: Border(
                bottom: BorderSide(color: borderColor, width: 0.8),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      lang,
                      style: GoogleFonts.ibmPlexMono(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: ShardColors.textMuted(widget.isDark),
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: _copy,
                  borderRadius: BorderRadius.circular(ShardDimensions.r4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _copied ? Icons.check_rounded : Icons.copy_rounded,
                          size: 12,
                          color: _copied
                              ? const Color(0xFF10B981)
                              : ShardColors.textMuted(widget.isDark),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          _copied ? 'Copied' : 'Copy',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            color: _copied
                                ? const Color(0xFF10B981)
                                : ShardColors.textMuted(widget.isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            physics: const BouncingScrollPhysics(),
            child: SelectableText(
              widget.code,
              style: GoogleFonts.ibmPlexMono(
                fontSize: 12.0,
                height: 1.55,
                color: ShardColors.text(widget.isDark),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
