import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../presentation/cart/viewmodels/cart_viewmodel.dart';
import '../constants/app_colors.dart';
import '../constants/app_icons.dart';

class BottomNavigationWidget extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const BottomNavigationWidget({
    super.key,
    required this.navigationShell,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartCount = ref.watch(cartViewModelProvider).totalCount;
    final width = MediaQuery.sizeOf(context).width;
    final isSmall = width < 360;
    final isTablet = width >= 600;
    final barHeight = isSmall ? 56.0 : (isTablet ? 64.0 : 58.0);
    final iconSize = isSmall ? 18.0 : (isTablet ? 22.0 : 20.0);
    final labelSize = isSmall ? 10.0 : (isTablet ? 11.5 : 10.5);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: NavigationBarTheme(
            data: NavigationBarThemeData(
              height: barHeight,
              iconTheme: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return IconThemeData(
                  size: iconSize,
                  color: selected
                      ? AppColors.primaryPurple
                      : AppColors.secondaryText,
                );
              }),
              labelTextStyle: WidgetStateProperty.resolveWith((states) {
                final selected = states.contains(WidgetState.selected);
                return TextStyle(
                  fontSize: labelSize,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? AppColors.primaryPurple
                      : AppColors.secondaryText,
                );
              }),
            ),
            child: NavigationBar(
              height: barHeight,
              backgroundColor: AppColors.surface,
              indicatorColor: AppColors.lightPurple,
              selectedIndex: navigationShell.currentIndex,
              onDestinationSelected: (index) {
                navigationShell.goBranch(
                  index,
                  initialLocation: index == navigationShell.currentIndex,
                );
              },
              labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
              destinations: [
                const NavigationDestination(
                  icon: Icon(AppIcons.homeLine),
                  selectedIcon: Icon(AppIcons.homeFill),
                  label: 'Home',
                ),
                const NavigationDestination(
                  icon: Icon(AppIcons.categoryLine),
                  selectedIcon: Icon(AppIcons.categoryFill),
                  label: 'Category',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: cartCount > 0,
                    label: Text(
                      '$cartCount',
                      style: const TextStyle(fontSize: 9),
                    ),
                    backgroundColor: AppColors.primaryPurple,
                    child: const Icon(AppIcons.cartLine),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: cartCount > 0,
                    label: Text(
                      '$cartCount',
                      style: const TextStyle(fontSize: 9),
                    ),
                    backgroundColor: AppColors.primaryPurple,
                    child: const Icon(AppIcons.cartFill),
                  ),
                  label: 'Cart',
                ),
                const NavigationDestination(
                  icon: Icon(AppIcons.ordersLine),
                  selectedIcon: Icon(AppIcons.ordersFill),
                  label: 'Orders',
                ),
                const NavigationDestination(
                  icon: Icon(AppIcons.profileLine),
                  selectedIcon: Icon(AppIcons.profileFill),
                  label: 'Profile',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
