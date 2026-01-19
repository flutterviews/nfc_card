import 'package:flutter/material.dart';
import 'package:nfc_card/theme.dart';

class EmptyState extends StatelessWidget {
  final VoidCallback? onScanPressed;
  final bool isNFCAvailable;

  const EmptyState({
    super.key,
    this.onScanPressed,
    required this.isNFCAvailable,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Center(
          child: SingleChildScrollView(
            padding: AppSpacing.paddingXl,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 560,
                minHeight: constraints.maxHeight - AppSpacing.paddingXl.vertical,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primaryContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isNFCAvailable ? Icons.contactless : Icons.nfc_outlined,
                      size: 80,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text(
                    isNFCAvailable
                        ? 'Hali kartalar yo\'q'
                        : 'NFC mavjud emas',
                    style: context.textStyles.headlineMedium?.bold,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isNFCAvailable
                        ? 'Kartani skanerlash uchun pastdagi tugmani bosing va kartangizni qurilmaga yaqinlashtiring'
                        : 'Qurilmangizda NFC mavjud emas yoki o\'chirilgan. NFC-ni yoqish uchun sozlamalarga o\'ting.',
                    style: context.textStyles.bodyLarge?.withColor(
                      Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (isNFCAvailable) ...[
                    const SizedBox(height: 40),
                    _buildFeatureItem(
                      context,
                      Icons.speed,
                      'Tez skanerlash',
                      'Soniyalar ichida ma\'lumot oling',
                    ),
                    const SizedBox(height: 16),
                    _buildFeatureItem(
                      context,
                      Icons.security,
                      'Xavfsiz saqlash',
                      'Ma\'lumotlar faqat qurilmangizda',
                    ),
                    const SizedBox(height: 16),
                    _buildFeatureItem(
                      context,
                      Icons.folder,
                      'Oson boshqarish',
                      'Barcha kartalaringiz bir joyda',
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeatureItem(BuildContext context, IconData icon, String title, String subtitle) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Theme.of(context).colorScheme.outline,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: Theme.of(context).colorScheme.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.textStyles.titleMedium?.semiBold,
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: context.textStyles.bodySmall?.withColor(
                    Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
