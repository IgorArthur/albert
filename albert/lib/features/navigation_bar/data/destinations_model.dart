import 'package:flutter/material.dart';

class DestinationsModel {
  const DestinationsModel({
    required this.label,
    required this.icon,
    IconData? selectedIcon,
    this.isFeatured = false,
  }) : selectedIcon = selectedIcon ?? icon;

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool isFeatured;
}
