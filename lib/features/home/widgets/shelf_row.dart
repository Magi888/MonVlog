import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../app/theme.dart';
import '../../../data/models/shelf.dart';
import 'poster_card.dart';

class ShelfRow extends StatelessWidget {
  const ShelfRow({
    super.key,
    required this.shelf,
    this.autofocusFirst = false,
  });

  final Shelf shelf;
  final bool autofocusFirst;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(36, 0, 48, 12),
            child: Text(
              shelf.title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: MonVlogTheme.onBg,
              ),
            ),
          ),
          SizedBox(
            height: 240,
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
                padding: const EdgeInsets.symmetric(horizontal: 36),
                itemCount: shelf.items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (context, index) {
                  return PosterCard(
                    item: shelf.items[index],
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
