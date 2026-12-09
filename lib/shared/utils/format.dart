String formatCarbon(double value) {
  return value.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
}
