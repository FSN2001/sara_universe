import 'package:flutter/material.dart';
import '../core/config/dev_mode_config.dart';
import 'dev_account_switcher_modal.dart';

/// A prominent visual indicator displayed during development sessions when
/// the temporary Dummy Authentication / Registration mode is active.
///
/// Guaranteed to never render in production release builds (`kReleaseMode == true`).
class DevModeBanner extends StatelessWidget {
  final EdgeInsetsGeometry padding;
  final bool showSubtitle;

  const DevModeBanner({
    super.key,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
    this.showSubtitle = true,
  });

  @override
  Widget build(BuildContext context) {
    if (!DevModeConfig.isDummyAuthMode) {
      return const SizedBox.shrink();
    }

    return InkWell(
      onTap: () => DevAccountSwitcherModal.show(context),
      child: Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: const Color(0xFFFFFBEB), // Soft amber background
          border: Border(
            bottom: BorderSide(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.4),
              width: 1.0,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Icon(
                Icons.engineering_rounded,
                color: Color(0xFFD97706),
                size: 18,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'DEVELOPMENT / DUMMY AUTH MODE',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF92400E),
                      letterSpacing: 0.5,
                    ),
                  ),
                  if (showSubtitle) ...[
                    const SizedBox(height: 2),
                    const Text(
                      'Tap to switch accounts or inspect active sessions.',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFFB45309),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFD97706),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.swap_horiz_rounded, size: 12, color: Colors.white),
                  SizedBox(width: 3),
                  Text(
                    'SWITCH',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
