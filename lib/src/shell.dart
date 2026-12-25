/// Bottom-navigation shell: Home, Playground, Projects, Lifetime, Settings.
/// Phone-first; on wide screens the same destinations become a side rail.
library;

import "package:flutter/material.dart";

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
        final destinations = <(IconData, String)>[
          (Icons.home_outlined, s.home),
          (Icons.extension_outlined, s.playground),
          (Icons.folder_outlined, s.projects),
          (Icons.workspace_premium_outlined, s.lifetime),
          (Icons.settings_outlined, s.settings),
        ];
        final wide = MediaQuery.sizeOf(context).width >= 900;
        if (wide) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (index) =>
                      setState(() => _index = index),
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final (icon, label) in destinations)
                      NavigationRailDestination(
                        icon: Icon(icon),
                        label: Text(label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: IndexedStack(index: _index, children: pages)),
              ],
            ),
          );
        }
        return Scaffold(
          body: SafeArea(
            child: IndexedStack(index: _index, children: pages),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: (index) => setState(() => _index = index),
            destinations: [
              for (final (icon, label) in destinations)
                NavigationDestination(icon: Icon(icon), label: label),
            ],
          ),
        );
      },
    );
  }
}
