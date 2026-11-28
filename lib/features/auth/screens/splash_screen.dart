import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/logo_mark.dart';

/// First screen: logo for ~2 seconds, then go to Login.
/// (The router sends signed-in users straight to their home.)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), () {
      if (mounted) context.go('/login');
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: Stack(
        children: [
          Positioned(
            top: -90,
            right: -120,
            child: Container(
              width: 300,
              height: 300,
              decoration: const BoxDecoration(color: AppColors.paleRose, shape: BoxShape.circle),
            ),
          ),
          Positioned(
            bottom: -90,
            left: -90,
            child: Container(
              width: 240,
              height: 240,
              decoration: const BoxDecoration(color: AppColors.softNeutral, shape: BoxShape.circle),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // The logo already contains the name, so only a quiet tagline goes under it.
                const LogoMark(size: 160),
                const SizedBox(height: 14),
                Text(
                  'MOMENTS SIGNATURE BEAUTY SALON',
                  style: text.labelSmall?.copyWith(color: AppColors.muted, letterSpacing: 2.5),
                ),
                const SizedBox(height: 48),
                const _LoadingDots(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingDots extends StatelessWidget {
  const _LoadingDots();

  @override
  Widget build(BuildContext context) {
    Widget dot(double opacity) => Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: AppColors.rose.withValues(alpha: opacity),
            shape: BoxShape.circle,
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [dot(1), dot(0.55), dot(0.25)]);
  }
}
