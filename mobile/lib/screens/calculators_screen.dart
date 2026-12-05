import 'package:flutter/material.dart';

import '../theme/sber_theme.dart';
import 'calculators/bonds_calculator.dart';
import 'calculators/credit_calculator.dart';
import 'calculators/deposit_calculator.dart';
import 'calculators/inflation_calculator.dart';
import 'calculators/mortgage_calculator.dart';
import 'calculators/ofz_calculator.dart';
import 'calculators/real_estate_calculator.dart';

/// Каталог бесплатных калькуляторов.
///
/// Вместо тесной горизонтальной ленты вкладок показываем все инструменты
/// сразу: так пользователь видит выбор и не листает вслепую.
class CalculatorsScreen extends StatelessWidget {
  const CalculatorsScreen({super.key});

  static final List<CalculatorEntry> entries = [
    CalculatorEntry(
      title: 'Вклад',
      subtitle: 'Сложный процент, пополнения и налог',
      category: 'Доход',
      icon: Icons.savings_outlined,
      accent: SberColors.green,
      builder: () => const DepositCalculator(),
    ),
    CalculatorEntry(
      title: 'ОФЗ',
      subtitle: 'Купоны, цена и доходность к погашению',
      category: 'Доход',
      icon: Icons.account_balance_outlined,
      accent: SberColors.greenDark,
      builder: () => const OfzCalculator(),
    ),
    CalculatorEntry(
      title: 'Облигации',
      subtitle: 'Купон, риск эмитента и налоги',
      category: 'Доход',
      icon: Icons.business_center_outlined,
      accent: SberColors.violet,
      builder: () => const BondsCalculator(),
    ),
    CalculatorEntry(
      title: 'Недвижимость',
      subtitle: 'Аренда, рост цены и окупаемость',
      category: 'Капитал',
      icon: Icons.home_work_outlined,
      accent: SberColors.brown,
      builder: () => const RealEstateCalculator(),
    ),
    CalculatorEntry(
      title: 'Ипотека',
      subtitle: 'Платёж, переплата и вычет',
      category: 'Кредит',
      icon: Icons.apartment_outlined,
      accent: SberColors.greenDark,
      builder: () => const MortgageCalculator(),
    ),
    CalculatorEntry(
      title: 'Кредит',
      subtitle: 'Платёж и полная стоимость',
      category: 'Кредит',
      icon: Icons.request_quote_outlined,
      accent: SberColors.amber,
      builder: () => const CreditCalculator(),
    ),
    CalculatorEntry(
      title: 'Инфляция',
      subtitle: 'Что станет с деньгами через годы',
      category: 'Деньги',
      icon: Icons.trending_down,
      accent: SberColors.blue,
      builder: () => const InflationCalculator(),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 620
            ? 3
            : constraints.maxWidth >= 360
            ? 2
            : 1;
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Text(
              'ИНСТРУМЕНТЫ',
              style: theme.textTheme.labelSmall?.copyWith(
                color: SberColors.greenDark,
              ),
            ),
            const SizedBox(height: 6),
            Text('Калькуляторы', style: theme.textTheme.displaySmall),
            const SizedBox(height: 8),
            Text(
              'Семь расчётов с налогами и инфляцией. Бесплатно, без регистрации и токенов.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 14),
            const Align(
              alignment: Alignment.centerLeft,
              child: _FreePill(),
            ),
            const SizedBox(height: 22),
            GridView.builder(
              itemCount: entries.length,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: columns == 1 ? 142 : 164,
              ),
              itemBuilder: (context, index) => _CalculatorCard(
                entry: entries[index],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 17,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Расчёты приблизительные и не являются индивидуальной инвестиционной или налоговой рекомендацией.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        height: 1.4,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class CalculatorEntry {
  const CalculatorEntry({
    required this.title,
    required this.subtitle,
    required this.category,
    required this.icon,
    required this.accent,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final String category;
  final IconData icon;
  final Color accent;
  final Widget Function() builder;
}

class _FreePill extends StatelessWidget {
  const _FreePill();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: SberColors.greenSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.lock_open,
            size: 14,
            color: SberColors.greenDark,
          ),
          const SizedBox(width: 6),
          Text(
            '0 ₽ · токены не нужны',
            style: theme.textTheme.labelMedium?.copyWith(
              color: SberColors.greenDark,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _CalculatorCard extends StatelessWidget {
  const _CalculatorCard({required this.entry});

  final CalculatorEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Material(
      color: theme.colorScheme.surface,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          FocusScope.of(context).unfocus();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => CalculatorDetailScreen(entry: entry),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 13, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(
                alpha: dark ? 0.9 : 0.8,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: entry.accent.withValues(alpha: dark ? 0.22 : 0.12),
                    ),
                    child: Icon(entry.icon, size: 20, color: entry.accent),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.north_east_rounded,
                    size: 16,
                    color: theme.colorScheme.onSurfaceVariant.withValues(
                      alpha: 0.7,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                entry.category.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 8.5,
                  letterSpacing: 0.7,
                  color: entry.accent,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                entry.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                entry.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  height: 1.3,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CalculatorDetailScreen extends StatelessWidget {
  const CalculatorDetailScreen({super.key, required this.entry});

  final CalculatorEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 64,
        leadingWidth: 56,
        leading: IconButton(
          tooltip: 'Назад',
          icon: const Icon(Icons.arrow_back_rounded, size: 22),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              entry.title,
              style: theme.textTheme.titleLarge?.copyWith(fontSize: 17),
            ),
            const SizedBox(height: 1),
            Text(
              entry.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 10,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 18),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: SberColors.greenSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '0 ₽',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontSize: 10.5,
                    color: SberColors.greenDark,
                  ),
                ),
              ),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
      body: SafeArea(top: false, child: entry.builder()),
    );
  }
}
