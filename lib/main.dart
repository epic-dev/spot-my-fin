import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:workmanager/workmanager.dart';
import 'core/constants.dart';
import 'core/network/upload_repository.dart';
import 'core/settings/endpoint_provider.dart';
import 'features/image_capture/presentation/screens/main_screen.dart';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    await Hive.initFlutter();
    await Hive.openBox(kPendingUploadsBox);
    await Hive.openBox(kAppSettingsBox);

    final apiUrl = EndpointNotifier.resolvedUrlFromHive();
    final repo = UploadRepository(apiUrl);
    final box = Hive.box(kPendingUploadsBox);
    final keys = box.keys.toList();

    for (final key in keys) {
      final item = box.get(key);
      if (item == null) continue;
      try {
        await repo.uploadImage(
          item['filePath'] as String,
          Map<String, dynamic>.from(item['metadata'] as Map),
        );
        await box.delete(key);
      } catch (_) {
        // Leave in box — will retry on next Workmanager run.
      }
    }

    return true;
  });
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Hive.initFlutter();
  await Hive.openBox(kPendingUploadsBox);
  await Hive.openBox(kAppSettingsBox);

  Workmanager().initialize(callbackDispatcher);

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Fin Image Capture',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      home: const MainScreen(),
    );
  }
}
