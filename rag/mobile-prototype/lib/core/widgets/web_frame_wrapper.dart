import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../config/app_config.dart';

/// 僅在 Chrome (Web) 且桌面大螢幕開啟時，提供高擬真手機外框展示介面
/// 在真實 Android/iOS 實機上完全透傳原始 App，徹底防止橫向旋轉時誤判為桌面版
class WebFrameWrapper extends StatefulWidget {
  final Widget child;

  const WebFrameWrapper({
    super.key,
    required this.child,
  });

  @override
  State<WebFrameWrapper> createState() => _WebFrameWrapperState();
}

class _WebFrameWrapperState extends State<WebFrameWrapper> {
  bool _enableDeviceFrame = true;
  double _scale = 0.92;

  @override
  Widget build(BuildContext context) {
    // 嚴格限定僅在 Web 平台才啟用外框模擬，行動裝置實機一律原生效能渲染
    if (!kIsWeb) {
      return widget.child;
    }

    final screenSize = MediaQuery.of(context).size;
    final isDesktopWeb = screenSize.width > 600;

    if (!isDesktopWeb || !_enableDeviceFrame) {
      return widget.child;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0F141C),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0.0, -0.4),
                radius: 1.2,
                colors: [
                  Color(0xFF1E3322),
                  Color(0xFF111C14),
                  Color(0xFF0A0F0C),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withOpacity(0.15)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.phone_android, size: 16, color: Color(0xFF69F0AE)),
                          SizedBox(width: 6),
                          Text(
                            'Galaxy A33 模擬 (Web)',
                            style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      tooltip: _scale == 0.92 ? '放大 100%' : '適配螢幕 (92%)',
                      icon: Icon(
                        _scale == 0.92 ? Icons.zoom_in : Icons.zoom_out,
                        color: Colors.white70,
                      ),
                      onPressed: () {
                        setState(() {
                          _scale = (_scale == 0.92) ? 1.0 : 0.92;
                        });
                      },
                    ),
                    IconButton(
                      tooltip: '隱藏外框全螢幕',
                      icon: const Icon(Icons.fullscreen, color: Colors.white70),
                      onPressed: () {
                        setState(() {
                          _enableDeviceFrame = false;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          Center(
            child: Transform.scale(
              scale: _scale,
              child: Container(
                width: AppConfig.simulatedPhoneWidth,
                height: AppConfig.simulatedPhoneHeight,
                margin: const EdgeInsets.symmetric(vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(44),
                  border: Border.all(
                    color: const Color(0xFF2C3540),
                    width: 7,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.6),
                      blurRadius: 50,
                      spreadRadius: 10,
                      offset: const Offset(0, 18),
                    ),
                    BoxShadow(
                      color: const Color(0xFF2E7D32).withOpacity(0.18),
                      blurRadius: 80,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(37),
                  child: Stack(
                    children: [
                      widget.child,
                      Positioned(
                        top: 10,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: Container(
                            width: 13,
                            height: 13,
                            decoration: BoxDecoration(
                              color: const Color(0xFF050505),
                              shape: BoxShape.circle,
                              border: Border.all(color: const Color(0xFF333333), width: 1.5),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
