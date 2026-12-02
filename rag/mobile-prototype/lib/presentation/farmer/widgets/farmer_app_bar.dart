import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/mode/app_mode_manager.dart';
import '../../../core/config/app_config.dart';

/// 果農端簡潔 AppBar
/// 標題區域暗藏 5-Tap 專家解鎖偵測器，具備防跑版彈性佈局
class FarmerAppBar extends StatelessWidget implements PreferredSizeWidget {
  const FarmerAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final modeManager = context.watch<AppModeManager>();
    final isResearcher = modeManager.isResearcherMode;

    return AppBar(
      titleSpacing: 0,
      leading: Padding(
        padding: const EdgeInsets.only(left: 8.0),
        child: Icon(
          isResearcher ? Icons.biotech_outlined : Icons.eco_rounded,
          color: isResearcher ? const Color(0xFF00E5FF) : const Color(0xFFFFD54F),
          size: 24,
        ),
      ),
      title: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          final switched = context.read<AppModeManager>().registerSecretTap();
          if (switched) {
            final nowMode = context.read<AppModeManager>().isResearcherMode;
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                behavior: SnackBarBehavior.floating,
                backgroundColor: nowMode ? const Color(0xFF1E293B) : const Color(0xFF2E7D32),
                content: Row(
                  children: [
                    Icon(
                      nowMode ? Icons.terminal_rounded : Icons.check_circle_rounded,
                      color: nowMode ? const Color(0xFF00E5FF) : Colors.white,
                      size: 20,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        nowMode
                            ? '已進入「研發專家模式 (HUD)」'
                            : '已返回「果農純淨模式」',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                duration: const Duration(seconds: 2),
              ),
            );
          }
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  isResearcher ? '柑橘守護 (專家 HUD)' : AppConfig.appTitle,
                  style: TextStyle(
                    fontSize: 17.5,
                    fontWeight: FontWeight.bold,
                    color: isResearcher ? const Color(0xFF00E5FF) : Colors.white,
                  ),
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              if (isResearcher) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00E5FF).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: const Color(0xFF00E5FF).withOpacity(0.5)),
                  ),
                  child: const Text(
                    'HUD',
                    style: TextStyle(fontSize: 9.5, color: Color(0xFF00E5FF), fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        if (isResearcher)
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            icon: const Icon(Icons.arrow_back, size: 15, color: Colors.white70),
            label: const Text('果農模式', style: TextStyle(fontSize: 11.5, color: Colors.white70)),
            onPressed: () {
              context.read<AppModeManager>().switchToFarmerMode();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('已恢復果農純淨模式'),
                  duration: Duration(seconds: 1),
                ),
              );
            },
          )
        else
          // 果農模式右側緊湊離線膠囊
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.offline_pin_rounded, size: 14, color: Colors.white),
                  SizedBox(width: 3),
                  Text(
                    '離線',
                    style: TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
