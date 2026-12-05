import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/billing_models.dart';
import '../services/api_client.dart';
import '../theme/sber_theme.dart';

enum BillingTab { premium, tokens }

/// Открывает нижний лист с тарифами, оплатой и статусом Premium.
Future<void> openBillingSheet(
  BuildContext context, {
  required ApiClient api,
  required Future<void> Function() onUpdated,
  BillingTab initialTab = BillingTab.premium,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.52),
    builder: (_) => FractionallySizedBox(
      heightFactor: 0.93,
      child: BillingSheet(
        api: api,
        onUpdated: onUpdated,
        initialTab: initialTab,
      ),
    ),
  );
}

class BillingSheet extends StatefulWidget {
  const BillingSheet({
    super.key,
    required this.api,
    required this.onUpdated,
    this.initialTab = BillingTab.premium,
  });

  final ApiClient api;
  final Future<void> Function() onUpdated;
  final BillingTab initialTab;

  @override
  State<BillingSheet> createState() => _BillingSheetState();
}

class _Notice {
  const _Notice(this.message, {this.isError = false});

  final String message;
  final bool isError;
}

class _BillingSheetState extends State<BillingSheet>
    with WidgetsBindingObserver {
  late BillingTab _tab = widget.initialTab;
  BillingCatalog? _catalog;
  BillingStatus? _status;
  bool _loading = true;
  String? _loadError;

  String? _busyProductId;
  BillingOrder? _pendingOrder;
  bool _checking = false;
  bool _launchError = false;
  _Notice? _notice;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _pendingOrder != null &&
        !_checking) {
      _checkOrder(silent: true);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final catalogFuture = widget.api.fetchBillingCatalog();
      final statusFuture = widget.api.fetchBillingStatus();
      final catalog = await catalogFuture;
      final status = await statusFuture;
      if (!mounted) return;
      setState(() {
        _catalog = catalog;
        _status = status;
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = error.message;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Не удалось загрузить тарифы: $error';
      });
    }
  }

  Future<void> _buy(BillingProduct product) async {
    if (_busyProductId != null) return;
    setState(() {
      _busyProductId = product.id;
      _notice = null;
      _launchError = false;
    });
    try {
      final order = await widget.api.createBillingCheckout(
        productId: product.id,
      );
      if (!mounted) return;
      setState(() {
        _busyProductId = null;
        _pendingOrder = order;
        _notice = _Notice(
          order.demo
              ? 'Демо-режим: нажмите «Завершить демо», чтобы зачислить покупку без реальной оплаты. Страницу оплаты можно открыть отдельно.'
              : 'Открыли страницу оплаты в браузере. После оплаты вернитесь в приложение и нажмите «Проверить оплату».',
        );
      });
      if (!order.demo) {
        await _launchPayment(order, quiet: true);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _busyProductId = null;
        _notice = _Notice(error.message, isError: true);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busyProductId = null;
        _notice = _Notice('Не удалось создать платёж: $error', isError: true);
      });
    }
  }

  Future<void> _launchPayment(BillingOrder order, {bool quiet = false}) async {
    final raw = order.confirmationUrl;
    if (raw == null || raw.isEmpty) {
      if (!quiet) {
        _setNotice('Сервер не вернул ссылку на оплату.', isError: true);
      }
      return;
    }
    final uri = Uri.tryParse(raw);
    if (uri == null) {
      _setNotice('Ссылка на оплату повреждена.', isError: true);
      return;
    }
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    if (!opened) {
      setState(() => _launchError = true);
      _setNotice(
        'Не удалось открыть браузер. Ссылку на оплату можно выделить и скопировать ниже.',
        isError: true,
      );
    } else if (_launchError) {
      setState(() => _launchError = false);
    }
  }

  void _setNotice(String message, {bool isError = false}) {
    if (!mounted) return;
    setState(() => _notice = _Notice(message, isError: isError));
  }

  Future<void> _checkOrder({bool silent = false}) async {
    final pending = _pendingOrder;
    if (pending == null || _checking) return;
    setState(() {
      _checking = true;
      if (!silent) _notice = null;
    });
    try {
      final order = await widget.api.fetchBillingOrder(pending.id);
      if (!mounted) return;
      if (order.isSucceeded) {
        final status = await widget.api.fetchBillingStatus();
        if (!mounted) return;
        await _finishSuccess(order, status);
        return;
      }
      if (order.isCanceled) {
        setState(() {
          _checking = false;
          _pendingOrder = null;
          _launchError = false;
          _notice = const _Notice(
            'Платёж не прошёл. Можно выбрать другой тариф и попробовать снова.',
            isError: true,
          );
        });
        return;
      }
      setState(() {
        _checking = false;
        if (!silent) {
          _notice = const _Notice(
            'Платёж ещё обрабатывается. Проверьте статус через несколько секунд.',
          );
        }
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _notice = _Notice(error.message, isError: true);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _notice = _Notice('Не удалось проверить оплату: $error', isError: true);
      });
    }
  }

  Future<void> _completeDemo() async {
    final pending = _pendingOrder;
    if (pending == null || _checking) return;
    final demoToken = pending.demoToken;
    if (demoToken == null || demoToken.isEmpty) {
      _setNotice(
        'Демо-токен не найден. Откройте страницу оплаты или создайте заказ заново.',
        isError: true,
      );
      return;
    }
    setState(() {
      _checking = true;
      _notice = null;
    });
    try {
      final order = await widget.api.completeDemoOrder(
        orderId: pending.id,
        demoToken: demoToken,
      );
      final status = await widget.api.fetchBillingStatus();
      if (!mounted) return;
      await _finishSuccess(order, status);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _notice = _Notice(error.message, isError: true);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _notice = _Notice(
          'Не удалось завершить демо-оплату: $error',
          isError: true,
        );
      });
    }
  }

  Future<void> _finishSuccess(BillingOrder order, BillingStatus status) async {
    final premium = status.premium || order.isPremiumProduct;
    setState(() {
      _checking = false;
      _pendingOrder = null;
      _launchError = false;
      _status = status;
      _notice = _Notice(
        premium
            ? 'Premium активирован. Расчёты теперь без токенов, реклама отключена.'
            : 'Токены зачислены. Баланс: ${status.tokens}.',
      );
    });
    await widget.onUpdated();
  }

  String _dateLabel(String? iso) {
    if (iso == null || iso.isEmpty) return '';
    final date = DateTime.tryParse(iso);
    if (date == null) return '';
    final local = date.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    return '$day.$month.${local.year}';
  }

  String get _tabTitle =>
      _tab == BillingTab.premium ? 'Premium' : 'Пакеты токенов';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: theme.brightness == Brightness.dark ? 0.5 : 0.22,),
            blurRadius: 36,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 10, 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Premium и токены',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Платите только за нужное: пакет токенов или подписка без рекламы.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Закрыть',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, size: 22),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: _statusCard(theme),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: SizedBox(
                width: double.infinity,
                child: SegmentedButton<BillingTab>(
                  segments: const [
                    ButtonSegment(
                      value: BillingTab.premium,
                      icon: Icon(Icons.workspace_premium_outlined, size: 18),
                      label: Text('Premium'),
                    ),
                    ButtonSegment(
                      value: BillingTab.tokens,
                      icon: Icon(Icons.toll_outlined, size: 18),
                      label: Text('Токены'),
                    ),
                  ],
                  selected: {_tab},
                  showSelectedIcon: false,
                  onSelectionChanged: (value) {
                    setState(() => _tab = value.first);
                  },
                ),
              ),
            ),
            Expanded(child: _buildBody(theme)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_loading && _catalog == null) {
      return const Center(child: CircularProgressIndicator(strokeWidth: 2.6));
    }
    if (_loadError != null && _catalog == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 40,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 10),
              Text(
                _loadError!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }

    final catalog = _catalog!;
    final products = _tab == BillingTab.premium
        ? catalog.premiumProducts
        : catalog.tokenProducts;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        if (_notice != null) ...[
          _noticeCard(theme, _notice!),
          const SizedBox(height: 10),
        ],
        if (_pendingOrder != null) ...[
          _pendingCard(theme, _pendingOrder!),
          const SizedBox(height: 10),
        ],
        if (_tab == BillingTab.premium) ...[
          _benefitsCard(theme, catalog.premiumBenefits),
          const SizedBox(height: 12),
        ] else ...[
          _tokensInfoCard(theme),
          const SizedBox(height: 12),
        ],
        Text(
          _tabTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        ...products.map((product) => _productCard(theme, product)),
        if (products.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 28),
            child: Text(
              'Тарифы временно недоступны. Попробуйте обновить позже.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        const SizedBox(height: 6),
        Text(
          catalog.demo
              ? 'Демо-режим: оплата эмулируется, реальные деньги не списываются. Для приёма платежей задайте ключи ЮKassa.'
              : 'Оплата проходит через ЮKassa. После подтверждения платежа токены или Premium активируются автоматически.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 10,
            height: 1.4,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _statusCard(ThemeData theme) {
    final status = _status;
    if (status == null) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 10),
            Text('Проверяем баланс…', style: theme.textTheme.bodySmall),
          ],
        ),
      );
    }
    if (status.premium) {
      return Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [Color(0xFF0A2A12), Color(0xFF145B24), Color(0xFF6B4A08)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          border: Border.all(color: SberColors.amber.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
                border: Border.all(color: Colors.white24),
              ),
              child: const Icon(
                Icons.workspace_premium,
                color: SberColors.amber,
                size: 23,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'PREMIUM АКТИВЕН',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 9,
                      letterSpacing: 0.9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'до ${_dateLabel(status.premiumUntil)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Осталось ${status.premiumDaysLeft} дн. · расчёты без токенов',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: SberColors.amber.withValues(alpha: 0.18),
                border: Border.all(color: SberColors.amber.withValues(alpha: 0.4)),
              ),
              child: const Text(
                '0 токенов',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: theme.colorScheme.primary.withValues(alpha: 0.07),
        border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: SberColors.green.withValues(alpha: 0.12),
            ),
            child: const Icon(
              Icons.toll_outlined,
              color: SberColors.green,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'БЕСПЛАТНЫЙ РЕЖИМ',
                  style: TextStyle(
                    fontSize: 9,
                    letterSpacing: 0.9,
                    fontWeight: FontWeight.w800,
                    color: SberColors.greenDark,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${status.tokens} ${_tokenWord(status.tokens)}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${status.effectiveCalculationCost} ${_tokenWord(status.effectiveCalculationCost)} за расчёт · реклама включена',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _noticeCard(ThemeData theme, _Notice notice) {
    final color = notice.isError ? theme.colorScheme.error : SberColors.green;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            notice.isError ? Icons.error_outline : Icons.check_circle_outline,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              notice.message,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: notice.isError
                    ? theme.colorScheme.error
                    : theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pendingCard(ThemeData theme, BillingOrder order) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SberColors.amber.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SberColors.amber.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.pending_actions_outlined,
                size: 20,
                color: Color(0xFF8A5B00),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.demo ? 'Демо-заказ создан' : 'Ожидаем оплату',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                order.priceLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            order.title,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          if (_launchError && order.confirmationUrl != null) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: SelectableText(
                order.confirmationUrl!,
                style: theme.textTheme.bodySmall?.copyWith(fontSize: 10),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: _checking ? null : () => _checkOrder(),
                icon: _checking
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.verified_outlined, size: 18),
                label: Text(_checking ? 'Проверяем…' : 'Проверить оплату'),
              ),
              OutlinedButton.icon(
                onPressed: _checking ? null : () => _launchPayment(order),
                icon: const Icon(Icons.open_in_new, size: 17),
                label: const Text('Открыть оплату'),
              ),
              if (order.demo)
                TextButton(
                  onPressed: _checking ? null : _completeDemo,
                  child: const Text('Завершить демо'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _benefitsCard(ThemeData theme, List<String> benefits) {
    if (benefits.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: SberColors.amber.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: SberColors.amber.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: benefits
            .map(
              (benefit) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle,
                      size: 15,
                      color: Color(0xFF9A6A00),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        benefit,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _tokensInfoCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 18, color: SberColors.green),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Токены не сгорают и работают без подписки. Один расчёт оптимизатора списывает 1 токен, калькуляторы остаются бесплатными.',
              style: theme.textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _productCard(ThemeData theme, BillingProduct product) {
    final dark = theme.brightness == Brightness.dark;
    final premiumActive = _status?.premium ?? false;
    final featured = product.badge.isNotEmpty;
    final busy = _busyProductId == product.id;
    final period = product.isPremium
        ? (product.days >= 365 ? ' / год' : ' / месяц')
        : '';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 15),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: featured
            ? LinearGradient(
                colors: dark
                    ? [const Color(0xFF17281B), const Color(0xFF2C2411)]
                    : [const Color(0xFFF3FAF4), const Color(0xFFFFF8E8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        color: featured
            ? null
            : theme.colorScheme.surfaceContainerHighest.withValues(alpha: dark ? 0.32 : 0.42,),
        border: Border.all(
          color: featured
              ? SberColors.amber.withValues(alpha: 0.45)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: product.isPremium
                      ? SberColors.amber.withValues(alpha: 0.16)
                      : SberColors.green.withValues(alpha: 0.12),
                ),
                child: Text(
                  product.isPremium ? 'ПОДПИСКА' : 'ПАКЕТ',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w800,
                    color: product.isPremium
                        ? const Color(0xFF8A5B00)
                        : SberColors.greenDark,
                  ),
                ),
              ),
              const Spacer(),
              if (featured)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: SberColors.amber,
                  ),
                  child: Text(
                    product.badge,
                    style: const TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF3A2800),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            product.title,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          if (product.subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              product.subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                product.priceLabel,
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              if (period.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3, left: 3),
                  child: Text(
                    period,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          if (product.description.isNotEmpty) ...[
            const SizedBox(height: 5),
            Text(
              product.description,
              style: theme.textTheme.bodySmall?.copyWith(
                height: 1.35,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 8),
          ...product.features.map(
            (feature) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 1.5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.check, size: 14, color: SberColors.green),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      feature,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _busyProductId == null ? () => _buy(product) : null,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 44),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      product.isPremium && premiumActive
                          ? 'Продлить Premium'
                          : product.isPremium
                          ? 'Подключить Premium'
                          : 'Купить токены',
                    ),
            ),
          ),
        ],
      ),
    );
  }

  String _tokenWord(int value) {
    final mod10 = value % 10;
    final mod100 = value % 100;
    if (mod10 == 1 && mod100 != 11) return 'токен';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'токена';
    }
    return 'токенов';
  }
}
