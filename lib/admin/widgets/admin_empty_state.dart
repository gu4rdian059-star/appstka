import 'package:flutter/material.dart';
import '../theme/admin_theme.dart';

class AdminEmptyState extends StatelessWidget {
  final String title;
  final String description;
  final VoidCallback? onReset;
  final String resetLabel;

  const AdminEmptyState({
    super.key,
    required this.title,
    required this.description,
    this.onReset,
    this.resetLabel = 'Reset Filter',
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0x0F062056),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.search_off_rounded,
                size: 36,
                color: AdminTheme.deepNavy,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AdminTheme.headingL,
            ),
            const SizedBox(height: 6),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AdminTheme.textSecondary,
                height: 1.4,
              ),
            ),
            if (onReset != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: onReset,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(
                  resetLabel,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AdminTheme.deepNavy),
                  foregroundColor: AdminTheme.deepNavy,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AdminTheme.buttonRadius,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
