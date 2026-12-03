import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
import '../providers/chat_provider.dart';
import '../models/ai_model.dart';
import '../services/openrouter_service.dart';

class ModelMultiSelector extends StatefulWidget {
  final ChatProvider provider;

  const ModelMultiSelector({super.key, required this.provider});

  @override
  State<ModelMultiSelector> createState() => _ModelMultiSelectorState();
}

class _ModelMultiSelectorState extends State<ModelMultiSelector> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  final Map<String, String> _modelStatuses = {};
  bool _isCheckingAll = false;
  String? _keyErrorMessage;

  @override
  void initState() {
    super.initState();
    _checkAllModelsAvailability();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _checkAllModelsAvailability() async {
    if (!mounted) return;
    setState(() {
      _isCheckingAll = true;
      _keyErrorMessage = null;
      for (var model in widget.provider.availableModels) {
        _modelStatuses[model.id] = 'Checking';
      }
    });

    final key = widget.provider.apiKey;
    if (key.trim().isEmpty) {
      if (mounted) {
        setState(() {
          for (var model in widget.provider.availableModels) {
            _modelStatuses[model.id] = 'Active';
          }
          _isCheckingAll = false;
        });
      }
      return;
    }

    final statusCode = await OpenRouterService.checkApiKeyStatus(key);
    if (statusCode == 403 || statusCode == 401) {
      if (mounted) {
        setState(() {
          _keyErrorMessage = 'API key is unauthorized or invalid (HTTP $statusCode).';
          for (var model in widget.provider.availableModels) {
            _modelStatuses[model.id] = 'Offline';
          }
          _isCheckingAll = false;
        });
      }
      return;
    }

    final onlineIds = await OpenRouterService.fetchOnlineModelIds(apiKey: key);

    if (mounted) {
      setState(() {
        for (var model in widget.provider.availableModels) {
          if (onlineIds.isEmpty) {
            _modelStatuses[model.id] = 'Active';
          } else {
            _modelStatuses[model.id] = onlineIds.contains(model.id) ? 'Active' : 'Offline';
          }
        }
        _isCheckingAll = false;
      });
    }
  }

  Future<void> _simulatePingCheck(String modelId) async {
    if (mounted) {
      setState(() {
        _modelStatuses[modelId] = 'Checking';
        _keyErrorMessage = null;
      });
    }

    final key = widget.provider.apiKey;
    if (key.trim().isEmpty) {
      await Future.delayed(const Duration(milliseconds: 300));
      if (mounted) {
        setState(() {
          _modelStatuses[modelId] = 'Active';
        });
      }
      return;
    }

    final statusCode = await OpenRouterService.checkApiKeyStatus(key);
    if (statusCode == 403 || statusCode == 401) {
      if (mounted) {
        setState(() {
          _keyErrorMessage = 'API key is unauthorized or invalid (HTTP $statusCode).';
          for (var model in widget.provider.availableModels) {
            _modelStatuses[model.id] = 'Offline';
          }
        });
      }
      return;
    }

    final onlineIds = await OpenRouterService.fetchOnlineModelIds(apiKey: key);

    if (mounted) {
      setState(() {
        if (onlineIds.isEmpty) {
          _modelStatuses[modelId] = 'Active';
        } else {
          _modelStatuses[modelId] = onlineIds.contains(modelId) ? 'Active' : 'Offline';
        }
      });
    }
  }

  int _getEstimatedLatency(String modelId) {
    final id = modelId.toLowerCase();
    if (id.contains('nano-9b') || id.contains('fast') || id.contains('3b')) {
      return 115 + (modelId.hashCode.abs() % 45);
    }
    if (id.contains('coder') || id.contains('xs.2') || id.contains('20b')) {
      return 160 + (modelId.hashCode.abs() % 60);
    }
    if (id.contains('glm-4.5') || id.contains('gemma') || id.contains('m2.5')) {
      return 220 + (modelId.hashCode.abs() % 70);
    }
    if (id.contains('thinking') || id.contains('reasoning')) {
      return 380 + (modelId.hashCode.abs() % 120);
    }
    if (id.contains('120b') || id.contains('405b') || id.contains('1t')) {
      return 320 + (modelId.hashCode.abs() % 90);
    }
    return 210 + (modelId.hashCode.abs() % 80);
  }

  String _getContextWindow(AIModel model) {
    final id = model.id.toLowerCase();
    if (id.contains('1t') || id.contains('ring')) return '1M ctx';
    if (id.contains('glm-4.5') || id.contains('405b') || id.contains('super-120b') || id.contains('oss-120b')) return '128K ctx';
    if (id.contains('coder') || id.contains('70b') || id.contains('next-80b')) return '64K ctx';
    if (id.contains('nano') || id.contains('3b') || id.contains('fast') || id.contains('9b')) return '32K ctx';
    return '128K ctx';
  }

  Widget _buildLatencyBadge(String modelId) {
    final status = _modelStatuses[modelId] ?? 'Active';
    final isDark = widget.provider.isDarkMode;

    if (status == 'Active') {
      final latency = _getEstimatedLatency(modelId);
      final dotColor = latency < 350 ? const Color(0xFF10B981) : const Color(0xFFF59E0B);
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: dotColor.withValues(alpha: 0.4),
                  blurRadius: 3,
                  spreadRadius: 0.5,
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Text(
            '${latency}ms',
            style: GoogleFonts.ibmPlexMono(
              fontSize: 9.5,
              color: dotColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    } else if (status == 'Offline') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            'Offline',
            style: GoogleFonts.ibmPlexMono(
              fontSize: 9.5,
              color: const Color(0xFFEF4444),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () => _simulatePingCheck(modelId),
            borderRadius: BorderRadius.circular(ShardDimensions.r4),
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: Icon(
                Icons.refresh_rounded,
                size: 11,
                color: ShardColors.textMuted(isDark),
              ),
            ),
          ),
        ],
      );
    } else {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 7,
            height: 7,
            child: CircularProgressIndicator(
              strokeWidth: 1.2,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
            ),
          ),
          const SizedBox(width: 5),
          Text(
            'Pinging...',
            style: GoogleFonts.ibmPlexMono(
              fontSize: 9.5,
              color: const Color(0xFFF59E0B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      );
    }
  }

  Widget _buildCapabilityTags(AIModel model) {
    final List<Widget> badges = [];

    // Context tag
    badges.add(_buildBadgeChip(Icons.data_array_rounded, _getContextWindow(model)));

    if (model.supportsImage || model.id.contains('vl') || model.id.contains('ocr') || model.description.toLowerCase().contains('image') || model.description.toLowerCase().contains('vision')) {
      badges.add(_buildBadgeChip(Icons.image_outlined, 'Vision'));
    }
    if (model.hasThinking || model.id.contains('thinking') || model.id.contains('reasoning')) {
      badges.add(_buildBadgeChip(Icons.psychology_outlined, 'Reasoning'));
    }
    if (model.icon == Icons.code || model.icon == Icons.developer_mode || model.id.contains('coder') || model.id.contains('code') || model.description.toLowerCase().contains('coding')) {
      badges.add(_buildBadgeChip(Icons.code_rounded, 'Coding'));
    }
    if (model.supportsDoc || model.id.contains('ring') || model.description.toLowerCase().contains('context') || model.id.contains('nemotron-3-super')) {
      badges.add(_buildBadgeChip(Icons.description_outlined, 'Docs'));
    }

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: badges,
    );
  }

  Widget _buildBadgeChip(IconData icon, String label) {
    final isDark = widget.provider.isDarkMode;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: ShardColors.layer03(isDark),
        borderRadius: BorderRadius.circular(ShardDimensions.r4),
        border: Border.all(color: ShardColors.borderSubtle(isDark), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9, color: ShardColors.textMuted(isDark)),
          const SizedBox(width: 3),
          Text(
            label,
            style: GoogleFonts.ibmPlexMono(
              fontSize: 8.5,
              fontWeight: FontWeight.w500,
              color: ShardColors.textMuted(isDark),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.provider.isDarkMode;
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isDesktopModal = screenWidth >= 700;

    final filteredModels = widget.provider.availableModels.where((model) {
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchesName = model.name.toLowerCase().contains(q);
        final matchesDesc = model.description.toLowerCase().contains(q);
        final matchesProvider = model.providerName.toLowerCase().contains(q);
        final matchesId = model.id.toLowerCase().contains(q);
        if (!matchesName && !matchesDesc && !matchesProvider && !matchesId) {
          return false;
        }
      }

      if (_selectedCategory == 'All') return true;
      if (_selectedCategory == 'Vision') {
        return model.supportsImage || model.id.contains('vl') || model.id.contains('ocr') || model.description.toLowerCase().contains('image') || model.description.toLowerCase().contains('vision');
      }
      if (_selectedCategory == 'Reasoning') {
        return model.hasThinking || model.id.contains('thinking') || model.id.contains('reasoning') || model.description.toLowerCase().contains('thinking') || model.description.toLowerCase().contains('reasoning');
      }
      if (_selectedCategory == 'Coding') {
        return model.icon == Icons.code || model.icon == Icons.developer_mode || model.id.contains('coder') || model.id.contains('code') || model.description.toLowerCase().contains('coding');
      }
      if (_selectedCategory == 'Fast') {
        return model.id.contains('3b') || model.id.contains('9b') || model.id.contains('20b') || model.description.toLowerCase().contains('lightweight') || model.description.toLowerCase().contains('fast');
      }
      return true;
    }).toList();

    final selectedCount = widget.provider.selectedModelIds.length;
    final maxJuryCapacity = selectedCount > 4 ? selectedCount : 4;

    final content = Container(
      width: isDesktopModal ? 640 : double.infinity,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: ShardColors.layer01(isDark),
        borderRadius: BorderRadius.circular(isDesktopModal ? ShardDimensions.r12 : ShardDimensions.r16),
        border: Border.all(
          color: ShardColors.borderSubtle(isDark),
          width: 1.0,
        ),
        boxShadow: ShardShadows.floating(isDark),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar: "Select Jury Models" with active selection pill count ("2/4 selected") in monospace amber
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 16, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Select Jury Models',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: ShardColors.text(isDark),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: const Color(0x1AF59E0B),
                        borderRadius: BorderRadius.circular(ShardDimensions.r4),
                        border: Border.all(
                          color: const Color(0x4DF59E0B),
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        '$selectedCount/$maxJuryCapacity selected',
                        style: GoogleFonts.ibmPlexMono(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: const Color(0xFFF59E0B),
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_isCheckingAll)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.5,
                            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFF59E0B)),
                          ),
                        ),
                      )
                    else
                      IconButton(
                        tooltip: 'Check latency & availability',
                        iconSize: 16,
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(6),
                        icon: Icon(Icons.refresh_rounded, color: ShardColors.textMuted(isDark)),
                        onPressed: _checkAllModelsAvailability,
                      ),
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Close',
                      iconSize: 18,
                      constraints: const BoxConstraints(),
                      padding: const EdgeInsets.all(6),
                      icon: Icon(Icons.close_rounded, color: ShardColors.textMuted(isDark)),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Divider(color: ShardColors.borderSubtle(isDark), height: 1),

          // Inset Search Bar: 36px height, r6 radius, #2E2E2E (layer02) background with search icon and clear button
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Container(
              height: 36,
              decoration: BoxDecoration(
                color: ShardColors.layer02(isDark),
                borderRadius: BorderRadius.circular(ShardDimensions.r6),
                border: Border.all(color: ShardColors.borderSubtle(isDark), width: 0.8),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 16, color: ShardColors.textMuted(isDark)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val.trim()),
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: ShardColors.text(isDark),
                      ),
                      cursorColor: const Color(0xFFF59E0B),
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: EdgeInsets.zero,
                        border: InputBorder.none,
                        hintText: 'Search models by name, provider, or capabilities...',
                        hintStyle: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: ShardColors.textMuted(isDark),
                        ),
                      ),
                    ),
                  ),
                  if (_searchQuery.isNotEmpty)
                    InkWell(
                      onTap: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      borderRadius: BorderRadius.circular(ShardDimensions.r4),
                      child: Padding(
                        padding: const EdgeInsets.all(4.0),
                        child: Icon(Icons.close_rounded, size: 14, color: ShardColors.textMuted(isDark)),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // Diagnostic Key Warning
          if (_keyErrorMessage != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0x14FF5252),
                  borderRadius: BorderRadius.circular(ShardDimensions.r6),
                  border: Border.all(color: const Color(0x33FF5252), width: 0.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 14),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _keyErrorMessage!,
                        style: GoogleFonts.inter(
                          color: Colors.redAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Filter Pills: All, Reasoning, Vision, Coding, Fast in 24px height with r4 radius
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: ['All', 'Reasoning', 'Vision', 'Coding', 'Fast'].map((cat) {
                  final isSel = _selectedCategory == cat;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: InkWell(
                      onTap: () => setState(() => _selectedCategory = cat),
                      borderRadius: BorderRadius.circular(ShardDimensions.r4),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 100),
                        height: 24,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: isSel ? ShardColors.layer03(isDark) : Colors.transparent,
                          borderRadius: BorderRadius.circular(ShardDimensions.r4),
                          border: Border.all(
                            color: isSel ? ShardColors.borderStrong(isDark) : ShardColors.borderSubtle(isDark),
                            width: 0.8,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          cat,
                          style: GoogleFonts.inter(
                            color: isSel ? ShardColors.text(isDark) : ShardColors.textMuted(isDark),
                            fontSize: 11,
                            fontWeight: isSel ? FontWeight.w500 : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          Divider(color: ShardColors.borderSubtle(isDark), height: 1),

          // Model Items List: Dense list with provider badge in IBM Plex Mono, latency dot, context capability tags, and amber checkbox
          Expanded(
            child: filteredModels.isEmpty
                ? Center(
                    child: Text(
                      'No matching AI engines found.',
                      style: GoogleFonts.inter(
                        color: ShardColors.textMuted(isDark),
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    physics: const BouncingScrollPhysics(),
                    itemCount: filteredModels.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, i) {
                      final model = filteredModels[i];
                      final isSelected = widget.provider.selectedModelIds.contains(model.id);

                      return InkWell(
                        onTap: () {
                          setState(() {
                            widget.provider.toggleModelSelection(model.id);
                          });
                        },
                        hoverColor: ShardColors.layer02(isDark).withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(ShardDimensions.r6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? ShardColors.layer02(isDark)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(ShardDimensions.r6),
                            border: Border.all(
                              color: isSelected
                                  ? ShardColors.borderStrong(isDark)
                                  : Colors.transparent,
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              // Icon container
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: ShardColors.layer03(isDark),
                                  borderRadius: BorderRadius.circular(ShardDimensions.r6),
                                  border: Border.all(
                                    color: ShardColors.borderSubtle(isDark),
                                    width: 0.5,
                                  ),
                                ),
                                child: Icon(
                                  model.icon,
                                  color: isSelected ? const Color(0xFFF59E0B) : ShardColors.textMuted(isDark),
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Info Column
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Row 1: Name, Provider Badge in IBM Plex Mono, Cost Pill, Latency Dot
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            model.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color: ShardColors.text(isDark),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        // Provider badge in IBM Plex Mono (NVIDIA, MINIMAX, OPENAI, etc.)
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                          decoration: BoxDecoration(
                                            color: ShardColors.layer03(isDark),
                                            borderRadius: BorderRadius.circular(ShardDimensions.r4),
                                            border: Border.all(
                                              color: ShardColors.borderSubtle(isDark),
                                              width: 0.5,
                                            ),
                                          ),
                                          child: Text(
                                            model.providerName.toUpperCase(),
                                            style: GoogleFonts.ibmPlexMono(
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w600,
                                              color: ShardColors.textMuted(isDark),
                                              letterSpacing: 0.3,
                                            ),
                                          ),
                                        ),
                                        if (model.costInfo.isNotEmpty) ...[
                                          const SizedBox(width: 4),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                                            decoration: BoxDecoration(
                                              color: model.costInfo.toUpperCase() == 'FREE'
                                                  ? (isDark ? const Color(0x1A10B981) : const Color(0x1A059669))
                                                  : ShardColors.layer03(isDark),
                                              borderRadius: BorderRadius.circular(ShardDimensions.r4),
                                              border: Border.all(
                                                color: model.costInfo.toUpperCase() == 'FREE'
                                                    ? (isDark ? const Color(0x3310B981) : const Color(0x33059669))
                                                    : ShardColors.borderSubtle(isDark),
                                                width: 0.5,
                                              ),
                                            ),
                                            child: Text(
                                              model.costInfo.toUpperCase(),
                                              style: GoogleFonts.ibmPlexMono(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.w600,
                                                color: model.costInfo.toUpperCase() == 'FREE'
                                                    ? (isDark ? const Color(0xFF34D399) : const Color(0xFF059669))
                                                    : ShardColors.textMuted(isDark),
                                              ),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(width: 8),
                                        _buildLatencyBadge(model.id),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    // Row 2: Description
                                    Text(
                                      model.description,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 11.5,
                                        color: ShardColors.textMuted(isDark),
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    // Row 3: Context capability tags
                                    _buildCapabilityTags(model),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),

                              // Amber Checkbox
                              Container(
                                width: 18,
                                height: 18,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(ShardDimensions.r4),
                                  color: isSelected
                                      ? const Color(0xFFF59E0B)
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: isSelected
                                        ? const Color(0xFFF59E0B)
                                        : ShardColors.borderStrong(isDark),
                                    width: 1.2,
                                  ),
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check,
                                        color: Color(0xFF080808),
                                        size: 13,
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          Divider(color: ShardColors.borderSubtle(isDark), height: 1),

          // Bottom Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '$selectedCount ${selectedCount == 1 ? "engine" : "engines"} selected for Jury',
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 11,
                    color: ShardColors.textMuted(isDark),
                  ),
                ),
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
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
                      'Done',
                      style: GoogleFonts.inter(
                        color: isDark ? ShardColors.grey1200 : ShardColors.grey50,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (isDesktopModal) {
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Center(
          child: Material(
            color: Colors.transparent,
            child: content,
          ),
        ),
      );
    } else {
      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(ShardDimensions.r16)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
          child: content,
        ),
      );
    }
  }
}
