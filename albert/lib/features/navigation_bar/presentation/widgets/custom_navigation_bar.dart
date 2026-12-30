import 'package:albert/features/navigation_bar/data/destinations_model.dart';
import 'package:albert/features/navigation_bar/presentation/widgets/getx/navigation_bar_controller.dart';
import 'package:albert/features/tour/presentation/controllers/app_tour_controller.dart';
import 'package:albert/features/utils/colors/app_colors.dart';
import 'package:albert/features/utils/fonts/app_fonts.dart';
import 'package:albert/features/utils/widgets/tactile_press.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class CustomNavigationBar extends StatelessWidget {
  const CustomNavigationBar({
    this.onDestinationSelected,
    required this.selectedIndex,
    super.key,
  });

  final Function(int)? onDestinationSelected;
  final int selectedIndex;

  void _handleSelect(int index) {
    HapticFeedback.selectionClick();
    onDestinationSelected?.call(index);
  }

  @override
  Widget build(BuildContext context) {
    final destinations = [
      DestinationsModel(
        label: 'nav_home'.tr,
        icon: Icons.home_outlined,
        selectedIcon: Icons.home_rounded,
      ),
      DestinationsModel(
        label: 'nav_workouts'.tr,
        icon: Icons.fitness_center_outlined,
        selectedIcon: Icons.fitness_center_rounded,
      ),
      DestinationsModel(
        label: 'nav_coach'.tr,
        icon: Icons.auto_awesome,
        selectedIcon: Icons.auto_awesome,
        isFeatured: true,
      ),
      DestinationsModel(
        label: 'nav_progress'.tr,
        icon: Icons.assessment_outlined,
        selectedIcon: Icons.assessment_rounded,
      ),
      DestinationsModel(
        label: 'nav_profile'.tr,
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
      ),
    ];

    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final isDark = AppColors.isDark(context);
    final tour =
        Get.isRegistered<AppTourController>() ? AppTourController.to : null;
    final tourKeys = <int, GlobalKey?>{
      1: tour?.navWorkoutsKey,
      2: tour?.navCoachKey,
      3: tour?.navProgressKey,
      4: tour?.navProfileKey,
    };

    return GetBuilder<NavigationBarController>(
      builder: (controller) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.neutral0 : AppColors.lightElevated,
            border: Border(
              top: BorderSide(
                color: AppColors.hairline(context),
                width: 1,
              ),
            ),
          ),
          padding: EdgeInsets.only(
            top: 8,
            bottom: bottomPadding > 0 ? bottomPadding + 6.0 : 12.0,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(destinations.length, (index) {
                  final destination = destinations[index];
                  final isSelected = selectedIndex == index;

                  if (destination.isFeatured) {
                    return Expanded(
                      child: TactilePress(
                        scale: 0.95,
                        minHitSize: 52,
                        onTap: () => _handleSelect(index),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Container(
                                key: tourKeys[index],
                                width: 44,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.primary100,
                                  gradient: AppColors.primaryGradient,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? Colors.white.withValues(
                                            alpha: isDark ? 0.65 : 0.95,
                                          )
                                        : Colors.white.withValues(alpha: 0.18),
                                    width: isSelected ? 1.8 : 1.0,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primary100.withValues(
                                        alpha: isSelected
                                            ? (isDark ? 0.40 : 0.30)
                                            : (isDark ? 0.25 : 0.20),
                                      ),
                                      blurRadius: isSelected ? 14 : 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  destination.icon,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                destination.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize:
                                      12 * TextSizeManager.currentSize.scale,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                  color: isSelected
                                      ? AppColors.accentText(context)
                                      : AppColors.textPrimary(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _handleSelect(index),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 52),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              SizedBox(
                                height: 44,
                                child: Center(
                                  child: Container(
                                    key: tourKeys[index],
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? (isDark
                                              ? AppColors.surfaceLight
                                              : AppColors.cardSurface(context))
                                          : AppColors.transparent,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Icon(
                                      isSelected
                                          ? destination.selectedIcon
                                          : destination.icon,
                                      color: isSelected
                                          ? AppColors.textPrimary(context)
                                          : AppColors.textMuted(context),
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                destination.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'Montserrat',
                                  fontSize:
                                      12 * TextSizeManager.currentSize.scale,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                  color: isSelected
                                      ? AppColors.textPrimary(context)
                                      : AppColors.textMuted(context),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }
}
