import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_card_swiper/flutter_card_swiper.dart';
import 'package:homizi/core/l10n/translate.dart';
import 'package:homizi/core/motion/flutter_test_env.dart';
import 'package:homizi/core/motion/homizi_motion.dart';
import 'package:homizi/core/theme/homizi_colors.dart';
import 'package:homizi/core/widgets/state_views.dart';
import 'package:homizi/features/roommates/finder/finder_models.dart';
import 'package:homizi/features/roommates/finder/roommate_ask.dart';
import 'package:homizi/features/roommates/finder/roommate_deck_card.dart';

/// Full-screen roommate deck. Same card and gestures as the property
/// best-matches deck: right is interested, left is skip, up on the photo
/// is later.
class RoommateSwipeDeck extends StatefulWidget {
  const RoommateSwipeDeck({
    required this.people,
    required this.requirements,
    required this.ask,
    required this.requirementsSaved,
    required this.noPeople,
    required this.onSkip,
    required this.onLater,
    required this.onInterested,
    required this.onOpen,
    required this.onReview,
    required this.onPreferences,
    this.viewerCity = '',
    this.onUndo,
    super.key,
  });

  final List<FinderPerson> people;
  final FinderRequirements requirements;
  final RoommateAsk ask;
  final bool requirementsSaved;
  final bool noPeople;
  final Future<void> Function(FinderPerson person) onSkip;
  final Future<void> Function(FinderPerson person) onLater;
  final Future<void> Function(FinderPerson person) onInterested;
  final ValueChanged<FinderPerson> onOpen;
  final VoidCallback onReview;
  final VoidCallback onPreferences;
  final String viewerCity;

  /// Brings a skipped person back to the top of the deck.
  final ValueChanged<FinderPerson>? onUndo;

  @override
  State<RoommateSwipeDeck> createState() => _RoommateSwipeDeckState();
}

enum _Move { skip, later, interested }

class _RoommateSwipeDeckState extends State<RoommateSwipeDeck>
    with SingleTickerProviderStateMixin {
  final _focus = FocusNode();
  final _scroll = ScrollController();
  late final AnimationController _motion;
  var _dx = 0.0;
  var _dy = 0.0;
  var _busy = false;
  var _fromPhoto = false;
  var _origin = Offset.zero;

  // flutter_card_swiper deck. The swiper keeps its own index over a frozen
  // copy of the people, so a swipe animates out before the list shrinks.
  final _swiper = CardSwiperController();
  var _cards = <FinderPerson>[];
  var _top = 0;
  var _generation = 0;
  var _pending = 0;
  var _canUndo = false;
  FinderPerson? _lastSkipped;
  var _skipGeneration = -1;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focus.requestFocus();
      }
    });
  }

  @override
  void didUpdateWidget(covariant RoommateSwipeDeck oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncCards();
    final previous = oldWidget.people.isEmpty
        ? null
        : oldWidget.people.first.id;
    final next = widget.people.isEmpty ? null : widget.people.first.id;
    if (previous != next && _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  /// Keeps the frozen copy while it still agrees with [RoommateSwipeDeck.people].
  /// Anything else (filters, Review again) starts a fresh deck.
  void _syncCards() {
    if (_pending > 0) {
      return;
    }
    final rest = [for (final person in _cards.skip(_top)) person.id];
    final next = [for (final person in widget.people) person.id];
    if (_sameIds(rest, next)) {
      return;
    }
    if (rest.isNotEmpty && next.isNotEmpty && rest.first == next.first) {
      // Same person on top (a reload or re-rank behind it): keep the swiped
      // history so Undo and the swipe position survive.
      _cards = [..._cards.take(_top), ...widget.people];
      return;
    }
    _cards = [...widget.people];
    _top = 0;
    _generation++;
    // Undo of the last skip still works after a reload; it then goes
    // through onUndo directly instead of the swiper's history.
    _canUndo = _canUndo && _lastSkipped != null;
  }

  static bool _sameIds(List<String> a, List<String> b) {
    if (a.length != b.length) {
      return false;
    }
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) {
        return false;
      }
    }
    return true;
  }

  bool get _swipes => !homiziUnderFlutterTest && !homiziReduceMotion(context);

  bool _onSwiped(int previous, int? current, CardSwiperDirection direction) {
    if (previous < 0 || previous >= _cards.length) {
      return true;
    }
    final person = _cards[previous];
    setState(() {
      _top = current ?? _cards.length;
      _canUndo = direction == CardSwiperDirection.left && widget.onUndo != null;
      if (_canUndo) {
        _lastSkipped = person;
        _skipGeneration = _generation;
      }
    });
    final Future<void> done;
    if (direction == CardSwiperDirection.right) {
      done = widget.onInterested(person);
    } else if (direction == CardSwiperDirection.top) {
      done = widget.onLater(person);
    } else {
      done = widget.onSkip(person);
    }
    _pending++;
    unawaited(
      done.whenComplete(() {
        _pending--;
        if (mounted) {
          setState(_syncCards);
          _focus.requestFocus();
        }
      }),
    );
    return true;
  }

  void _undo() {
    final person = _lastSkipped;
    final undo = widget.onUndo;
    if (person == null || undo == null) {
      return;
    }
    if (_skipGeneration == _generation) {
      _swiper.undo();
      return;
    }
    setState(() {
      _canUndo = false;
      _lastSkipped = null;
    });
    undo(person);
  }

  bool _onUndone(int? previous, int restored, CardSwiperDirection direction) {
    final undo = widget.onUndo;
    if (undo == null ||
        direction != CardSwiperDirection.left ||
        restored < 0 ||
        restored >= _cards.length) {
      return false;
    }
    setState(() {
      _top = restored;
      _canUndo = false;
      _lastSkipped = null;
    });
    _pending++;
    undo(_cards[restored]);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pending--;
      if (mounted) {
        setState(_syncCards);
      }
    });
    return true;
  }

  @override
  void dispose() {
    unawaited(_swiper.dispose());
    _motion.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  FinderPerson? get _current =>
      widget.people.isEmpty ? null : widget.people.first;

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent || _busy) {
      return KeyEventResult.ignored;
    }
    if (_swipes) {
      final direction = switch (event.logicalKey) {
        LogicalKeyboardKey.arrowRight => CardSwiperDirection.right,
        LogicalKeyboardKey.arrowLeft => CardSwiperDirection.left,
        LogicalKeyboardKey.arrowUp => CardSwiperDirection.top,
        _ => null,
      };
      if (direction == null) {
        return KeyEventResult.ignored;
      }
      _swiper.swipe(direction);
      return KeyEventResult.handled;
    }
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowRight:
        unawaited(_commit(_Move.interested));
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowLeft:
        unawaited(_commit(_Move.skip));
        return KeyEventResult.handled;
      case LogicalKeyboardKey.arrowUp:
        unawaited(_commit(_Move.later));
        return KeyEventResult.handled;
      default:
        return KeyEventResult.ignored;
    }
  }

  void _pointerDown(PointerDownEvent event) {
    if (_busy) {
      return;
    }
    _origin = event.position;
    _fromPhoto = false;
  }

  void _pointerMove(PointerMoveEvent event) {
    if (_busy) {
      return;
    }
    final delta = event.position - _origin;
    setState(() {
      _dx = delta.dx;
      _dy = delta.dy * 0.2;
    });
  }

  void _pointerUp(PointerUpEvent event) {
    if (_busy) {
      return;
    }
    if (_dx.abs() < 16 && _dy.abs() < 16) {
      final box = context.findRenderObject();
      final person = _current;
      var onButtons = false;
      if (box is RenderBox && box.hasSize) {
        final local = box.globalToLocal(event.position);
        onButtons = local.dy > box.size.height - 110;
      }
      if (!onButtons && person != null) {
        widget.onOpen(person);
      }
      setState(() {
        _dx = 0;
        _dy = 0;
      });
      return;
    }
    if (_dx > 110) {
      unawaited(_commit(_Move.interested));
      return;
    }
    if (_dx < -110) {
      unawaited(_commit(_Move.skip));
      return;
    }
    setState(() {
      _dx = 0;
      _dy = 0;
    });
  }

  Future<void> _commit(_Move move) async {
    final person = _current;
    if (_busy || person == null) {
      return;
    }
    setState(() => _busy = true);
    await _glide(move);
    if (!mounted) {
      return;
    }
    switch (move) {
      case _Move.skip:
        await widget.onSkip(person);
      case _Move.later:
        await widget.onLater(person);
      case _Move.interested:
        await widget.onInterested(person);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _dx = 0;
      _dy = 0;
      _busy = false;
      _fromPhoto = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(0);
      }
      if (mounted) {
        _focus.requestFocus();
      }
    });
  }

  Future<void> _glide(_Move move) async {
    if (!mounted || MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    final size = MediaQuery.sizeOf(context);
    final target = switch (move) {
      _Move.interested => Offset(size.width, 0),
      _Move.skip => Offset(-size.width, 0),
      _Move.later => Offset(0, -size.height),
    };
    final start = Offset(_dx, _dy);
    void tick() {
      if (!mounted) {
        return;
      }
      final t = Curves.easeIn.transform(_motion.value);
      setState(() {
        _dx = start.dx + (target.dx - start.dx) * t;
        _dy = start.dy + (target.dy - start.dy) * t;
      });
    }

    _motion.addListener(tick);
    await _motion.forward(from: 0);
    _motion.removeListener(tick);
  }

  @override
  Widget build(BuildContext context) {
    final person = _current;
    return Focus(
      focusNode: _focus,
      autofocus: true,
      onKeyEvent: _onKey,
      child: _swipes
          ? _swiperDeck(context)
          : (person == null ? _empty(context) : _card(context, person)),
    );
  }

  Widget _swiperDeck(BuildContext context) {
    if (_cards.isEmpty && widget.people.isNotEmpty) {
      _syncCards();
    }
    if (_top >= _cards.length || widget.people.isEmpty && _pending == 0) {
      return _empty(context);
    }
    final count = _cards.length;
    return Stack(
      key: const Key('roommate-card'),
      fit: StackFit.expand,
      children: [
        CardSwiper(
          key: ValueKey('roommate-swiper-$_generation'),
          controller: _swiper,
          cardsCount: count,
          initialIndex: _top,
          isLoop: false,
          numberOfCardsDisplayed: count < 2 ? 1 : 2,
          padding: const EdgeInsets.only(bottom: 18),
          backCardOffset: const Offset(0, 18),
          scale: 0.95,
          maxAngle: 14,
          threshold: 60,
          duration: const Duration(milliseconds: 260),
          allowedSwipeDirection: const AllowedSwipeDirection.only(
            left: true,
            right: true,
            up: true,
          ),
          onSwipe: _onSwiped,
          onUndo: _onUndone,
          cardBuilder: (context, index, dx, dy) =>
              _swipeCard(context, index, dx, dy),
        ),
        if (_canUndo)
          Positioned(left: 12, top: 12, child: _UndoButton(onPressed: _undo)),
      ],
    );
  }

  Widget? _swipeCard(BuildContext context, int index, int dx, int dy) {
    if (index < 0 || index >= _cards.length) {
      return null;
    }
    final person = _cards[index];
    final top = index == _top;
    if (!top) {
      return IgnorePointer(
        child: RoommateDeckCard(
          person: person,
          percent: null,
          reasons: const [],
          quiet: true,
          viewerCity: widget.viewerCity,
          onOpen: () {},
          onSkip: () {},
          onInterested: () {},
        ),
      );
    }
    final score = scoreFinderPerson(
      widget.requirements,
      person,
      ask: widget.ask,
      saved: widget.requirementsSaved,
    );
    final reasons = <String>[
      for (final line in score.topReasons)
        if (line.trim().isNotEmpty) line.trim(),
    ];
    final stamp = _swipeStamp(context, dx, dy);
    return Stack(
      fit: StackFit.expand,
      children: [
        RoommateDeckCard(
          key: ValueKey('roommate-deck-${person.id}'),
          person: person,
          percent: score.percent,
          reasons: reasons,
          viewerCity: widget.viewerCity,
          onOpen: () => widget.onOpen(person),
          onSkip: () => _swiper.swipe(CardSwiperDirection.left),
          onInterested: () => _swiper.swipe(CardSwiperDirection.right),
        ),
        if (stamp != null) Positioned.fill(child: IgnorePointer(child: stamp)),
      ],
    );
  }

  Widget? _swipeStamp(BuildContext context, int dx, int dy) {
    if (dy < -20 && dy.abs() > dx.abs()) {
      return _Stamp(
        label: homiziText(context, 'LATER'),
        color: HomiziColors.logoOrange,
        foreground: HomiziColors.ink,
        alignment: Alignment.topCenter,
        opacity: (-dy / 100).clamp(0, 1),
      );
    }
    if (dx > 20) {
      return _Stamp(
        label: homiziText(context, 'LIKE'),
        color: HomiziColors.success,
        foreground: HomiziColors.onSuccess,
        alignment: Alignment.centerLeft,
        opacity: (dx / 100).clamp(0, 1),
      );
    }
    if (dx < -20) {
      return _Stamp(
        label: homiziText(context, 'NOPE'),
        color: HomiziColors.error,
        foreground: HomiziColors.onError,
        alignment: Alignment.centerRight,
        opacity: (-dx / 100).clamp(0, 1),
      );
    }
    return null;
  }

  Widget _empty(BuildContext context) {
    if (widget.noPeople) {
      return EmptyState(
        title: 'No roommates match',
        message:
            'Complete your preferences, or try a wider budget or another city.',
        actionLabel: 'Fill preferences',
        onAction: widget.onPreferences,
      );
    }
    return EmptyState(
      title: 'You are caught up',
      message: 'Likes wait for a mutual match. Contact stays hidden.',
      actionLabel: 'Review again',
      onAction: widget.onReview,
    );
  }

  Widget _card(BuildContext context, FinderPerson person) {
    final score = scoreFinderPerson(
      widget.requirements,
      person,
      ask: widget.ask,
      saved: widget.requirementsSaved,
    );
    final stamp = _stamp(context);
    final reasons = <String>[
      for (final line in score.topReasons)
        if (line.trim().isNotEmpty) line.trim(),
    ];
    return Stack(
      key: const Key('roommate-card'),
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        if (widget.people.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 18, 14, 24),
            child: Transform.scale(
              scale: 0.95,
              child: IgnorePointer(
                child: RoommateDeckCard(
                  person: widget.people[1],
                  percent: null,
                  reasons: const [],
                  quiet: true,
                  viewerCity: widget.viewerCity,
                  onOpen: () {},
                  onSkip: () {},
                  onInterested: () {},
                ),
              ),
            ),
          ),
        Listener(
          key: const Key('roommate-swipe-surface'),
          onPointerDown: _pointerDown,
          onPointerMove: _pointerMove,
          onPointerUp: _pointerUp,
          child: Transform.translate(
            offset: Offset(_dx, _dy),
            child: Transform.rotate(
              angle: (_dx / 1800).clamp(-0.12, 0.12),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RoommateDeckCard(
                    person: person,
                    percent: score.percent,
                    reasons: reasons,
                    viewerCity: widget.viewerCity,
                    onOpen: () => widget.onOpen(person),
                    onSkip: () => unawaited(_commit(_Move.skip)),
                    onInterested: () => unawaited(_commit(_Move.interested)),
                  ),
                  if (stamp != null)
                    Positioned.fill(child: IgnorePointer(child: stamp)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget? _stamp(BuildContext context) {
    if (_fromPhoto && _dy < -20) {
      return _Stamp(
        label: homiziText(context, 'LATER'),
        color: HomiziColors.logoOrange,
        foreground: HomiziColors.ink,
        alignment: Alignment.topCenter,
        opacity: (-_dy / 110).clamp(0, 1),
      );
    }
    if (!_fromPhoto && _dx > 20) {
      return _Stamp(
        label: homiziText(context, 'LIKE'),
        color: HomiziColors.success,
        foreground: HomiziColors.onSuccess,
        alignment: Alignment.centerLeft,
        opacity: (_dx / 110).clamp(0, 1),
      );
    }
    if (!_fromPhoto && _dx < -20) {
      return _Stamp(
        label: homiziText(context, 'NOPE'),
        color: HomiziColors.error,
        foreground: HomiziColors.onError,
        alignment: Alignment.centerRight,
        opacity: (-_dx / 110).clamp(0, 1),
      );
    }
    return null;
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.label,
    required this.color,
    required this.foreground,
    required this.alignment,
    required this.opacity,
  });

  final String label;
  final Color color;
  final Color foreground;
  final Alignment alignment;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color.withValues(alpha: 0.28 * opacity),
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Opacity(
            opacity: opacity,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: foreground, width: 3),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    color: foreground,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                    letterSpacing: 1.1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UndoButton extends StatelessWidget {
  const _UndoButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('roommate-undo'),
      color: HomiziColors.white,
      shape: const StadiumBorder(),
      elevation: 3,
      shadowColor: HomiziColors.shadowStrong,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.undo_rounded, size: 18, color: HomiziColors.ink),
              const SizedBox(width: 6),
              Text(
                homiziText(context, 'Undo'),
                style: const TextStyle(
                  color: HomiziColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
