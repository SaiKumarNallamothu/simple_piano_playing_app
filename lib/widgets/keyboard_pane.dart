import 'package:flutter/material.dart';

import '../theme/piano_theme.dart';
import 'keyboard_navigator.dart';
import 'keyboard_viewport.dart';
import 'piano_keyboard_row.dart';

/// A keyboard with its navigator strip and, in Dual Player mode, the player's
/// name. [flipped] turns all of it to face a player on the opposite side.
class KeyboardPane extends StatelessWidget {
  const KeyboardPane({
    super.key,
    required this.viewport,
    required this.whiteKeyWidth,
    required this.showLabels,
    this.canScroll = true,
    this.onScroll,
    this.player,
    this.playerColor,
    this.flipped = false,
  });

  final KeyboardViewport viewport;
  final double whiteKeyWidth;
  final bool showLabels;
  final bool canScroll;
  final VoidCallback? onScroll;
  final String? player;
  final Color? playerColor;
  final bool flipped;

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: flipped ? 2 : 0,
      child: Column(
        children: [
          Container(
            height: KeyboardNavigator.height,
            color: PianoTheme.surfaceDark,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                if (player != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Text(
                      player!,
                      style: PianoTheme.labelSans.copyWith(fontSize: 12, color: playerColor),
                    ),
                  ),
                Expanded(
                  child: KeyboardNavigator(
                    viewport: viewport,
                    enabled: canScroll,
                    onScroll: onScroll,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: PianoKeyboardRow(
              viewport: viewport,
              whiteKeyWidth: whiteKeyWidth,
              showLabels: showLabels,
            ),
          ),
        ],
      ),
    );
  }
}
