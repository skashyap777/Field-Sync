import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'db/visit_database.dart';
import 'screens/visits_screen.dart';
import 'services/fake_sync_api.dart';
import 'services/sync_service.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    ChangeNotifierProvider(
      lazy: false,
      create: (_) {
        final service = SyncService(VisitDatabase(), FakeSyncApi());
        unawaited(service.sync());
        return service;
      },
      child: const FieldSyncApp(),
    ),
  );
}

class FieldSyncApp extends StatelessWidget {
  const FieldSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    GoogleFonts.config.allowRuntimeFetching = false;
    return MaterialApp(
      title: 'Field Sync',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const VisitsScreen(),
    );
  }
}
