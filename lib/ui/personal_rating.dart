import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// The same five-star scale on the details page and on rated posters.
class RatingStars extends StatelessWidget {
  final double value;
  final double size;
  const RatingStars(this.value, {super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 1; i <= 5; i++)
        Icon(
          value >= i
              ? Icons.star_rounded
              : value > i - 1
                  ? Icons.star_half_rounded
                  : Icons.star_outline_rounded,
          size: size,
          color: value > i - 1 ? const Color(0xFFF5C518) : YF.textDim,
        ),
    ]);
  }
}

class PersonalRating extends StatefulWidget {
  final double? value;
  final ValueChanged<double?> onChanged;
  const PersonalRating({super.key, required this.value, required this.onChanged});

  @override
  State<PersonalRating> createState() => _PersonalRatingState();
}

class _PersonalRatingState extends State<PersonalRating> {
  static const _size = 32.0;
  double? _preview;
  bool _focused = false;

  double _at(Offset position) => ((position.dx / (_size / 2)).floor() + 1).clamp(1, 10) / 2;

  void _previewRating(double? value) {
    if (_preview != value) setState(() => _preview = value);
  }

  void _adjust(double delta) {
    _previewRating(null);
    final current = widget.value ?? 0.0;
    final next = (current + delta).clamp(0.0, 5.0);
    if (next == current) return;
    widget.onChanged(next == 0 ? null : next);
  }

  String _description(double rating) => rating == 0 ? 'Unrated' : '$rating out of 5';

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
      _adjust(0.5);
    } else if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _adjust(-0.5);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value ?? 0.0;
    final shown = _preview ?? value;
    return Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 8, children: [
      const ExcludeSemantics(child: Text('Your rating', style: TextStyle(fontWeight: FontWeight.w600))),
      Semantics(
        label: 'Your rating',
        slider: true,
        value: _description(value),
        increasedValue: value < 5 ? _description(value + 0.5) : null,
        decreasedValue: value > 0 ? _description(value - 0.5) : null,
        onIncrease: value < 5 ? () => _adjust(0.5) : null,
        onDecrease: value > 0 ? () => _adjust(-0.5) : null,
        child: Focus(
          onFocusChange: (focused) => setState(() => _focused = focused),
          onKeyEvent: _onKey,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              border: _focused ? Border.all(color: Colors.white) : null,
            ),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onHover: (event) => _previewRating(_at(event.localPosition)),
              onExit: (_) => _previewRating(null),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (details) => widget.onChanged(_at(details.localPosition)),
                child: RatingStars(shown, size: _size),
              ),
            ),
          ),
        ),
      ),
      // Reserve space so previewing or saving a rating doesn't move the stars.
      ExcludeSemantics(
        child: Visibility.maintain(
          visible: shown > 0,
          child: Text('$shown / 5', style: const TextStyle(color: YF.textDim)),
        ),
      ),
      SizedBox.square(
        dimension: 32,
        child: widget.value == null
            ? null
            : IconButton(
                tooltip: 'Clear rating',
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => widget.onChanged(null),
              ),
      ),
    ]);
  }
}
