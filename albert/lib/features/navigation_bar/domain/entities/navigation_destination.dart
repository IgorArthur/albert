import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Domain entity representing a navigation destination.
/// Mirrors [DestinationsModel] from the data layer but lives in domain
/// so presentation depends only on the domain contract.
class NavigationDestination extends Equatable {
  final String label;
  final IconData icon;

  const NavigationDestination({required this.label, required this.icon});

  @override
  List<Object?> get props => [label, icon];
}
