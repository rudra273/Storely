import 'package:flutter/material.dart';

class AppShadows {
  static const soft = [
    BoxShadow(color: Color(0x140F172A), blurRadius: 10, offset: Offset(0, 3)),
  ];

  static const subtle = [
    BoxShadow(color: Color(0x0D0F172A), blurRadius: 4, offset: Offset(0, 1)),
  ];

  static const navBar = [
    BoxShadow(color: Color(0x0A0F172A), blurRadius: 12, offset: Offset(0, -2)),
  ];
}
