import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit/media_kit.dart';

import 'package:shared_auth/shared_auth.dart';
import 'package:shared_db/shared_db.dart';
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();

  await AuthService.initialize(
    baseUrl: await ApiConfig.baseUrl(),
    mockMode: true,
  );
  final db = await AppDatabase.initialize();
  setAppDatabase(db);

  runApp(
    const ProviderScope(
      child: ShellApp(),
    ),
  );
}