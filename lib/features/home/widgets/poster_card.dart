import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../data/models/video_item.dart';
import '../../../platform/youtube_intent.dart';

class PosterCard extends StatefulWidget {
  const PosterCard({
    super.key,
    required this.item,
    this.autofocus = false,
  });

  final VideoItem item;
  final bool autofocus;

  @override
  State<PosterCard> createState() => _PosterCardState();
}

class _PosterCardState extends State<PosterCard> {
  bool _focused = false;
  bool _hovered = false;

  void _onActivate() {
    context.push('/detail', extra: widget.item);
  }

  Future<void> _onLongSelect() async {
    await YoutubeIntent.openWatchUrl(widget.item.id);
  }

  @override
  Widget build(BuildContext context) {
    final highlight = _focused || _hovered;
    final scale = highlight ? 1.06 : 1.0;
    final border = highlight
        ? Border.all(color: MonVlogTheme.focusRing, width: 3)
        : Border.all(color: Colors.transparent, width: 3);

    return FocusableActionDetector(
      autofocus: widget.autofocus,
      onShowFocusHighlight: (focused) => setState(() => _focused = focused),
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.select): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: <Type, Action<Intent>>{
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            _onActivate();
            return null;
          },
        ),
      },
      // Mouse hover on PC Chrome mirrors TV focus rings without breaking D-pad.
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: _onActivate,
          onLongPress: _onLongSelect,
          child: AnimatedScale(
            scale: scale,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 280,
              decoration: BoxDecoration(
                border: border,
                borderRadius: BorderRadius.circular(6),
                color: MonVlogTheme.surface,
                boxShadow: highlight
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.55),
                          blurRadius: 18,
                          offset: const Offset(0, 8),
                        ),
                      ]
                    : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: widget.item.thumbnailUrl,
                          fit: BoxFit.cover,
                          placeholder: (_, __) => Container(
                            color: MonVlogTheme.surface,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.movie_outlined,
                              color: MonVlogTheme.muted,
                              size: 40,
                            ),
                          ),
                          errorWidget: (_, __, ___) => Container(
                            color: MonVlogTheme.surface,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.broken_image_outlined,
                              color: MonVlogTheme.muted,
                            ),
                          ),
                        ),
                        if (widget.item.durationLabel.isNotEmpty)
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              color: Colors.black87,
                              child: Text(
                                widget.item.durationLabel,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: MonVlogTheme.onBg,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.item.channelName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: MonVlogTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
