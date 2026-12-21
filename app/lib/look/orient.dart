import 'package:flutter/services.dart';

final _wants = <Object, List<DeviceOrientation>>{};

/// Screens that need the phone turned a particular way say so here, and say null when
/// they are done: the latest still-wanting screen decides, else the deck's landscape.
void wantOrientation(Object who, List<DeviceOrientation>? orientations) {
  _wants.remove(who);
  if (orientations != null) _wants[who] = orientations;
  SystemChrome.setPreferredOrientations(_wants.values.lastOrNull ?? const [DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
}
