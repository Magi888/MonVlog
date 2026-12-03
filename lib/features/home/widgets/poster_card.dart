import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/theme.dart';
import '../../../data/models/video_item.dart';
import '../../../platform/youtube_intent.dart';

/// Netflix-dark continue-watching style content card.
///
/// Shared by TV/PC shelves and phone Watch / channel shelves:
/// dark rounded surface, inset 16:9 thumbnail, primary title + muted channel.
class PosterCard extends StatefulWidget {
  const PosterCard({
    super.key,
    required this.item,
    this.autofocus = false,
    this.dense = false,
  });

  final VideoItem item;
  final bool autofocus;

  /// Compact sizing for phone Watch / channel browse rails.
  final bool dense;

  /// Cross-axis height for a horizontal [ListView] that hosts this card.
  static double shelfHeight({required bool dense}) => dense ? 172 : 236;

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
    final dense = widget.dense;
    final highlight = _focused || _hovered;
    final scale = highlight ? (dense ? 1.03 : 1.06) : 1.0;
    final width = dense ? 196.0 : 280.0;
    final radius = dense ? 10.0 : 12.0;
    final mediaInset = dense ? 6.0 : 8.0;
    final mediaRadius = dense ? 6.0 : 8.0;
    final titleSize = dense ? 12.0 : 14.0;
    final subtitleSize = dense ? 11.0 : 12.0;
    final border = highlight
        ? Border.all(color: MonVlogTheme.focusRing, width: dense ? 2 : 3)
        : Border.all(color: Colors.transparent, width: dense ? 2 : 3);
    final thumbBorder = highlight
        ? Border.all(color: MonVlogTheme.brandRed, width: dense ? 1.5 : 2)
        : null;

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
              width: width,
              decoration: BoxDecoration(
                border: border,
                borderRadius: BorderRadius.circular(radius),
                color: MonVlogTheme.surface,
                boxShadow: highlight
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.55),
                          blurRadius: dense ? 12 : 18,
                          offset: Offset(0, dense ? 5 : 8),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      mediaInset,
                      mediaInset,
                      mediaInset,
                      0,
                    ),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 140),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(mediaRadius),
                        border: thumbBorder,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          mediaRadius - (thumbBorder != null ? 1 : 0),
                        ),
                        child: AspectRatio(
                          aspectRatio: 16 / 9,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CachedNetworkImage(
                                imageUrl: widget.item.thumbnailUrl,
                                fit: BoxFit.cover,
                                placeholder: (_, __) => Container(
                                  color: MonVlogTheme.bg,
                                  alignment: Alignment.center,
                                  child: Icon(
                                    Icons.movie_outlined,
                                    color: MonVlogTheme.muted,
                                    size: dense ? 28 : 40,
                                  ),
                                ),
                                errorWidget: (_, __, ___) => Container(
                                  color: MonVlogTheme.bg,
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.broken_image_outlined,
                                    color: MonVlogTheme.muted,
                                  ),
                                ),
                              ),
                              if (widget.item.durationLabel.isNotEmpty)
                                Positioned(
                                  right: dense ? 6 : 8,
                                  bottom: dense ? 6 : 8,
                                  child: Container(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: dense ? 5 : 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.82,
                                      ),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                    child: Text(
                                      widget.item.durationLabel,
                                      style: GoogleFonts.manrope(
                                        color: Colors.white,
                                        fontSize: dense ? 11 : 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      dense ? 10 : 12,
                      dense ? 8 : 10,
                      dense ? 10 : 12,
                      dense ? 10 : 12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            fontSize: titleSize,
                            fontWeight: FontWeight.w700,
                            color: MonVlogTheme.onBg,
                          ),
                        ),
                        SizedBox(height: dense ? 2 : 3),
                        Text(
                          widget.item.channelName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.manrope(
                            fontSize: subtitleSize,
                            fontWeight: FontWeight.w500,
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
