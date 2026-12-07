import 'package:flutter/material.dart';

import '../models/auth_models.dart';
import '../models/billing_models.dart';
import '../models/token_models.dart';
import '../services/api_client.dart';
import '../theme/sber_theme.dart';
import '../widgets/ad_banner_slot.dart';
import '../widgets/billing_sheet.dart';
import '../widgets/partner_offers.dart';
import '../widgets/rewarded_ad_dialog.dart';
import 'auth_screen.dart';
import 'calculators_screen.dart';
import 'profile_screen.dart';
import 'results_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.api,
    required this.session,
    required this.onAuthenticated,
    required this.onLogout,
    required this.isDark,
    required this.onToggleTheme,
    this.onBaseUrlChanged,
  });

  final ApiClient api;
  final AuthSession? session;
  final Future<void> Function(AuthSession session) onAuthenticated;
  final Future<void> Function() onLogout;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final Future<void> Function(String baseUrl)? onBaseUrlChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  bool get _signedIn => widget.session != null;

  final _capital = TextEditingController(text: '500000');
  final _monthly = TextEditingController(text: '20000');
  final _goal = TextEditingController(text: '1500000');
  final _expenses = TextEditingController(text: '50000');
  final _emergencyMonths = TextEditingController(text: '6');

  String _risk = 'moderate';
  String _liquidity = 'medium';
  bool _creditWillingness = false;
  String _creditType = 'mortgage';
  int _horizon = 60;
  int _paths = 10000;
  int _scenarios = 10;

  bool _loading = false;
  int _progress = 0;
  String _message = '';

  TokenStatus? _tokens;
  bool _tokensLoading = false;
  int _tokenRequest = 0;
  MonetizationInfo? _monetization;

  @override
  void initState() {
    super.initState();
    if (_signedIn) {
      _refreshTokens();
      _loadMonetization();
    }
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session?.token == widget.session?.token) return;
    if (widget.session == null) {
      _tokenRequest++;
      setState(() {
        _tokens = null;
        _monetization = null;
        _tokensLoading = false;
      });
      return;
    }
    _refreshTokens();
    _loadMonetization();
  }

  @override
  void dispose() {
    _capital.dispose();
    _monthly.dispose();
    _goal.dispose();
    _expenses.dispose();
    _emergencyMonths.dispose();
    super.dispose();
  }

  double _number(TextEditingController controller, [double fallback = 0]) {
    final raw = controller.text
        .trim()
        .replaceAll(' ', '')
        .replaceAll('\u00A0', '')
        .replaceAll(',', '.');
    return double.tryParse(raw) ?? fallback;
  }

  Map<String, dynamic> _payload() {
    final profile = <String, dynamic>{
      'capital': _number(_capital),
      'monthly': _number(_monthly),
      'horizon_months': _horizon,
      'risk_tolerance': _risk,
      'liquidity_need': _liquidity,
      'credit_willingness': _creditWillingness,
      'credit_type': _creditWillingness ? _creditType : 'none',
      'monthly_expenses': _number(_expenses),
      'emergency_fund_months': _number(_emergencyMonths).round(),
      'region': 'Москва',
    };
    final goal = _number(_goal);
    if (goal > 0) profile['goal_amount'] = goal;
    return {
      'profile': profile,
      'options': {
        'monte_carlo_paths': _paths,
        'distribution': 'normal',
        'seed': 42,
        'max_scenarios': _scenarios,
        'include_real_estate': true,
        'include_mortgage': true,
        'run_stress_tests': true,
      },
    };
  }

  Future<void> _refreshTokens() async {
    if (!_signedIn) return;
    final request = ++_tokenRequest;
    if (mounted) setState(() => _tokensLoading = true);
    try {
      final status = await widget.api.fetchTokenStatus();
      if (!mounted || request != _tokenRequest) return;
      setState(() => _tokens = status);
    } catch (_) {
      // Баланс обновится при следующем запросе или после расчёта.
    } finally {
      if (mounted && request == _tokenRequest) {
        setState(() => _tokensLoading = false);
      }
    }
  }

  Future<void> _loadMonetization() async {
    if (!_signedIn) return;
    try {
      final info = await widget.api.fetchMonetization();
      if (!mounted) return;
      setState(() => _monetization = info);
    } catch (_) {
      // Слоты и офферы необязательны: без них экран работает как раньше.
    }
  }

  Future<void> _openAuth({bool register = false}) async {
    if (!mounted) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => AuthScreen(
          api: widget.api,
          initialRegister: register,
          onAuthenticated: (session) async {
            await widget.onAuthenticated(session);
            if (mounted) Navigator.of(context).pop();
          },
          onBaseUrlChanged: widget.onBaseUrlChanged,
        ),
      ),
    );
  }

  Future<void> _openBillingSheet({BillingTab tab = BillingTab.premium}) async {
    if (!_signedIn) {
      await _openAuth();
      return;
    }
    await openBillingSheet(
      context,
      api: widget.api,
      initialTab: tab,
      onUpdated: _refreshTokens,
    );
    if (!mounted) return;
    await _refreshTokens();
  }

  Future<void> _openAdDialog({bool insufficient = false}) async {
    if (!_signedIn) {
      await _openAuth();
      return;
    }
    var status = _tokens;
    if (status == null) {
      await _refreshTokens();
      if (!mounted) return;
      status = _tokens;
    }
    if (!mounted) return;
    if (status == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Не удалось получить баланс токенов. Проверьте адрес сервера и соединение.',
          ),
        ),
      );
      return;
    }
    final readyStatus = status;
    final credited = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => RewardedAdDialog(
        api: widget.api,
        status: readyStatus,
        reason: insufficient
            ? AdDialogReason.insufficient
            : AdDialogReason.manual,
      ),
    );
    if (!mounted) return;
    await _refreshTokens();
    if (!mounted || credited != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Токены начислены. Баланс: ${_tokens?.tokens ?? readyStatus.tokens}.',
        ),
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

  Future<void> _run() async {
    if (_loading) return;
    if (!_signedIn) {
      await _openAuth();
      return;
    }
    if (_number(_capital) <= 0 && _number(_monthly) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Укажите стартовый капитал или пополнение в месяц.'),
        ),
      );
      return;
    }
    final cost =
        _tokens?.effectiveCalculationCost ?? _tokens?.calculationCost ?? 1;
    if (_tokens != null && !_tokens!.premium && _tokens!.tokens < cost) {
      await _openAdDialog(insufficient: true);
      return;
    }
    setState(() {
      _loading = true;
      _progress = 1;
      _message = 'Отправляем запрос…';
    });
    try {
      final jobId = await widget.api.startOptimization(_payload());
      // Расчёт списывает токен сразу при постановке в очередь.
      await _refreshTokens();
      while (mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 900));
        final job = await widget.api.fetchJob(jobId);
        if (!mounted) return;
        setState(() {
          _progress = job.progress;
          _message = job.message;
        });
        if (job.status == 'done' && job.result != null) {
          setState(() {
            _loading = false;
            _progress = 0;
            _message = '';
          });
          await _refreshTokens();
          if (!mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ResultsScreen(
                api: widget.api,
                result: job.result!,
                onToggleTheme: widget.onToggleTheme,
              ),
            ),
          );
          await _refreshTokens();
          return;
        }
        if (job.status == 'error') {
          throw ApiException(job.error ?? 'Не удалось выполнить расчёт.');
        }
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _progress = 0;
        _message = '';
      });
      await _refreshTokens();
      if (!mounted) return;
      if (error.isInsufficientTokens) {
        await _openAdDialog(insufficient: true);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Ошибка расчёта: ${error.message}')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _progress = 0;
        _message = '';
      });
      await _refreshTokens();
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Ошибка расчёта: $error')));
    }
  }

  Future<void> _editServer() async {
    final controller = TextEditingController(text: widget.api.baseUrl);
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Адрес сервера'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text.rich(
              TextSpan(
                style: TextStyle(fontSize: 12, height: 1.45),
                children: [
                  TextSpan(
                    text: 'Приложение подключается к вашему серверу ФинХелл. '
                        'На телефоне укажите IP компьютера в той же Wi-Fi '
                        'сети.\n',
                  ),
                  TextSpan(
                    text: 'Для телефона:\n',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: 'http://192.168.1.10:8002\n'),
                  TextSpan(
                    text: 'Для эмулятора:\n',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  TextSpan(text: 'http://10.0.2.2:8002'),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(labelText: 'Адрес API'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: TextButton.styleFrom(minimumSize: const Size(0, 44)),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (!mounted || value == null) return;
    final normalized = value.replaceAll(RegExp(r'/+$'), '');
    if (!normalized.startsWith('http://') &&
        !normalized.startsWith('https://')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Адрес должен начинаться с http:// или https://'),
        ),
      );
      return;
    }
    setState(() => widget.api.baseUrl = normalized);
    await widget.onBaseUrlChanged?.call(normalized);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Сервер: $normalized')));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: _appBar(theme),
      body: IndexedStack(
        index: _tab,
        children: [
          _planTab(theme),
          const CalculatorsScreen(),
          ProfileScreen(
            api: widget.api,
            user: widget.session?.user,
            tokens: _tokens,
            isDark: widget.isDark,
            onToggleTheme: widget.onToggleTheme,
            onRefreshTokens: _refreshTokens,
            onWatchAd: () {
              _openAdDialog();
            },
            onEditServer: _editServer,
            onLogout: widget.onLogout,
            onSignIn: () {
              _openAuth();
            },
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) {
          FocusScope.of(context).unfocus();
          setState(() => _tab = value);
          if (_signedIn && (value == 0 || value == 2)) _refreshTokens();
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.insights_outlined),
            selectedIcon: Icon(Icons.insights),
            label: 'План',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Калькуляторы',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Профиль',
          ),
        ],
      ),
    );
  }

  AppBar _appBar(ThemeData theme) {
    final subtitle = switch (_tab) {
      0 => 'планировщик капитала',
      1 => 'бесплатные расчёты',
      _ => 'аккаунт и настройки',
    };
    return AppBar(
      toolbarHeight: 64,
      title: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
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
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ФинХелл',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontSize: 16,
                  height: 1.15,
                ),
              ),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 9.5,
                  height: 1.25,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        if (_signedIn) _tokenChip(theme) else _loginButton(theme),
        const SizedBox(width: 16),
      ],
    );
  }

  Widget _loginButton(ThemeData theme) {
    return Tooltip(
      message: 'Войти или зарегистрироваться',
      child: Material(
        color: SberColors.greenSoft,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => _openAuth(),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: SberColors.greenDark.withValues(alpha: 0.16),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.login_rounded, size: 15, color: SberColors.greenDark),
                SizedBox(width: 5),
                Text(
                  'Войти',
                  style: TextStyle(
                    color: SberColors.greenDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tokenChip(ThemeData theme) {
    final premium = _tokens?.premium ?? false;
    final balance = _tokens?.tokens;
    final accent = premium ? const Color(0xFF8A5B00) : SberColors.greenDark;
    final background = premium
        ? SberColors.amber.withValues(alpha: 0.16)
        : SberColors.greenSoft;
    return Tooltip(
      message: premium
          ? 'Premium активен'
          : 'Баланс токенов. Нажмите, чтобы пополнить.',
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: () => _openBillingSheet(
            tab: premium ? BillingTab.premium : BillingTab.tokens,
          ),
          child: Container(
            height: 34,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: accent.withValues(alpha: 0.16)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_tokensLoading && balance == null)
                  SizedBox(
                    width: 13,
                    height: 13,
                    child: CircularProgressIndicator(
                      strokeWidth: 1.8,
                      color: accent,
                    ),
                  )
                else
                  Icon(
                    premium ? Icons.workspace_premium : Icons.toll_outlined,
                    size: 15,
                    color: accent,
                  ),
                const SizedBox(width: 5),
                Text(
                  premium ? 'PRO' : (balance == null ? '—' : '$balance'),
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (!premium) ...[
                  const SizedBox(width: 3),
                  Icon(Icons.add_rounded, size: 13, color: accent),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _planTab(ThemeData theme) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final premium = _tokens?.premium ?? false;
    final showAds =
        _signedIn && !premium && _monetization?.ads.enabled != false;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              _hero(theme),
              if (!_signedIn) ...[
                const SizedBox(height: 12),
                _guestPlanCard(theme),
              ],
              const SizedBox(height: 16),
              _stepCard(
                theme,
                number: '1',
                title: 'Старт и цель',
                subtitle: 'С чего начинаете и к чему идёте',
                children: [
                  _moneyField(_capital, 'Стартовый капитал'),
                  const SizedBox(height: 12),
                  _moneyField(_monthly, 'Пополнение в месяц'),
                  const SizedBox(height: 12),
                  _moneyField(
                    _goal,
                    'Цель по капиталу',
                    helper: 'Необязательно: можно оставить пустым',
                  ),
                  const SizedBox(height: 12),
                  _horizonField(),
                ],
              ),
              const SizedBox(height: 12),
              _stepCard(
                theme,
                number: '2',
                title: 'Риск и комфорт',
                subtitle: 'Насколько спокойно относитесь к просадке',
                children: [
                  Text('Допустимый риск', style: _label(theme)),
                  const SizedBox(height: 8),
                  _riskPicker(theme),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    value: _liquidity,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Доступ к деньгам',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'high',
                        child: Text('Нужен в любой момент'),
                      ),
                      DropdownMenuItem(
                        value: 'medium',
                        child: Text('Часть — надолго'),
                      ),
                      DropdownMenuItem(
                        value: 'low',
                        child: Text('Можно заморозить'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _liquidity = value);
                    },
                  ),
                  const SizedBox(height: 12),
                  _moneyField(_expenses, 'Расходы в месяц'),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emergencyMonths,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    decoration: const InputDecoration(
                      labelText: 'Подушка, мес.',
                      helperText: 'Сколько месяцев расходов держите запасом',
                    ),
                  ),
                  const SizedBox(height: 12),
                  _creditToggle(theme),
                ],
              ),
              const SizedBox(height: 12),
              _stepCard(
                theme,
                number: '3',
                title: 'Точность расчёта',
                subtitle: 'Обычно менять не нужно — значения уже оптимальные',
                children: [
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(top: 4),
                    title: const Text(
                      'Параметры Монте-Карло',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      '$_paths траекторий · $_scenarios вариантов портфеля',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: _paths,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Траектории',
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 1000,
                                  child: Text('1 000'),
                                ),
                                DropdownMenuItem(
                                  value: 5000,
                                  child: Text('5 000'),
                                ),
                                DropdownMenuItem(
                                  value: 10000,
                                  child: Text('10 000'),
                                ),
                                DropdownMenuItem(
                                  value: 20000,
                                  child: Text('20 000'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _paths = value);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              value: _scenarios,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Портфели',
                              ),
                              items: const [
                                DropdownMenuItem(value: 10, child: Text('10')),
                                DropdownMenuItem(value: 12, child: Text('12')),
                                DropdownMenuItem(value: 18, child: Text('18')),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setState(() => _scenarios = value);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Больше траекторий — точнее диапазон, но дольше расчёт.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 10.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              if (showAds) ...[
                const SizedBox(height: 18),
                AdBannerSlot(
                  reward: _tokens?.adReward ?? 5,
                  onWatchAd: () => _openAdDialog(),
                  onGoPremium: () => _openBillingSheet(),
                ),
              ],
              if (_signedIn &&
                  !premium &&
                  (_monetization?.offers.isNotEmpty ?? false)) ...[
                const SizedBox(height: 18),
                PartnerOffersSection(
                  offers: _monetization!.offers,
                  disclosure: _monetization!.disclosure,
                ),
              ],
              const SizedBox(height: 16),
              Text(
                'Данные Банка России и MOEX ISS · не индивидуальная инвестиционная рекомендация',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontSize: 9.5,
                  height: 1.4,
                  color: theme.colorScheme.onSurfaceVariant.withValues(
                    alpha: 0.8,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (!keyboardOpen) _actionDock(theme, premium: premium),
      ],
    );
  }

  Widget _hero(ThemeData theme) {
    return Container(
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          colors: [Color(0xFF063A13), Color(0xFF0B6321), Color(0xFF158A3A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: SberColors.greenDeep.withValues(alpha: 0.22),
            blurRadius: 26,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -54,
            top: -66,
            child: Container(
              width: 190,
              height: 190,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 28,
                ),
              ),
            ),
          ),
          Positioned(
            right: 40,
            bottom: -94,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.045),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 19),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                    ),
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                  child: Text(
                    'ПЕРСОНАЛЬНЫЙ ПЛАН',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'План капитала,\nа не прогноз.',
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: Colors.white,
                    fontSize: 31,
                    height: 1.06,
                    letterSpacing: -1.1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Три шага — и вы увидите диапазон исходов, просадку и шанс достичь цели.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.76),
                    fontSize: 12.5,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 15),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: const [
                    _HeroChip(
                      icon: Icons.timeline_rounded,
                      text: '10 000 путей',
                    ),
                    _HeroChip(
                      icon: Icons.shield_outlined,
                      text: '3 профиля риска',
                    ),
                    _HeroChip(icon: Icons.auto_awesome, text: 'AI-разбор'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _guestPlanCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: SberColors.green.withValues(alpha: 0.22)),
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
                  shape: BoxShape.circle,
                  color: SberColors.greenSoft,
                  border: Border.all(
                    color: SberColors.green.withValues(alpha: 0.2),
                  ),
                ),
                child: const Icon(
                  Icons.lock_outline,
                  size: 19,
                  color: SberColors.greenDark,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Прогноз — после входа',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Калькуляторы уже доступны без регистрации',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        height: 1.35,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Создайте бесплатный аккаунт, чтобы построить план капитала, '
            'увидеть диапазон исходов и сохранить доступ к расчётам.',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 11,
              height: 1.45,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => _openAuth(),
              icon: const Icon(Icons.login_rounded, size: 17),
              label: const Text('Войти или создать аккаунт'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                textStyle: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stepCard(
    ThemeData theme, {
    required String number,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 27,
                height: 27,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: SberColors.greenSoft,
                  border: Border.all(
                    color: SberColors.green.withValues(alpha: 0.18),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  number,
                  style: const TextStyle(
                    color: SberColors.greenDark,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        height: 1.35,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }

  Widget _riskPicker(ThemeData theme) {
    const options = [
      ('conservative', 'Низкий', Icons.shield_outlined),
      ('moderate', 'Средний', Icons.balance),
      ('aggressive', 'Высокий', Icons.trending_up_rounded),
    ];
    return Row(
      children: [
        for (var i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: _RiskTile(
              label: options[i].$2,
              icon: options[i].$3,
              selected: _risk == options[i].$1,
              onTap: () => setState(() => _risk = options[i].$1),
            ),
          ),
        ],
      ],
    );
  }

  Widget _creditToggle(ThemeData theme) {
    return Column(
      children: [
        Material(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              setState(() {
                _creditWillingness = !_creditWillingness;
                if (_creditWillingness && _creditType == 'none') {
                  _creditType = 'mortgage';
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 9, 8, 9),
              child: Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 19,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Рассмотреть кредит',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 12.5,
                          ),
                        ),
                        Text(
                          'Добавим сценарии с ипотечным плечом',
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _creditWillingness,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onChanged: (value) {
                      setState(() {
                        _creditWillingness = value;
                        if (value && _creditType == 'none') {
                          _creditType = 'mortgage';
                        }
                      });
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.topCenter,
          child: _creditWillingness
              ? Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: DropdownButtonFormField<String>(
                    value: _creditType,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Тип кредита',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'mortgage',
                        child: Text('Ипотека'),
                      ),
                      DropdownMenuItem(
                        value: 'consumer',
                        child: Text('Потребительский'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _creditType = value);
                    },
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _actionDock(ThemeData theme, {required bool premium}) {
    final signedIn = _signedIn;
    final cost =
        _tokens?.effectiveCalculationCost ?? _tokens?.calculationCost ?? 1;
    final balance = _tokens?.tokens;
    final enough =
        !signedIn || premium || balance == null || balance >= cost;
    final String costLine;
    if (!signedIn) {
      costLine = 'Прогноз — после входа';
    } else if (premium) {
      costLine = 'Premium · расчёт без токенов';
    } else if (balance == null) {
      costLine = 'Стоимость: $cost ${_tokenWord(cost)}';
    } else if (enough) {
      costLine = 'Стоимость: $cost ${_tokenWord(cost)} · баланс $balance';
    } else {
      costLine = 'Не хватает токенов: нужно $cost, на балансе $balance';
    }
    // На узких экранах кнопка уже, а подпись переносится на две строки,
    // чтобы стоимость и подсказка не обрезались многоточием.
    final compact = MediaQuery.sizeOf(context).width < 380;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 3,
            child: Opacity(
              opacity: _loading ? 1 : 0,
              child: LinearProgressIndicator(
                value: _loading ? _progress / 100 : 0,
                minHeight: 3,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      costLine,
                      maxLines: compact ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: enough
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.error,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _loading
                          ? (_message.isEmpty ? 'Считаем сценарии…' : _message)
                          : !signedIn
                          ? 'Калькуляторы уже открыты без регистрации'
                          : enough
                          ? 'Занимает несколько секунд'
                          : 'Посмотрите видео или пополните баланс',
                      maxLines: compact ? 2 : 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontSize: 10,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: compact ? 132 : 156,
                child: FilledButton(
                  onPressed: _loading
                      ? null
                      : signedIn
                      ? _run
                      : () => _openAuth(),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  child: _loading
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text('$_progress%'),
                          ],
                        )
                      : Text(signedIn ? 'Рассчитать' : 'Войти'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  TextStyle _label(ThemeData theme) => TextStyle(
    fontSize: 11.5,
    fontWeight: FontWeight.w700,
    color: theme.colorScheme.onSurfaceVariant,
  );

  Widget _moneyField(
    TextEditingController controller,
    String label, {
    String? helper,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      decoration: InputDecoration(
        labelText: label,
        suffixText: '₽',
        helperText: helper,
        helperMaxLines: 2,
      ),
    );
  }

  Widget _horizonField() {
    return DropdownButtonFormField<int>(
      value: _horizon,
      isExpanded: true,
      decoration: const InputDecoration(labelText: 'Срок'),
      items: const [
        DropdownMenuItem(value: 12, child: Text('1 год')),
        DropdownMenuItem(value: 24, child: Text('2 года')),
        DropdownMenuItem(value: 36, child: Text('3 года')),
        DropdownMenuItem(value: 60, child: Text('5 лет')),
        DropdownMenuItem(value: 84, child: Text('7 лет')),
        DropdownMenuItem(value: 120, child: Text('10 лет')),
        DropdownMenuItem(value: 180, child: Text('15 лет')),
        DropdownMenuItem(value: 240, child: Text('20 лет')),
      ],
      onChanged: (value) {
        if (value != null) setState(() => _horizon = value);
      },
    );
  }
}

class _HeroChip extends StatelessWidget {
  const _HeroChip({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: Colors.white.withValues(alpha: 0.8)),
          const SizedBox(width: 5),
          Text(
            text,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _RiskTile extends StatelessWidget {
  const _RiskTile({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = selected ? SberColors.greenDark : theme.colorScheme.onSurfaceVariant;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: selected
                  ? (dark
                        ? SberColors.green.withValues(alpha: 0.2)
                        : SberColors.greenSoft)
                  : theme.colorScheme.surfaceContainer,
              border: Border.all(
                color: selected
                    ? SberColors.green.withValues(alpha: 0.55)
                    : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: accent),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected
                        ? (dark ? const Color(0xFFCFF5D9) : SberColors.greenDeep)
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
