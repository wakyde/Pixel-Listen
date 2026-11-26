import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_auth/shared_auth.dart';
import 'package:shared_db/shared_db.dart';
import 'package:shared_ui/shared_ui.dart';
import 'screens/review_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await AuthService.initialize(
    baseUrl: await ApiConfig.baseUrl(),
    mockMode: true,
  );
  await AppDatabase.initialize(mode: DatabaseMode.isolated);

  runApp(
    ProviderScope(
      child: MaterialApp(
        title: '闪卡复习',
        theme: PlatformTheme.light,
        darkTheme: PlatformTheme.dark,
        home: const ReviewScreen(),
      ),
    ),
  );
}