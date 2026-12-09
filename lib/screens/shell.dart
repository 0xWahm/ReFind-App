import 'package:flutter/material.dart';

import '../nav.dart';
import '../theme.dart';
import 'home.dart';
import 'my_reports.dart';
import 'notifications.dart';
import 'profile.dart';
import 'search.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: tabIndex,
        builder: (context, index, _) => Scaffold(
          body: IndexedStack(
            index: index,
            children: const [
              HomeScreen(),
              SearchScreen(),
              MyReportsScreen(),
              NotificationsScreen(),
              ProfileScreen(),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => openNewReport(context),
            icon: const Icon(Icons.add),
            label: const Text('New report'),
          ),
          bottomNavigationBar: _NavBar(
            index: index,
            onTap: (i) => tabIndex.value = i,
          ),
        ),
      );
}

class _NavItem {
  const _NavItem(this.icon, this.activeIcon, this.label);

  final IconData icon;
  final IconData activeIcon;
  final String label;
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.index, required this.onTap});

  final int index;
  final ValueChanged<int> onTap;

  static const _items = [
    _NavItem(Icons.home_outlined, Icons.home_rounded, 'Home'),
    _NavItem(Icons.search, Icons.search, 'Search'),
    _NavItem(Icons.assignment_outlined, Icons.assignment, 'My Reports'),
    _NavItem(Icons.notifications_none, Icons.notifications, 'Notifications'),
    _NavItem(Icons.person_outline, Icons.person, 'Profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final isSmallScreen = screenWidth < 380;

        final iconSize = (screenWidth * 0.065).clamp(21.0, 25.0);

        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: C.border)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isSmallScreen ? 4 : 10,
                vertical: 8,
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _items.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onTap(i),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 3,
                            horizontal: 4,
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeInOut,
                                width: 42,
                                height: 34,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color:
                                      i == index ? C.tan : Colors.transparent,
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  i == index
                                      ? _items[i].activeIcon
                                      : _items[i].icon,
                                  size: iconSize,
                                  color: i == index ? C.primary : C.muted,
                                ),
                              ),
                              const SizedBox(height: 5),
                              SizedBox(
                                width: double.infinity,
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    _items[i].label,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: sans(
                                      10,
                                      weight: i == index
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: i == index ? C.ink : C.muted,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
