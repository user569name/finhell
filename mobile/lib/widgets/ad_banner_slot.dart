import 'package:flutter/material.dart';

import '../theme/sber_theme.dart';

/// Карточка rewarded-рекламы и точка интеграции баннера.
///
/// Сейчас это понятный пользователю оффер «видео → токен», а не пустой
/// placeholder. При подключении AdMob / Yandex Mobile Ads сюда можно
/// поставить `AdWidget` вместо верхней части карточки, сохранив награду
/// и ссылку на Premium.
class AdBannerSlot extends StatelessWidget {
  const AdBannerSlot({
    super.key,
    this.onWatchAd,
    this.onGoPremium,
    this.reward = 5,
  });

  final VoidCallback? onWatchAd;
  final VoidCallback? onGoPremium;
  final int reward;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.fromLTRB(15, 13, 13, 11),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          colors: dark
              ? [const Color(0xFF121D15), const Color(0xFF17281B)]
              : [const Color(0xFFF7FBF7), const Color(0xFFEDF6EF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(
          color: dark ? Colors.white12 : SberColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  color: SberColors.green.withValues(alpha: dark ? 0.2 : 0.12),
                ),
                child: const Icon(
                  Icons.play_circle_outline,
                  size: 23,
                  color: SberColors.greenDark,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'реклама',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 8,
                        letterSpacing: 0.8,
                        color: const Color(0xFF8A5B00),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Ещё один расчёт — бесплатно',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Короткое видео · +$reward токенов',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (onWatchAd != null) ...[
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: onWatchAd,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    backgroundColor: SberColors.greenDark,
                    foregroundColor: Colors.white,
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text('+$reward'),
                ),
              ],
            ],
          ),
          if (onGoPremium != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onGoPremium,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 3,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.workspace_premium_outlined,
                        size: 13,
                        color: Color(0xFF8A5B00),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Убрать рекламу с Premium',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF8A5B00),
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 14,
                        color: Color(0xFF8A5B00),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
