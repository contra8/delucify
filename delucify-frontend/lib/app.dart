import 'package:flutter/material.dart';

import 'screens/import_screen.dart';

class DelucifyApp extends StatelessWidget {
  const DelucifyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Delucify',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ImportScreen(),
    );
  }
}
