import 'package:flutter/material.dart';

import '../models/auth_models.dart';
import '../models/token_models.dart';
import '../services/api_client.dart';
import '../theme/sber_theme.dart';
import '../widgets/billing_sheet.dart';

/// Профиль: аккаунт, токены, Premium и настройки приложения.
///
/// Раньше эти действия были спрятаны в меню в правом верхнем углу.
/// Отдельная вкладка делает их предсказуемыми и разгружает главный экран.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.api,
    required this.user,
    required this.tokens,
    required this.isDark,
    required this.onToggleTheme,
    required this.onRefreshTokens,
    required this.onWatchAd,
    required this.onEditServer,
    required this.onLogout,
    required this.onSignIn,
  });

  final ApiClient api;
  final AuthUser? user;
  final TokenStatus? tokens;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final Future<void> Function() onRefreshTokens;
  final VoidCallback onWatchAd;
  final Future<void> Function() onEditServer;
  final Future<void> Function() onLogout;
  final VoidCallback onSignIn;

  static const String appVersion = '0.7.0';

  Future<void> _openBilling(BuildContext context, BillingTab tab) async {
    await openBillingSheet(
      context,
      api: api,
      initialTab: tab,
      onUpdated: onRefreshTokens,
    );
    await onRefreshTokens();
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Выйти из аккаунта?'),
        content: const Text(
          'Сохранённая сессия будет удалена. Чтобы вернуться, понадобится email и пароль.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Остаться'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: SberColors.red,
              minimumSize: const Size(0, 44),
            ),
            child: const Text('Выйти'),
          ),
        ],
      ),
    );
    if (confirmed == true) await onLogout();
  }

  Future<void> _showAbout(BuildContext context) async {
    final theme = Theme.of(context);
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                gradient: const LinearGradient(
                  colors: [SberColors.greenBright, SberColors.greenDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              alignment: Alignment.center,
              child: const Text(
                'Ф',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: Text('ФинХелл')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Версия $appVersion · Android',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Планировщик капитала: помогает собрать портфель под вашу '
              'цель, срок и отношение к риску.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 10),
            const Text(
              'Данные: Банк России и Московская биржа. Расчёты выполняются '
              'на вашем сервере ФинХелл.',
              style: TextStyle(fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 14),
            Text(
              'Не является индивидуальной инвестиционной рекомендацией.',
              style: TextStyle(
                fontSize: 11,
                height: 1.4,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('licenses'),
            style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
            child: const Text('Лицензии'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            child: const Text('Закрыть'),
          ),
        ],
      ),
    );
    if (action == 'licenses' && context.mounted) {
      showLicensePage(
        context: context,
        applicationName: 'ФинХелл',
        applicationVersion: appVersion,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final user = this.user;
    final premium = tokens?.premium ?? false;
    final balance = tokens?.tokens;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
      children: [
        Text(
          'АККАУНТ',
          style: theme.textTheme.labelSmall?.copyWith(
            color: SberColors.greenDark,
          ),
        ),
        const SizedBox(height: 6),
        Text('Профиль', style: theme.textTheme.displaySmall),
        const SizedBox(height: 16),
        if (user == null)
          _guestCard(theme)
        else ...[
          _ProfileHeader(
            user: user,
            premium: premium,
            until: tokens?.premiumUntil,
          ),
          const SizedBox(height: 14),
          _tokensCard(context, theme, premium: premium, balance: balance),
        ],
        const SizedBox(height: 22),
        Text(
          'НАСТРОЙКИ',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 8),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              _SettingRow(
                icon: isDark ? Icons.dark_mode : Icons.light_mode,
                title: 'Тема оформления',
                subtitle: isDark ? 'Тёмная' : 'Светлая',
                onTap: onToggleTheme,
                trailing: Switch.adaptive(
                  value: isDark,
                  onChanged: (_) => onToggleTheme(),
                ),
              ),
              _rowDivider(theme),
              _SettingRow(
                icon: Icons.dns_outlined,
                title: 'Адрес сервера',
                subtitle: api.baseUrl,
                onTap: onEditServer,
                trailing: Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              _rowDivider(theme),
              _SettingRow(
                icon: Icons.info_outline,
                title: 'О приложении',
                subtitle: 'Версия $appVersion · Android',
                onTap: () => _showAbout(context),
                trailing: Icon(
                  Icons.chevron_right,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              if (user != null) ...[
                _rowDivider(theme),
                _SettingRow(
                  icon: Icons.logout,
                  title: 'Выйти из аккаунта',
                  titleColor: SberColors.red,
                  iconColor: SberColors.red,
                  onTap: () => _confirmLogout(context),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'ФинХелл · версия $appVersion',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 10.5,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Не индивидуальная инвестиционная рекомендация',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(
            fontSize: 10,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }

  Widget _guestCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: SberColors.green.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: SberColors.greenSoft,
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: SberColors.greenDark,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Вы в гостевом режиме',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Калькуляторы доступны без ограничений',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        height: 1.35,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Войдите или создайте бесплатный аккаунт, чтобы строить прогноз '
            'капитала, сохранять расчёты и получать AI-разбор.',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11.5,
              height: 1.45,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onSignIn,
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Войти или зарегистрироваться'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(46),
                textStyle: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tokensCard(
    BuildContext context,
    ThemeData theme, {
    required bool premium,
    required int? balance,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          colors: [Color(0xFF0A2E16), Color(0xFF115023), Color(0xFF17702F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: SberColors.greenDeep.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.1),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                child: Icon(
                  premium ? Icons.workspace_premium : Icons.toll_outlined,
                  color: SberColors.amber,
                  size: 21,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      premium ? 'PREMIUM' : 'ТОКЕНЫ',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: 9.5,
                        letterSpacing: 0.9,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      premium
                          ? 'Расчёты без ограничений'
                          : balance == null
                          ? 'Загружаем баланс…'
                          : '$balance ${_tokenWord(balance)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            premium
                ? 'Реклама и партнёрские блоки отключены. Спасибо, что поддерживаете проект.'
                : 'Один токен открывает полный расчёт. Токены можно получить за короткое видео или купить пакетом.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.72),
              fontSize: 11.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: () => _openBilling(
                    context,
                    premium ? BillingTab.premium : BillingTab.tokens,
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: SberColors.greenBright,
                    foregroundColor: const Color(0xFF05200C),
                    minimumSize: const Size(0, 44),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: Text(premium ? 'Управлять' : 'Пополнить'),
                ),
              ),
              if (!premium) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: onWatchAd,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      textStyle: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(Icons.play_circle_outline, size: 15),
                    label: Text('+${tokens?.adReward ?? 5} за видео'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _rowDivider(ThemeData theme) {
    return Divider(
      height: 1,
      indent: 62,
      endIndent: 16,
      color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
    );
  }

  static String _tokenWord(int value) {
    final mod10 = value % 10;
    final mod100 = value % 100;
    if (mod10 == 1 && mod100 != 11) return 'токен';
    if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) {
      return 'токена';
    }
    return 'токенов';
  }

}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.user,
    required this.premium,
    required this.until,
  });

  final AuthUser user;
  final bool premium;
  final String? until;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final name = user.name.trim().isEmpty ? 'Без имени' : user.name.trim();
    final initial = (user.name.trim().isEmpty ? user.email : user.name.trim())
        .substring(0, 1)
        .toUpperCase();
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.8),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [SberColors.greenBright, SberColors.greenDark],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                ),
                const SizedBox(height: 2),
                Text(
                  user.email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 7),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: premium
                        ? SberColors.amber.withValues(alpha: 0.14)
                        : theme.colorScheme.surfaceContainer,
                  ),
                  child: Text(
                    premium
                        ? 'Premium${until == null ? '' : ' до ${_shortDate(until!)}'}'
                        : 'Базовый план',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontSize: 9.5,
                      color: premium
                          ? const Color(0xFF8A5B00)
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _shortDate(String iso) {
    final date = DateTime.tryParse(iso);
    if (date == null) return iso;
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.'
        '${local.month.toString().padLeft(2, '0')}.${local.year}';
  }
}

class _SettingRow extends StatelessWidget {
  const _SettingRow({
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.titleColor,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = iconColor ?? SberColors.greenDark;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 11, 12, 11),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(11),
                color: color.withValues(alpha: 0.1),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: titleColor,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 1),
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              trailing!,
            ],
          ],
        ),
      ),
    );
  }
}
