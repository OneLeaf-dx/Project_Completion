import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/config/app_config.dart';
import 'core/config/app_theme.dart';
import 'core/mode/app_mode_manager.dart';
import 'core/widgets/web_frame_wrapper.dart';
import 'presentation/farmer/screens/farmer_home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // 鎖定純直向模式 (Portrait)，徹底防止果農在果園翻轉時排版變形
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppModeManager()),
      ],
      child: const CitrusRagApp(),
    ),
  );
}

class CitrusRagApp extends StatelessWidget {
  const CitrusRagApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.light,
      home: const WebFrameWrapper(
        child: FarmerHomeScreen(),
      ),
    );
  }
}
