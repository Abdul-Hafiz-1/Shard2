import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/shard_style.dart';
import '../providers/chat_provider.dart';
import '../models/ai_model.dart';
import '../services/openrouter_service.dart';
import 'glass_container.dart';

class ModelMultiSelector extends StatefulWidget {
  final ChatProvider provider;

  const ModelMultiSelector({Key? key, required this.provider}) : super(key: key);

  @override
  State<ModelMultiSelector> createState() => _ModelMultiSelectorState();
}

class _ModelMultiSelectorState extends State<ModelMultiSelector> {
  String _selectedCategory = 'All';
  final Map<String, String> _modelStatuses = {};
  bool _isCheckingAll = false;
  String? _keyErrorMessage;
  Set<String> _onlineModelIds = {};

  @override
  void initState() {
    super.initState();
    _checkAllModelsAvailability();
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
      // Simulation mode: all models are active and available offline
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

    // Verify key status on OpenRouter API
    final statusCode = await OpenRouterService.checkApiKeyStatus(key);
    if (statusCode == 403 || statusCode == 401) {
      if (mounted) {
        setState(() {
          _keyErrorMessage = 'API key is unauthorized or invalid (HTTP $statusCode). Access denied.';
          for (var model in widget.provider.availableModels) {
            _modelStatuses[model.id] = 'Offline';
          }
          _isCheckingAll = false;
        });
      }
      return;
    }

    // Key is authorized (200) or general network error (fallback to online list)
    final onlineIds = await OpenRouterService.fetchOnlineModelIds(apiKey: key);
    _onlineModelIds = onlineIds;

    if (mounted) {
      setState(() {
        for (var model in widget.provider.availableModels) {
          if (onlineIds.isEmpty) {
            // Failed to fetch model list (possibly rate limit or network issue),
            // fallback to showing predefined free/default models as active.
            _modelStatuses[model.id] = 'Active';
          } else {
            // Precise matching: is this model currently deployed and online on OpenRouter?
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
      await Future.delayed(const Duration(milliseconds: 600));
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
          _keyErrorMessage = 'API key is unauthorized or invalid (HTTP $statusCode). Access denied.';
          for (var model in widget.provider.availableModels) {
            _modelStatuses[model.id] = 'Offline';
          }
        });
      }
      return;
    }

    final onlineIds = await OpenRouterService.fetchOnlineModelIds(apiKey: key);
    _onlineModelIds = onlineIds;

    if (mounted) {
      setState(() {
        if (onlineIds.isEmpty) {
          _modelStatuses[modelId] = 'Active'; // Fallback
        } else {
          _modelStatuses[modelId] = onlineIds.contains(modelId) ? 'Active' : 'Offline';
        }
      });
    }
  }

  Widget _buildStatusIndicator(String modelId) {
    final status = _modelStatuses[modelId] ?? 'Active';
    final isDark = widget.provider.isDarkMode;

    if (status == 'Active') {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Active',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Colors.green,
              fontWeight: FontWeight.w600,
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
              color: Colors.redAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Offline',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: Colors.redAccent,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () => _simulatePingCheck(modelId),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(2.0),
              child: Icon(
                Icons.refresh_rounded,
                size: 12,
                color: ShardColors.textMuted(isDark),
              ),
            ),
          ),
        ],
      );
    } else {
      // Checking
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(
            width: 8,
            height: 8,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFBBF24)), // Warm gold spinner
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Checking...',
            style: GoogleFonts.inter(
              fontSize: 10,
              color: const Color(0xFFFBBF24),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }
  }

  Widget _buildFileCompatibilityBadges(AIModel model) {
    final List<Widget> badges = [];

    // Vision Models (📸 Images)
    if (model.supportsImage || model.id.contains('vl') || model.id.contains('ocr') || model.description.toLowerCase().contains('image') || model.description.toLowerCase().contains('vision')) {
      badges.add(
        _buildBadgeChip(Icons.image_rounded, 'Image', Colors.blueAccent),
      );
    }
    // Video Models (🎥 Video)
    if (model.supportsVideo || model.description.toLowerCase().contains('video') || model.description.toLowerCase().contains('multimodal')) {
      badges.add(
        _buildBadgeChip(Icons.video_collection_rounded, 'Video', Colors.redAccent),
      );
    }
    // Large Context Document Models (📄 Docs)
    if (model.supportsDoc || model.id.contains('ring') || model.description.toLowerCase().contains('context') || model.id.contains('nemotron-3-super')) {
      badges.add(
        _buildBadgeChip(Icons.description_rounded, 'Doc', Colors.amber),
      );
    }

    if (badges.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 6.0),
      child: Wrap(
        spacing: 6,
        runSpacing: 4,
        children: badges,
      ),
    );
  }

  Widget _buildBadgeChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.2), width: 0.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 8.5,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.provider.isDarkMode;

    final filteredModels = widget.provider.availableModels.where((model) {
      if (_selectedCategory == 'All') return true;
      if (_selectedCategory == 'Vision (VL)') {
        return model.supportsImage || model.id.contains('vl') || model.id.contains('ocr') || model.description.toLowerCase().contains('image') || model.description.toLowerCase().contains('vision');
      }
      if (_selectedCategory == 'Deep Thinking') {
        return model.hasThinking || model.id.contains('thinking') || model.id.contains('reasoning') || model.description.toLowerCase().contains('thinking') || model.description.toLowerCase().contains('reasoning');
      }
      if (_selectedCategory == 'Coding Expert') {
        return model.icon == Icons.code || model.icon == Icons.developer_mode || model.icon == Icons.integration_instructions_outlined || model.id.contains('coder') || model.id.contains('code') || model.description.toLowerCase().contains('coding') || model.description.toLowerCase().contains('scripting');
      }
      if (_selectedCategory == 'Fast & Snappy') {
        return model.id.contains('3b') || model.id.contains('9b') || model.id.contains('20b') || model.description.toLowerCase().contains('lightweight') || model.description.toLowerCase().contains('fast') || model.description.toLowerCase().contains('snappy');
      }
      return true;
    }).toList();

    return GlassContainer(
      blur: 40.0,
      borderRadius: 24.0,
      color: ShardColors.sidebarBackground(isDark).withOpacity(0.95),
      borderColor: ShardColors.border(isDark),
      padding: EdgeInsets.zero,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag Handle Bar
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: ShardColors.textMuted(isDark).withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            
            // Header Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Select Models',
                          style: ShardTextStyles.headlineLgMobile(context).copyWith(
                            color: ShardColors.text(isDark),
                            fontSize: 22,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Choose the intelligence engines for your current concurrent session.',
                          style: ShardTextStyles.bodySm(context).copyWith(
                            color: ShardColors.textMuted(isDark),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_isCheckingAll)
                    const Padding(
                      padding: EdgeInsets.only(left: 12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.0,
                          valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFBBF24)),
                        ),
                      ),
                    )
                  else
                    IconButton(
                      tooltip: 'Refresh all model statuses',
                      icon: Icon(Icons.refresh_rounded, color: ShardColors.accentPlus(isDark), size: 20),
                      onPressed: _checkAllModelsAvailability,
                    ),
                ],
              ),
            ),

            // Diagnostic Key Error Box (403 errors and similar)
            if (_keyErrorMessage != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 4.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.redAccent.withOpacity(0.08),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.redAccent.withOpacity(0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: Colors.redAccent, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _keyErrorMessage!,
                          style: GoogleFonts.inter(
                            color: Colors.redAccent,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Categorization segment tabs
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 8.0),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: ['All', 'Vision (VL)', 'Deep Thinking', 'Coding Expert', 'Fast & Snappy'].map((cat) {
                    final isSel = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _selectedCategory = cat;
                          });
                        },
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel 
                                ? ShardColors.accentPlus(isDark).withOpacity(0.15)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSel
                                  ? ShardColors.accentPlus(isDark)
                                  : ShardColors.border(isDark),
                            ),
                          ),
                          child: Text(
                            cat,
                            style: GoogleFonts.inter(
                              color: isSel ? ShardColors.accentPlus(isDark) : ShardColors.textMuted(isDark),
                              fontSize: 12,
                              fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),

            const SizedBox(height: 12),
            
            // Models List
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.42,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: filteredModels.map((model) {
                    final isSelected = widget.provider.selectedModelIds.contains(model.id);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            widget.provider.toggleModelSelection(model.id);
                          });
                        },
                        borderRadius: BorderRadius.circular(16.0),
                        child: Container(
                          padding: const EdgeInsets.all(16.0),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16.0),
                            color: isSelected 
                                ? model.color.withOpacity(0.1) 
                                : ShardColors.cardBackground(isDark).withOpacity(0.4),
                            border: Border.all(
                              color: isSelected 
                                  ? model.color.withOpacity(0.4) 
                                  : ShardColors.border(isDark),
                              width: 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              // Icon avatar container
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isSelected 
                                      ? model.color.withOpacity(0.2) 
                                      : ShardColors.sidebarBackground(isDark),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  model.icon,
                                  color: isSelected ? model.color : ShardColors.textMuted(isDark),
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 16),
                              
                              // Text descriptors
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          model.name,
                                          style: ShardTextStyles.headlineMd(context).copyWith(
                                            color: isSelected ? model.color : ShardColors.text(isDark),
                                            fontSize: 15,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        // Creator capsule badge
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: isDark ? const Color(0xFF27272A) : const Color(0xFFE4E4E7),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(
                                              color: ShardColors.border(isDark),
                                              width: 0.5,
                                            ),
                                          ),
                                          child: Text(
                                            model.providerName.toUpperCase(),
                                            style: GoogleFonts.inter(
                                              fontSize: 8,
                                              fontWeight: FontWeight.w700,
                                              color: ShardColors.text(isDark).withOpacity(0.8),
                                            ),
                                          ),
                                        ),
                                        if (isSelected) ...[
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: model.color.withOpacity(0.2),
                                              borderRadius: BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'ACTIVE',
                                              style: ShardTextStyles.labelCaps(context).copyWith(
                                                fontSize: 8,
                                                color: model.color,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      model.description,
                                      style: ShardTextStyles.bodySm(context).copyWith(
                                        fontSize: 12,
                                        color: ShardColors.textMuted(isDark),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _buildStatusIndicator(model.id),
                                        _buildFileCompatibilityBadges(model),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              
                              // Check indicator circle
                              Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected ? ShardColors.accentPlus(isDark) : Colors.transparent,
                                  border: Border.all(
                                    color: isSelected ? ShardColors.accentPlus(isDark) : ShardColors.border(isDark),
                                    width: 2.0,
                                  ),
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.white,
                                        size: 14,
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            
            // Bottom Action confirmation button
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: InkWell(
                onTap: () => Navigator.of(context).pop(),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 56,
                  width: double.infinity,
                  decoration: BoxDecoration(
                     color: ShardColors.text(isDark),
                     borderRadius: BorderRadius.circular(12),
                     boxShadow: [
                       BoxShadow(
                         color: ShardColors.text(isDark).withOpacity(0.1),
                         blurRadius: 16,
                         offset: const Offset(0, 8),
                       ),
                     ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'CONFIRM SELECTION',
                    style: ShardTextStyles.button(context).copyWith(
                      color: ShardColors.background(isDark),
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
