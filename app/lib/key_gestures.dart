import 'dart:async';

enum KeyGesture { click, double, triple, long }

/// Turns one button's presses and releases into a click, double click, triple click or long
/// press. It only waits for a second press when a double or triple click is assigned, and
/// acts on the press itself (no wait) when only a click is.
class KeyGestures {
  KeyGestures({required this.assigned, required this.fire, this.window = const Duration(milliseconds: 320), this.hold = const Duration(milliseconds: 500)});

  /// Whether the gesture does anything.
  final bool Function(KeyGesture) assigned;
  final void Function(KeyGesture) fire;
  final Duration window, hold;

  var _taps = 0;
  var _down = false, _spent = false;
  Timer? _wait, _held;

  bool get _clickOnly => !assigned(KeyGesture.double) && !assigned(KeyGesture.triple) && !assigned(KeyGesture.long);

  void down() {
    if (_down) return;
    _down = true;
    _spent = false;
    _wait?.cancel();
    _held?.cancel();
    if (_clickOnly) {
      _spent = true;
      fire(KeyGesture.click);
    } else if (assigned(KeyGesture.long)) {
      _held = Timer(hold, () {
        _spent = true;
        _taps = 0;
        _wait?.cancel();
        fire(KeyGesture.long);
      });
    }
  }

  void up() {
    if (!_down) return;
    _down = false;
    _held?.cancel();
    if (_spent) return;
    _taps++;
    final most = assigned(KeyGesture.triple) ? 3 : (assigned(KeyGesture.double) ? 2 : 1);
    if (_taps >= most) {
      _resolve();
    } else {
      _wait?.cancel();
      _wait = Timer(window, _resolve);
    }
  }

  void _resolve() {
    _wait?.cancel();
    final n = _taps.clamp(1, 3);
    _taps = 0;
    fire(KeyGesture.values[n - 1]);
  }

  void dispose() {
    _wait?.cancel();
    _held?.cancel();
  }
}
