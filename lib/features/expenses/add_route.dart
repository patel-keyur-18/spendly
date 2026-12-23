import 'package:flutter/material.dart';

import '../../core/db/database.dart';

/// What was just logged, handed back to the screen the form was opened from.
class AddedExpense {
  const AddedExpense(this.message, {this.category, this.button});

  /// "₹450 logged to Food".
  final String message;
  final CategoryRow? category;

  /// Where the save button was, when it should fly on to Home from there.
  final Rect? button;
}

/// The add form opened from the bottom bar. Saving can send it down off the
/// screen while its button flies to where the expense shows up on Home.
class AddRoute extends MaterialPageRoute<AddedExpense> {
  AddRoute({required super.builder, required this.canLand});

  /// Whether an expense logged for [date] has somewhere to land right now.
  final bool Function(DateTime date) canLand;

  bool _dropping = false;
  Route<dynamic>? _under;

  @override
  void didChangePrevious(Route<dynamic>? previousRoute) {
    super.didChangePrevious(previousRoute);
    _under = previousRoute;
  }

  /// Only once it is dropping: until then it is a page like any other, which
  /// an iPhone lets the user swipe away.
  @override
  bool get fullscreenDialog => _dropping;

  /// Pops with [added], dropping the page instead of the usual way out.
  void land(NavigatorState navigator, AddedExpense added) {
    _dropping = true;
    // What is underneath has to stay still for the button to land on, so it
    // is told that this no longer moves it aside.
    _under?.didChangeNext(this);
    controller!.reverseDuration = const Duration(milliseconds: 660);
    navigator.pop(added);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (!_dropping) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) => FractionalTranslation(
        // The button leaves first, then the page falls away behind it.
        translation: Offset(
          0,
          const Interval(
            0.3,
            1,
            curve: Cubic(0.5, 0, 0.8, 0.3),
          ).transform(1 - animation.value),
        ),
        child: child,
      ),
    );
  }
}
