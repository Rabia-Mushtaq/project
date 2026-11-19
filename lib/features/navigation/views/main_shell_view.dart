import 'package:flutter/material.dart';
import '../../../core/widgets/app_drawer.dart';
import '../../analytics/views/analytics_view.dart';
import '../../dashboard/views/dashboard_view.dart';
import '../../profile/views/profile_view.dart';
import '../../stress_assessment/views/stress_hub_view.dart';
import '../../tasks/views/tasks_view.dart';

class MainShellView extends StatefulWidget {
  const MainShellView({super.key});

  @override
  State<MainShellView> createState() => _MainShellViewState();
}

class _MainShellViewState extends State<MainShellView> {
  int _currentIndex = 0;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  void _onTabSelected(int index) {
    setState(() => _currentIndex = index);
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      DashboardView(
        onNavigateTab: _onTabSelected,
        onOpenDrawer: _openDrawer,
      ),
      StressHubView(onOpenDrawer: _openDrawer),
      TasksView(onOpenDrawer: _openDrawer),
      AnalyticsView(onOpenDrawer: _openDrawer),
      ProfileView(onOpenDrawer: _openDrawer),
    ];

    return PopScope<Object?>(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _currentIndex != 0) {
          _onTabSelected(0);
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: AppDrawer(
          currentIndex: _currentIndex,
          onTabSelected: _onTabSelected,
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: pages,
        ),
      ),
    );
  }
}
