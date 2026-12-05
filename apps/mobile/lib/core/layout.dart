import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

/// Space a scrolling page must leave at the bottom so its last item is not
/// hidden behind the floating navigation bar (or the device's home bar).
double bottomClearance(BuildContext context, {double extra = VizoSpacing.lg}) =>
    MediaQuery.paddingOf(context).bottom + extra;

/// Even padding on all sides, plus room for the floating navigation bar.
EdgeInsetsDirectional pageInsets(
  BuildContext context, {
  double all = VizoSpacing.lg,
}) =>
    EdgeInsetsDirectional.fromSTEB(all, all, all, bottomClearance(context, extra: all));
