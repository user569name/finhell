import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/billing_models.dart';
import '../theme/sber_theme.dart';

/// Партнёрские предложения под калькулятором. Скрываются для Premium.
class PartnerOffersSection extends StatelessWidget {
  const PartnerOffersSection({
    super.key,
    required this.offers,
    required this.disclosure,
  });

  final List<PartnerOffer> offers;
  final String disclosure;

  Future<void> _open(BuildContext context, PartnerOffer offer) async {
    final uri = Uri.tryParse(offer.url);
    if (uri == null) return;
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось открыть ссылку в браузере.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ПОЛЕЗНЫЕ ПРЕДЛОЖЕНИЯ',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 9,
                      letterSpacing: 0.9,
                      fontWeight: FontWeight.w800,
                      color: SberColors.greenDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Банки и брокеры для ваших целей',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: SberColors.amber.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'РЕКЛАМА',
                style: TextStyle(
                  fontSize: 8,
                  letterSpacing: 0.7,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF8A5B00),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 158,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: offers.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, index) =>
                _offerCard(context, theme, offers[index]),
          ),
        ),
        if (disclosure.isNotEmpty) ...[
          const SizedBox(height: 7),
          Text(
            disclosure,
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 9.5,
              height: 1.35,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.85),
            ),
          ),
        ],
      ],
    );
  }

  Widget _offerCard(BuildContext context, ThemeData theme, PartnerOffer offer) {
    final dark = theme.brightness == Brightness.dark;
    return SizedBox(
      width: 244,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _open(context, offer),
          child: Container(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: dark
                    ? [const Color(0xFF101812), const Color(0xFF14251A)]
                    : [const Color(0xFFF7FBF7), const Color(0xFFEDF6EE)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border.all(
                color: dark ? Colors.white24 : SberColors.line,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(6),
                    color: SberColors.green.withValues(alpha: 0.12),
                  ),
                  child: Text(
                    offer.tag,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 8.5,
                      letterSpacing: 0.6,
                      fontWeight: FontWeight.w800,
                      color: SberColors.greenDark,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  offer.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Expanded(
                  child: Text(
                    offer.subtitle,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      height: 1.35,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Row(
                  children: [
                    const Text(
                      'Перейти',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: SberColors.greenDark,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward,
                      size: 14,
                      color: SberColors.green.withValues(alpha: 0.9),
                    ),
                    const Spacer(),
                    if (offer.affiliate)
                      Text(
                        'партнёр',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 8.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
