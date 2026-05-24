import 'package:flutter/material.dart';
import '../theme/shard_style.dart';
import '../providers/chat_provider.dart';
import 'glass_container.dart';

class ModelMultiSelector extends StatefulWidget {
  final ChatProvider provider;

  const ModelMultiSelector({Key? key, required this.provider}) : super(key: key);

  @override
  State<ModelMultiSelector> createState() => _ModelMultiSelectorState();
}

class _ModelMultiSelectorState extends State<ModelMultiSelector> {
  @override
  Widget build(BuildContext context) {
    return GlassContainer(
      blur: 40.0,
      borderRadius: 24.0,
      color: ShardColors.obsidianGlass.withOpacity(0.9),
      borderColor: ShardColors.frostBorder,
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
                  color: ShardColors.onSurfaceVariant.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            
            // Header Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Select Models',
                    style: ShardTextStyles.headlineLgMobile(context).copyWith(
                      color: ShardColors.onSurface,
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose the intelligence engines for your current concurrent session.',
                    style: ShardTextStyles.bodySm(context),
                  ),
                ],
              ),
            ),
            
            // Models List
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.45,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: widget.provider.availableModels.map((model) {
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
                        child: GlassContainer(
                          borderRadius: 16.0,
                          color: isSelected 
                              ? model.color.withOpacity(0.1) 
                              : ShardColors.surfaceContainerLow.withOpacity(0.4),
                          borderColor: isSelected 
                              ? model.color.withOpacity(0.4) 
                              : ShardColors.frostBorder,
                          padding: const EdgeInsets.all(16.0),
                          child: Row(
                            children: [
                              // Icon avatar container
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: isSelected 
                                      ? model.color.withOpacity(0.2) 
                                      : ShardColors.surfaceContainerHigh,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  model.icon,
                                  color: isSelected ? model.color : ShardColors.onSurfaceVariant,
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
                                            color: isSelected ? model.color : ShardColors.onSurface,
                                            fontSize: 15,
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
                                      ),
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
                                  color: isSelected ? model.color : Colors.transparent,
                                  border: Border.all(
                                    color: isSelected ? model.color : ShardColors.outlineVariant,
                                    width: 2.0,
                                  ),
                                ),
                                child: isSelected
                                    ? const Icon(
                                        Icons.check,
                                        color: Colors.black,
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
                    color: ShardColors.primary,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: ShardColors.primary.withOpacity(0.2),
                        blurRadius: 16,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'CONFIRM SELECTION',
                    style: ShardTextStyles.button(context).copyWith(
                      color: ShardColors.onPrimary,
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
