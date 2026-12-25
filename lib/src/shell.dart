/// App shell (Mm Exam pattern): floating pill bottom navigation on phone,
/// side rail with logo on desktop (>=900dp). Destinations: Home,
/// Playground, Projects, Lifetime, Settings.
library;

import "package:flutter/material.dart";

import "design.dart";
import "editor.dart";
import "screens.dart";
import "store.dart";

class Shell extends StatefulWidget {
  final AppState state;
  const Shell({super.key, required this.state});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.state,
      builder: (context, _) {
        final state = widget.state;
        final s = state.s;
        final pages = <Widget>[
          HomeScreen(
            state: state,
            onOpenLifetime: () => setState(() => _index = 3),
            onOpenPlayground: () => setState(() => _index = 1),
          ),
          EditorScreen(
            key: const ValueKey("playground"),
            state: state,
            title: s.playground,
            initialBlocks: const [],
          ),
          ProjectsScreen(state: state),
          LifetimeScreen(state: state),
          SettingsScreen(state: state),
        ];
        final items = <FloatingNavItem>[
          FloatingNavItem(
            icon: Icons.home_outlined,
            selectedIcon: Icons.home_rounded,
            label: s.home,
          ),
          FloatingNavItem(
            icon: Icons.extension_outlined,
            selectedIcon: Icons.extension_rounded,
            label: s.playground,
          ),
          FloatingNavItem(
            icon: Icons.folder_outlined,
            selectedIcon: Icons.folder_rounded,
            label: s.projects,
          ),
          FloatingNavItem(
            icon: Icons.workspace_premium_outlined,
            selectedIcon: Icons.workspace_premium_rounded,
            label: s.lifetime,
          ),
          FloatingNavItem(
            icon: Icons.settings_outlined,
            selectedIcon: Icons.settings_rounded,
            label: s.settings,
          ),
        ];
        final wide = MediaQuery.sizeOf(context).width >= 900;
        if (wide) {
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            body: Row(
              children: [
                Container(
                  width: 104,
                  color: scheme.surface,
                  child: Column(
                    children: [
                      const SizedBox(height: 22),
                      const Medallion(
                        icon: Icons.extension_rounded,
                        color: Brand.primary,
                        size: 54,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        s.appName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Expanded(
                        child: NavigationRail(
                          backgroundColor: scheme.surface,
                          selectedIndex: _index,
                          onDestinationSelected: (index) =>
                              setState(() => _index = index),
                          labelType: NavigationRailLabelType.all,
                          indicatorColor: Brand.primary,
                          selectedIconTheme: const IconThemeData(
                            color: Colors.white,
                          ),
                          selectedLabelTextStyle: const TextStyle(
                            fontFamily: "NotoSansMyanmar",
                            fontWeight: FontWeight.w800,
                            color: Brand.primary,
                          ),
                          unselectedLabelTextStyle: TextStyle(
                            fontFamily: "NotoSansMyanmar",
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                          destinations: [
                            for (final item in items)
                              NavigationRailDestination(
                                icon: Icon(item.icon),
                                selectedIcon: Icon(item.selectedIcon),
                                label: Text(item.label),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                VerticalDivider(width: 1.5, color: scheme.outline),
                Expanded(child: IndexedStack(index: _index, children: pages)),
              ],
            ),
          );
        }
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: IndexedStack(index: _index, children: pages),
          ),
          bottomNavigationBar: FloatingNav(
            selectedIndex: _index,
            onSelected: (index) => setState(() => _index = index),
            items: items,
          ),
        );
      },
    );
  }
}
