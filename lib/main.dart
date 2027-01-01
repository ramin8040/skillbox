import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:skillbox/data/repositories/library_repository.dart';
import 'package:skillbox/data/repositories/sync_repository.dart';
import 'package:skillbox/data/services/database_service.dart';
import 'package:skillbox/data/services/file_storage_service.dart';
import 'package:skillbox/data/services/github_import_service.dart';
import 'package:skillbox/data/services/saf_service.dart';
import 'package:skillbox/data/services/security_service.dart';
import 'package:skillbox/data/services/settings_service.dart';
import 'package:skillbox/data/services/share_intent_service.dart';
import 'package:skillbox/data/services/widget_service.dart';
import 'package:skillbox/ui/core/constants.dart';
import 'package:skillbox/ui/core/theme.dart';
import 'package:skillbox/ui/features/collections/collections_view_model.dart';
import 'package:skillbox/ui/features/explore/explore_view_model.dart';
import 'package:skillbox/ui/features/home/home_shell.dart';
import 'package:skillbox/ui/features/lock/lock_controller.dart';
import 'package:skillbox/ui/features/lock/lock_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final settingsService = SettingsService(prefs);
  final dbService = DatabaseService();
  final fileStorage = FileStorageService();
  final safService = SafService();
  final shareIntentService = ShareIntentService();
  final widgetService = WidgetService();
  final securityService = SecurityService();
  final githubService = GitHubImportService();

  final libraryRepo = LibraryRepository(
    dbService: dbService,
    fileStorage: fileStorage,
    settings: settingsService,
    widgetService: widgetService,
  );
  final syncRepo = SyncRepository(
    library: libraryRepo,
    fileStorage: fileStorage,
    safService: safService,
    settings: settingsService,
    githubService: githubService,
  );
  final themeController = ThemeController(settingsService);
  final lockController = LockController(
    settings: settingsService,
    security: securityService,
    library: libraryRepo,
  );

  await libraryRepo.initialize();
  await lockController.initialize();

  // Check if launched via locked Android widget tap
  final initialWidgetId = await widgetService.consumePendingPromptId();
  if (initialWidgetId != null) {
    lockController.setPendingWidgetPromptId(initialWidgetId);
  }
  widgetService.listen((promptId) {
    lockController.setPendingWidgetPromptId(promptId);
    lockController.lockIfEnabled();
  });

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: settingsService),
        Provider.value(value: fileStorage),
        Provider.value(value: safService),
        Provider.value(value: shareIntentService),
        Provider.value(value: widgetService),
        Provider.value(value: securityService),
        Provider.value(value: syncRepo),
        ChangeNotifierProvider.value(value: libraryRepo),
        ChangeNotifierProvider.value(value: themeController),
        ChangeNotifierProvider.value(value: lockController),
        ChangeNotifierProvider(
          create: (_) => ExploreViewModel(library: libraryRepo),
        ),
        ChangeNotifierProvider(
          create: (_) => CollectionsViewModel(library: libraryRepo),
        ),
      ],
      child: const SkillBoxApp(),
    ),
  );
}

/// Root SkillBox application widget configuring Persian RTL locale, themes,
/// and lifecycle-aware security locking.
class SkillBoxApp extends StatefulWidget {
  const SkillBoxApp({super.key});

  @override
  State<SkillBoxApp> createState() => _SkillBoxAppState();
}

class _SkillBoxAppState extends State<SkillBoxApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      context.read<LockController>().lockIfEnabled();
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeCtrl = context.watch<ThemeController>();
    final lockCtrl = context.watch<LockController>();

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      locale: const Locale('fa'),
      supportedLocales: const [Locale('fa')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeCtrl.mode,
      home: lockCtrl.isLocked ? const LockScreen() : const HomeShell(),
    );
  }
}
