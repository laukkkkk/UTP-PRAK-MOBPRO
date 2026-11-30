import 'package:material_ui/material_ui.dart';

class IngatinApp extends StatelessWidget {
  const IngatinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ingatin',
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Ingatin'),
        ),
        body: const Center(
          child: Text('Ingatin'),
        ),
      ),
    );
  }
}
