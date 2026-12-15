import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'app_navigation.dart';

class SkinAiApp extends StatelessWidget {
  const SkinAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SkinAI',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const AppNavigation(),
    );
  }
}
