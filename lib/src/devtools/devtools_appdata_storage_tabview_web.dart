import 'package:material_ui/material_ui.dart';

/// Web fallback: browsers have no app directories to browse.
class DevtoolsAppDataStorageTabView extends StatelessWidget {
  const DevtoolsAppDataStorageTabView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: Text('App files are not available on the web'));
}
