import 'package:flutter/material.dart';

class ReelsTheme {
  const ReelsTheme({
    this.backgroundColor = Colors.black,
    this.foregroundColor = Colors.white,
    this.accentColor = Colors.redAccent,
    this.captionStyle = const TextStyle(color: Colors.white, fontSize: 14),
    this.userNameStyle = const TextStyle(
        color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
    this.metaStyle = const TextStyle(color: Colors.white70, fontSize: 13),
  });

  final Color backgroundColor;
  final Color foregroundColor;
  final Color accentColor;
  final TextStyle captionStyle;
  final TextStyle userNameStyle;
  final TextStyle metaStyle;
}
