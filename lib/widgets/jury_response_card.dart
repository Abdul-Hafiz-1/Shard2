import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/shard_style.dart';
import '../models/chat_message.dart';
import '../providers/chat_provider.dart';
import 'glass_container.dart';

class JuryResponseCard extends StatefulWidget {
  final String promptText;
  final String responseGroup;
  final ChatProvider provider;

  const JuryResponseCard({
    Key? key,
    required this.promptText,
    required this.responseGroup,
    required this.provider,
  }) : super(key: key);

  @override
  State<JuryResponseCard> createState() => _JuryResponseCardState();
}

class _JuryResponseCardState extends State<JuryResponseCard> {
  late PageController _pageController;
  int _activeIndex = 0;
  bool _isComparing = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _activeIndex);
    // Listen to provider so streaming tokens rebuild this card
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
    _pageController.dispose();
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
          duration: const Duration(milliseconds: 300),
          child: _isComparing
              ? _buildComparisonView(replies)
              : _buildStandardPageView(replies),
        ),
      ],
    );
  }

  Widget _buildHeaderTabs(List<ChatMessage> replies) {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List.generate(replies.length, (i) {
                final reply = replies[i];
                final isSel = _activeIndex == i;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(
                      reply.senderName,
                      style: ShardTextStyles.labelCaps(context).copyWith(
                        fontSize: 9,
                        color: isSel ? Colors.black : ShardColors.onSurfaceVariant,
                      ),
                    ),
                    selected: isSel,
                    selectedColor: reply.modelColor,
                    backgroundColor: ShardColors.surfaceContainerLow.withOpacity(0.3),
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _activeIndex = i;
                          _pageController.animateToPage(i,
                              duration: const Duration(milliseconds: 250),
                              curve: Curves.easeOut);
                        });
                      }
                    },
                  ),
                );
              }),
            ),
          ),
        ),
        _buildNavArrows(replies),
        const SizedBox(width: 8),
        _buildCompareToggle(),
      ],
    );
  }

  Widget _buildNavArrows(List<ChatMessage> replies) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(4),
          icon: const Icon(Icons.chevron_left, color: ShardColors.onSurfaceVariant, size: 18),
          onPressed: _activeIndex > 0
              ? () => setState(() {
                    _activeIndex--;
                    _pageController.animateToPage(_activeIndex,
                        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                  })
              : null,
        ),
        IconButton(
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(4),
          icon: const Icon(Icons.chevron_right, color: ShardColors.onSurfaceVariant, size: 18),
          onPressed: _activeIndex < replies.length - 1
              ? () => setState(() {
                    _activeIndex++;
                    _pageController.animateToPage(_activeIndex,
                        duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                  })
              : null,
        ),
      ],
    );
  }

  Widget _buildCompareToggle() {
    return InkWell(
      onTap: () => setState(() => _isComparing = !_isComparing),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: _isComparing
              ? ShardColors.primary.withOpacity(0.15)
              : ShardColors.surfaceContainerHighest.withOpacity(0.3),
          border: Border.all(
            color: _isComparing ? ShardColors.primary : ShardColors.frostBorder,
          ),
        ),
        child: Icon(
          _isComparing ? Icons.dashboard_outlined : Icons.compare_arrows,
          size: 14,
          color: _isComparing ? ShardColors.primary : ShardColors.onSurface,
        ),
      ),
    );
  }

  Widget _buildStandardPageView(List<ChatMessage> replies) {
    return SizedBox(
      key: const ValueKey('standard'),
      height: 320,
      child: PageView.builder(
        controller: _pageController,
        physics: const BouncingScrollPhysics(),
        onPageChanged: (i) => setState(() => _activeIndex = i),
        itemCount: replies.length,
        itemBuilder: (context, i) {
          return ResponsePanel(
            key: ValueKey(replies[i].id),
            reply: replies[i],
            provider: widget.provider,
            promptText: widget.promptText,
            responseGroup: widget.responseGroup,
          );
        },
      ),
    );
  }

  Widget _buildComparisonView(List<ChatMessage> replies) {
    return SizedBox(
      key: const ValueKey('compare'),
      height: 360,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Jury Comparison Matrix',
                style: ShardTextStyles.labelCaps(context).copyWith(
                  color: ShardColors.primary,
                  fontSize: 10,
                ),
              ),
              _buildCompareToggle(),
            ],
          ),
          const SizedBox(height: 8),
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
                    fixedWidth: MediaQuery.of(context).size.width * 0.8,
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

// ─────────────────────────────────────────────────────────────────────────────

class ResponsePanel extends StatefulWidget {
  final ChatMessage reply;
  final ChatProvider provider;
  final String promptText;
  final String responseGroup;
  final double? fixedWidth;

  const ResponsePanel({
    Key? key,
    required this.reply,
    required this.provider,
    required this.promptText,
    required this.responseGroup,
    this.fixedWidth,
  }) : super(key: key);

  @override
  State<ResponsePanel> createState() => _ResponsePanelState();
}

class _ResponsePanelState extends State<ResponsePanel> {
  bool _isHovered = false;
  final Map<String, bool> _thinkingExpanded = {};

  // Own listener so PageView cache doesn't block updates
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
      const SnackBar(
        content: Text('Copied to clipboard'),
        duration: Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Re-fetch the latest reply from the provider so streaming updates show
    final replies = widget.provider.getRepliesForGroup(widget.responseGroup);
    final reply = replies.firstWhere(
      (m) => m.id == widget.reply.id,
      orElse: () => widget.reply,
    );

    final bool isTyping = reply.status == MessageStatus.typing;

    String thinkingText = '';
    String answerText = reply.content;

    if (reply.content.contains('<thinking>')) {
      final start = reply.content.indexOf('<thinking>');
      final end = reply.content.indexOf('</thinking>');
      if (end != -1) {
        thinkingText = reply.content.substring(start + 10, end).trim();
        answerText = reply.content.substring(end + 11).trim();
      } else {
        thinkingText = reply.content.substring(start + 10).trim();
        answerText = '';
      }
    }

    final bool hasThoughts = thinkingText.isNotEmpty;
    final bool isExpanded = _thinkingExpanded[reply.id] ?? true;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onLongPress: answerText.isEmpty ? null : () => _copy(answerText),
        child: Container(
          width: widget.fixedWidth,
          margin: const EdgeInsets.only(bottom: 4),
          constraints: const BoxConstraints(minHeight: 120),
          child: GlassContainer(
            borderRadius: 16.0,
            border: Border(
              left: BorderSide(color: reply.modelColor, width: 3.0),
              top: BorderSide(color: ShardColors.frostBorder),
              right: BorderSide(color: ShardColors.frostBorder),
              bottom: BorderSide(color: ShardColors.frostBorder),
            ),
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.max,
              children: [
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.auto_awesome, color: reply.modelColor, size: 14),
                        const SizedBox(width: 8),
                        Text(
                          reply.senderName.toUpperCase(),
                          style: ShardTextStyles.labelCaps(context).copyWith(
                            color: reply.modelColor,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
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
                        Text(
                          isTyping ? 'STREAMING' : 'DONE',
                          style: ShardTextStyles.labelCaps(context).copyWith(
                            color: isTyping
                                ? reply.modelColor
                                : ShardColors.mutedSlate.withOpacity(0.5),
                            fontSize: 7,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Thinking block (collapsible)
                if (hasThoughts) ...[
                  GestureDetector(
                    onTap: () => setState(() {
                      _thinkingExpanded[reply.id] = !isExpanded;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: ShardColors.surfaceContainerLow.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: ShardColors.frostBorder),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.psychology_outlined, color: reply.modelColor, size: 12),
                          const SizedBox(width: 6),
                          Text(
                            isTyping && answerText.isEmpty ? 'THINKING...' : 'THOUGHT CHAIN',
                            style: ShardTextStyles.labelCaps(context)
                                .copyWith(fontSize: 7, color: ShardColors.mutedSlate),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            isExpanded ? Icons.expand_less : Icons.expand_more,
                            color: ShardColors.mutedSlate,
                            size: 10,
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedCrossFade(
                    duration: const Duration(milliseconds: 250),
                    crossFadeState:
                        isExpanded ? CrossFadeState.showFirst : CrossFadeState.showSecond,
                    firstChild: Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(left: 4, bottom: 12, right: 4),
                      padding: const EdgeInsets.only(left: 8),
                      decoration: const BoxDecoration(
                        border: Border(
                          left: BorderSide(color: ShardColors.outline, width: 2),
                        ),
                      ),
                      child: Text(
                        thinkingText,
                        style: ShardTextStyles.bodySm(context).copyWith(
                          fontStyle: FontStyle.italic,
                          color: ShardColors.mutedSlate.withOpacity(0.7),
                          fontSize: 12,
                        ),
                      ),
                    ),
                    secondChild: const SizedBox.shrink(),
                  ),
                ],

                // Answer text or shimmer — scrollable inside the fixed card
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: isTyping && answerText.isEmpty && !hasThoughts
                          ? ShimmerLoadingPanel(modelColor: reply.modelColor)
                          : answerText.isNotEmpty
                              ? SelectableText(
                                  answerText,
                                  style: ShardTextStyles.bodyLg(context).copyWith(
                                    fontSize: 14,
                                    height: 1.55,
                                  ),
                                )
                              : !isTyping
                                  ? Text(
                                      'No response received. Check your API key and model availability.',
                                      style: ShardTextStyles.bodySm(context).copyWith(
                                        color: ShardColors.mutedSlate,
                                        fontStyle: FontStyle.italic,
                                        fontSize: 12,
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                    ),
                  ),
                ),

                // Action row
                const SizedBox(height: 12),
                Divider(color: ShardColors.frostBorder, height: 1),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AnimatedOpacity(
                      opacity: _isHovered ? 1.0 : 0.3,
                      duration: const Duration(milliseconds: 200),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            iconSize: 16,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            icon: const Icon(Icons.copy_outlined, color: ShardColors.mutedSlate),
                            tooltip: 'Copy',
                            onPressed:
                                answerText.isEmpty ? null : () => _copy(answerText),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            iconSize: 16,
                            constraints: const BoxConstraints(),
                            padding: const EdgeInsets.all(4),
                            icon: const Icon(Icons.refresh_outlined, color: ShardColors.mutedSlate),
                            tooltip: 'Regenerate',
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
                      'FREE ENGINE',
                      style: ShardTextStyles.labelCaps(context).copyWith(
                        fontSize: 7,
                        color: ShardColors.mutedSlate.withOpacity(0.4),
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
}

// ─────────────────────────────────────────────────────────────────────────────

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
      builder: (_, __) => Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: widget.color.withOpacity(0.4 + 0.6 * _ctrl.value),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class ShimmerLoadingPanel extends StatefulWidget {
  final Color modelColor;
  const ShimmerLoadingPanel({Key? key, required this.modelColor}) : super(key: key);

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
      builder: (_, __) => Opacity(
        opacity: 0.4 + 0.4 * _ctrl.value,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                RotationTransition(
                  turns: _ctrl,
                  child: Icon(Icons.auto_awesome, color: widget.modelColor, size: 14),
                ),
                const SizedBox(width: 8),
                Text(
                  'GENERATING RESPONSE...',
                  style: ShardTextStyles.labelCaps(context).copyWith(
                    color: widget.modelColor,
                    fontSize: 9,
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
        height: 10,
        decoration: BoxDecoration(
          color: ShardColors.outlineVariant.withOpacity(0.3),
          borderRadius: BorderRadius.circular(6),
        ),
      ),
    );
  }
}
