import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../app/theme.dart';
import '../../../data/models/shelf.dart';
import 'poster_card.dart';

class ShelfRow extends StatelessWidget {
  const ShelfRow({
    super.key,
    required this.shelf,
    this.autofocusFirst = false,
    this.dense = false,
  });

  final Shelf shelf;
  final bool autofocusFirst;

  /// Phone Watch / compact rails — same continue-watching card, smaller.
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final hPad = dense ? 16.0 : 36.0;
    final titleSize = dense ? 17.0 : 22.0;
    final gap = dense ? 10.0 : 14.0;

    return Padding(
      padding: EdgeInsets.only(bottom: dense ? 22 : 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(hPad, dense ? 4 : 0, dense ? 16 : 48, dense ? 10 : 12),
            child: Text(
              shelf.title,
              style: GoogleFonts.manrope(
                fontSize: titleSize,
                fontWeight: FontWeight.w800,
                color: MonVlogTheme.onBg,
              ),
            ),
          ),
          SizedBox(
            height: PosterCard.shelfHeight(dense: dense),
            // PC Chrome: allow click-drag + trackpad on horizontal rails.
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                  PointerDeviceKind.stylus,
                },
              ),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.symmetric(horizontal: hPad),
                itemCount: shelf.items.length,
                separatorBuilder: (_, __) => SizedBox(width: gap),
                itemBuilder: (context, index) {
                  return PosterCard(
                    item: shelf.items[index],
                    dense: dense,
                    autofocus: autofocusFirst && index == 0,
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
