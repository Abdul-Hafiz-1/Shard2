import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../providers/chat_provider.dart';
import '../theme/shard_style.dart';

class UpdatesFaqScreen extends StatelessWidget {
  final ChatProvider provider;

  const UpdatesFaqScreen({super.key, required this.provider});

  @override
  Widget build(BuildContext context) {
    final isDark = provider.isDarkMode;
    final isWide = MediaQuery.of(context).size.width >= 700;

    final content = Center(
      child: Container(
        constraints: const BoxConstraints(maxWidth: 840),
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Header Row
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
                  'Updates & FAQ',
                  style: GoogleFonts.inter(
                    color: ShardColors.text(isDark),
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                  ),
                ),
                const Spacer(),
                // BUILD 2.4.1 monospace badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                  decoration: BoxDecoration(
                    color: ShardColors.layer02(isDark),
                    borderRadius: BorderRadius.circular(ShardDimensions.r4),
                    border: Border.all(color: ShardColors.borderSubtle(isDark)),
                  ),
                  child: Text(
                    'BUILD 2.4.1',
                    style: GoogleFonts.ibmPlexMono(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: ShardColors.accentPlus(isDark),
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Scrollable Body
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                children: [
                  _SystemHeaderBanner(isDark: isDark),
                  const SizedBox(height: 24),

                  // SECTION: FEATURE RELEASES
                  _buildSectionHeader(context, 'FEATURE RELEASES & CHANGELOG', isDark),
                  const SizedBox(height: 8),
                  _FeatureReleasesGrid(isDark: isDark),
                  const SizedBox(height: 24),

                  // SECTION: FREQUENTLY ASKED QUESTIONS
                  _buildSectionHeader(context, 'FREQUENTLY ASKED QUESTIONS', isDark),
                  const SizedBox(height: 8),
                  _ExpandableFaqSection(isDark: isDark),
                  const SizedBox(height: 24),

                  // SECTION: SUPPORT & DIAGNOSTICS
                  _buildSectionHeader(context, 'SYSTEM SPECIFICATIONS & SUPPORT', isDark),
                  const SizedBox(height: 8),
                  _SupportCard(isDark: isDark),
                  const SizedBox(height: 36),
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

  Widget _buildSectionHeader(BuildContext context, String title, bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 2.0),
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
}

class _SystemHeaderBanner extends StatelessWidget {
  final bool isDark;

  const _SystemHeaderBanner({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: ShardColors.layer01(isDark),
        borderRadius: BorderRadius.circular(ShardDimensions.r8),
        border: Border.all(color: ShardColors.borderSubtle(isDark)),
        boxShadow: ShardShadows.raised(isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFF10B981),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'PRODUCTION SYSTEM ACTIVE',
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: const Color(0xFF10B981),
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              Text(
                'OPENCODE DESKTOP CORE v2.3.2',
                style: GoogleFonts.ibmPlexMono(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w500,
                  color: ShardColors.textMuted(isDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Shard Multi-AI Engine Architecture',
            style: GoogleFonts.inter(
              color: ShardColors.text(isDark),
              fontSize: 20,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Release notes, engine setup guidance, and frequently asked questions for concurrent LLM evaluation and jury synthesis.',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: ShardColors.textMuted(isDark),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureReleasesGrid extends StatelessWidget {
  final bool isDark;

  const _FeatureReleasesGrid({required this.isDark});

  static const List<Map<String, dynamic>> _features = [
    {
      'version': 'v2.4.1',
      'category': 'DESIGN',
      'icon': Icons.palette_outlined,
      'title': 'OpenCode Desktop Design System',
      'description':
          'Calibrated grey ramp (#080808 chassis, #161616 workspace, #242424 dock, #2E2E2E insets), hairline borders, and IBM Plex Mono typography.',
    },
    {
      'version': 'v2.4.0',
      'category': 'JURY',
      'icon': Icons.compare_arrows_rounded,
      'title': 'Multi-Model Parallel Inference Matrix',
      'description':
          'Concurrent multi-model streaming evaluation with individual token metrics, latency indicators, and side-by-side comparison matrix.',
    },
    {
      'version': 'v2.3.8',
      'category': 'AUDIO',
      'icon': Icons.graphic_eq_rounded,
      'title': 'Whisper V3 Real-Time Dictation Deck',
      'description':
          'High-fidelity speech-to-text pipeline with live oscillating audio waveform, recording duration ticker, and simulated fallback.',
    },
    {
      'version': 'v2.3.5',
      'category': 'ENGINE',
      'icon': Icons.code_rounded,
      'title': 'Syntax Highlighting & Markdown Sandboxing',
      'description':
          'Full markdown rendering with language-badged code blocks, horizontal scrolling, and one-click copy with visual checkmark feedback.',
    },
    {
      'version': 'v2.3.0',
      'category': 'BRIDGE',
      'icon': Icons.hub_outlined,
      'title': 'OpenRouter Multi-Provider Bridge',
      'description':
          'Direct concurrent execution across OpenAI, Google Gemini, Anthropic Claude, DeepSeek, and NVIDIA Nemotron with wholesale pricing.',
    },
    {
      'version': 'v2.2.0',
      'category': 'SECURITY',
      'icon': Icons.shield_outlined,
      'title': 'Zero-Telemetry Encrypted Persistence',
      'description':
          'All conversation histories, custom jury personas, and API credentials are kept strictly in encrypted on-device local storage.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 600;
        if (isWide) {
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.15,
            ),
            itemCount: _features.length,
            itemBuilder: (context, index) {
              return _FeatureCard(item: _features[index], isDark: isDark);
            },
          );
        } else {
          return Column(
            children: _features
                .map((f) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _FeatureCard(item: f, isDark: isDark),
                    ))
                .toList(),
          );
        }
      },
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool isDark;

  const _FeatureCard({required this.item, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ShardColors.layer01(isDark),
        borderRadius: BorderRadius.circular(ShardDimensions.r8),
        border: Border.all(color: ShardColors.borderSubtle(isDark), width: 1.0),
        boxShadow: ShardShadows.raised(isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: ShardColors.layer02(isDark),
                  borderRadius: BorderRadius.circular(ShardDimensions.r6),
                  border: Border.all(color: ShardColors.borderSubtle(isDark)),
                ),
                alignment: Alignment.center,
                child: Icon(item['icon'] as IconData, color: ShardColors.accentPlus(isDark), size: 15),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: ShardColors.layer02(isDark),
                  borderRadius: BorderRadius.circular(ShardDimensions.r4),
                ),
                child: Text(
                  item['version'] as String,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: ShardColors.accentPlus(isDark),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: ShardColors.layer02(isDark),
                  borderRadius: BorderRadius.circular(ShardDimensions.r4),
                ),
                child: Text(
                  item['category'] as String,
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 9,
                    fontWeight: FontWeight.w500,
                    color: ShardColors.textMuted(isDark),
                    letterSpacing: 0.4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item['title'] as String,
            style: GoogleFonts.inter(
              color: ShardColors.text(isDark),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Text(
              item['description'] as String,
              style: GoogleFonts.inter(
                color: ShardColors.textMuted(isDark),
                fontSize: 11.5,
                height: 1.45,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableFaqSection extends StatelessWidget {
  final bool isDark;

  const _ExpandableFaqSection({required this.isDark});

  static const List<Map<String, String>> _faqs = [
    {
      'question': 'How does the Multi-AI Jury mode work?',
      'answer':
          'Jury broadcasts a single user prompt simultaneously to multiple frontier models in parallel (e.g. Gemini, Claude, Nemotron, MiniMax). Each engine processes and streams tokens independently, allowing immediate side-by-side comparative inspection and consensus verification.',
    },
    {
      'question': 'What happens if I do not provide an OpenRouter API key?',
      'answer':
          'Shard automatically switches to high-fidelity local simulation mode. Authentic model responses with realistic token streaming cadence, thought chain disclosures, and code blocks are generated without network credentials or fees.',
    },
    {
      'question': 'Where is my conversation data, persona, and credentials stored?',
      'answer':
          'All session transcripts, jury choices, custom user avatars, and OpenRouter API credentials are saved exclusively inside local encrypted device storage. Shard emits zero external analytics or telemetry tracking.',
    },
    {
      'question': 'How do I customize the default Jury models for new chats?',
      'answer':
          'Navigate to Settings > Profile & Identity > "Configure Default Jury". You can toggle any combination of reasoning, coding, vision, and high-speed models to automatically initialize your workspace.',
    },
    {
      'question': 'How does the Jury Comparison Matrix view function?',
      'answer':
          'In any multi-model Jury response card, tap the comparison matrix icon in the top tab row. This switches from tabbed view to a side-by-side grid, letting you scan all model responses simultaneously.',
    },
    {
      'question': 'What are the token limits and API cost policies?',
      'answer':
          'When configured with an OpenRouter key, inference requests are billed directly through your OpenRouter account at wholesale provider pricing. Models flagged with the green "FREE" mono badge consume zero credits.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _faqs.map((f) => _ExpandableFaqAccordion(faq: f, isDark: isDark)).toList(),
    );
  }
}

class _ExpandableFaqAccordion extends StatefulWidget {
  final Map<String, String> faq;
  final bool isDark;

  const _ExpandableFaqAccordion({required this.faq, required this.isDark});

  @override
  State<_ExpandableFaqAccordion> createState() => _ExpandableFaqAccordionState();
}

class _ExpandableFaqAccordionState extends State<_ExpandableFaqAccordion> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: ShardColors.layer01(isDark),
        borderRadius: BorderRadius.circular(ShardDimensions.r8),
        border: Border.all(
          color: _isExpanded ? ShardColors.accentPlus(isDark).withOpacity(0.35) : ShardColors.borderSubtle(isDark),
          width: 1.0,
        ),
        boxShadow: ShardShadows.raised(isDark),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            borderRadius: BorderRadius.circular(ShardDimensions.r8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: _isExpanded ? ShardColors.accentPlus(isDark).withOpacity(0.15) : ShardColors.layer02(isDark),
                      borderRadius: BorderRadius.circular(ShardDimensions.r4),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '?',
                      style: GoogleFonts.ibmPlexMono(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: _isExpanded ? ShardColors.accentPlus(isDark) : ShardColors.textMuted(isDark),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.faq['question']!,
                      style: GoogleFonts.inter(
                        color: ShardColors.text(isDark),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: _isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _isExpanded ? ShardColors.accentPlus(isDark) : ShardColors.textMuted(isDark),
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity, height: 0),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Divider(color: ShardColors.borderSubtle(isDark), height: 1, thickness: 1),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 16.0),
                  child: Text(
                    widget.faq['answer']!,
                    style: GoogleFonts.inter(
                      color: ShardColors.textMuted(isDark),
                      fontSize: 12.5,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
            crossFadeState: _isExpanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }
}

class _SupportCard extends StatelessWidget {
  final bool isDark;

  const _SupportCard({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: ShardColors.layer01(isDark),
        borderRadius: BorderRadius.circular(ShardDimensions.r8),
        border: Border.all(color: ShardColors.borderSubtle(isDark)),
        boxShadow: ShardShadows.raised(isDark),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: ShardColors.layer02(isDark),
              borderRadius: BorderRadius.circular(ShardDimensions.r6),
              border: Border.all(color: ShardColors.borderSubtle(isDark)),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.support_agent_rounded,
              color: ShardColors.accentPlus(isDark),
              size: 18,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Engine Configuration & Troubleshooting',
                  style: GoogleFonts.inter(
                    color: ShardColors.text(isDark),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Use Settings to calibrate OpenRouter API keys, model sampling temperature, token ceilings, and default Jury models.',
                  style: GoogleFonts.inter(
                    color: ShardColors.textMuted(isDark),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
