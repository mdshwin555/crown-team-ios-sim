import 'package:material_ui/material_ui.dart';

/// A [MaterialPage] whose route opts out of the predictive back gesture.
///
/// Used for the lecture viewer: when Android's back swipe starts, the
/// predictive transition wraps the page in a new Transform, and SfPdfViewer
/// calls localToGlobal from its LayoutBuilder through that not-yet-laid-out
/// Transform ('hasSize' assertion). Without the gesture, back still works and
/// plays the normal exit transition once released.
class NoBackGesturePage<T> extends Page<T> {
  const NoBackGesturePage({required this.child, super.key, super.name, super.arguments, super.restorationId});

  final Widget child;

  @override
  Route<T> createRoute(BuildContext context) => _NoBackGestureRoute<T>(page: this);
}

class _NoBackGestureRoute<T> extends PageRoute<T> with MaterialRouteTransitionMixin<T> {
  _NoBackGestureRoute({required NoBackGesturePage<T> page}) : super(settings: page);

  NoBackGesturePage<T> get _page => settings as NoBackGesturePage<T>;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  bool get popGestureEnabled => false;

  @override
  bool get maintainState => true;

  @override
  bool get fullscreenDialog => false;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';
}
