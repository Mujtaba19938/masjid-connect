import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import 'onboarding_art.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final artHeight = constraints.maxHeight * 0.6;
          return Column(
            children: [
              SizedBox(
                height: artHeight,
                width: double.infinity,
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(painter: OnboardingArtPainter()),
                    ),
                    Positioned(
                      top: artHeight * 0.26,
                      left: 0,
                      right: 0,
                      child: Text(
                        AppConfig.appName,
                        textAlign: TextAlign.center,
                        style: AppText.display(size: 28),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: Column(
                      children: [
                        const _Divider(),
                        const SizedBox(height: 14),
                        Text(
                          'Stay Connected\nwith Your Masjid',
                          textAlign: TextAlign.center,
                          style: AppText.display(size: 27),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Jama\'ah times, gatherings and news from your '
                          'masjid — all in one place.',
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.85),
                            height: 1.45,
                          ),
                        ),
                        const Spacer(),
                        PillButton(
                          label: 'Start Now',
                          icon: Icons.nightlight_round,
                          style: PillStyle.white,
                          expand: true,
                          onPressed: () => context.go('/home'),
                        ),
                        const SizedBox(height: 16),
                        GestureDetector(
                          onTap: () => context.push('/login'),
                          child: Text.rich(
                            TextSpan(
                              text: 'Already have an account? ',
                              style: textTheme.bodySmall?.copyWith(
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                              children: const [
                                TextSpan(
                                  text: 'Log in',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Divider extends StatelessWidget {
  const _Divider();

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Container(height: 1, color: Colors.white.withValues(alpha: 0.6)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 30),
      child: Row(
        children: [
          line,
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: Icon(Icons.mosque_rounded, color: Colors.white, size: 20),
          ),
          line,
        ],
      ),
    );
  }
}
