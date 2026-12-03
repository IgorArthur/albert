import '../entities/navigation_destination.dart';

abstract class NavigationRepository {
  /// Returns the ordered list of navigation destinations.
  List<NavigationDestination> getDestinations();
}
