import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:window_manager/window_manager.dart';
import '../theme/shard_style.dart';

class CustomTitleBar extends StatefulWidget implements PreferredSizeWidget {
  final bool isDarkMode;
  const CustomTitleBar({Key? key, required this.isDarkMode}) : super(key: key);

  @override
  State<CustomTitleBar> createState() => _CustomTitleBarState();

  @override
  Size get preferredSize => const Size.fromHeight(ShardDimensions.titlebarHeight);
}

class _CustomTitleBarState extends State<CustomTitleBar> with WindowListener {
  bool _isMaximized = false;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      windowManager.addListener(this);
      _checkMaximizedState();
    }
  }

  @override
  void dispose() {
    if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
      windowManager.removeListener(this);
    }
    super.dispose();
  }

  Future<void> _checkMaximizedState() async {
    try {
      if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
        final max = await windowManager.isMaximized();
        if (mounted) {
          setState(() {
            _isMaximized = max;
          });
        }
      }
    } catch (_) {}
  }

  @override
  void onWindowMaximize() {
    if (mounted) setState(() => _isMaximized = true);
  }

  @override
  void onWindowUnmaximize() {
    if (mounted) setState(() => _isMaximized = false);
  }

  @override
  Widget build(BuildContext context) {
    final bool isDesktopNative = !kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux);
    // On mobile screens (Android/iOS phones), collapse titlebar to conserve vertical space
    if (!kIsWeb && !isDesktopNative) {
      return const SizedBox.shrink();
    }

    final isDark = widget.isDarkMode;
    final bgColor = ShardColors.chassis(isDark);
    final borderColor = ShardColors.borderSubtle(isDark);
    final textColor = ShardColors.text(isDark);

    final titleContent = Row(
      children: [
        // App Icon & Brand Tag
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ShardColors.borderBase(isDark),
                    width: 1.0,
                  ),
                ),
                child: ClipOval(
                  child: Image.asset(
                    'assets/images/shard_logo.png',
                    width: 18,
                    height: 18,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) => Icon(
                      Icons.auto_awesome_rounded,
                      color: ShardColors.accentPlus(isDark),
                      size: 11,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Shard',
                style: GoogleFonts.inter(
                  color: textColor,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  letterSpacing: -0.2,
                ),
              ),
            ],
          ),
        ),

        // A small, centered context label keeps chrome out of the way.
        Expanded(
          child: Center(
            child: Text(
              'New chat',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: textColor,
              ),
            ),
          ),
        ),

        // Window controls or Web status indicators
        if (isDesktopNative) ...[
          _WindowControlButton(
            icon: Icons.remove,
            hoverColor: isDark ? const Color(0x1FFFFFFF) : const Color(0x0D000000),
            onTap: () => windowManager.minimize(),
            isDark: isDark,
          ),
          _WindowControlButton(
            icon: _isMaximized ? Icons.filter_none_rounded : Icons.crop_square_rounded,
            iconSize: 12,
            hoverColor: isDark ? const Color(0x1FFFFFFF) : const Color(0x0D000000),
            onTap: () async {
              bool max = await windowManager.isMaximized();
              if (max) {
                await windowManager.unmaximize();
              } else {
                await windowManager.maximize();
              }
              _checkMaximizedState();
            },
            isDark: isDark,
          ),
          _WindowControlButton(
            icon: Icons.close_rounded,
            iconSize: 15,
            hoverColor: const Color(0xFFE81123),
            hoverIconColor: Colors.white,
            onTap: () => windowManager.close(),
            isDark: isDark,
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.only(right: 14.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Color(0xFF10B981),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'READY',
                  style: GoogleFonts.ibmPlexMono(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: ShardColors.textMuted(isDark),
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    return Container(
      height: ShardDimensions.titlebarHeight,
      decoration: BoxDecoration(
        color: bgColor,
        border: Border(
          bottom: BorderSide(color: borderColor, width: 1),
        ),
      ),
      child: isDesktopNative ? DragToMoveArea(child: titleContent) : titleContent,
    );
  }
}

class _WindowControlButton extends StatefulWidget {
  final IconData icon;
  final double iconSize;
  final Color hoverColor;
  final Color? hoverIconColor;
  final VoidCallback onTap;
  final bool isDark;

  const _WindowControlButton({
    Key? key,
    required this.icon,
    this.iconSize = 14,
    required this.hoverColor,
    this.hoverIconColor,
    required this.onTap,
    required this.isDark,
  }) : super(key: key);

  @override
  State<_WindowControlButton> createState() => _WindowControlButtonState();
}

class _WindowControlButtonState extends State<_WindowControlButton> {
  bool _isHovering = false;

  @override
  Widget build(BuildContext context) {
    final iconColor = _isHovering && widget.hoverIconColor != null
        ? widget.hoverIconColor!
        : ShardColors.textMuted(widget.isDark);

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovering = true),
      onExit: (_) => setState(() => _isHovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 100),
          width: 44,
          height: ShardDimensions.titlebarHeight,
          color: _isHovering ? widget.hoverColor : Colors.transparent,
          alignment: Alignment.center,
          child: Icon(
            widget.icon,
            size: widget.iconSize,
            color: iconColor,
          ),
        ),
      ),
    );
  }
}
