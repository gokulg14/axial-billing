import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/app_localizations.dart';
import '../settings/widgets/company_tab.dart';
import '../settings/widgets/language_tab.dart';
import '../settings/widgets/numbering_tab.dart';
import '../settings/widgets/rules_tab.dart';
import '../settings/widgets/tax_rates_tab.dart';

/// 3-step initial setup wizard reusing Settings tab form widgets.
class SetupWizardScreen extends ConsumerStatefulWidget {
  const SetupWizardScreen({super.key});

  @override
  ConsumerState<SetupWizardScreen> createState() => _SetupWizardScreenState();
}

class _SetupWizardScreenState extends ConsumerState<SetupWizardScreen> {
  final GlobalKey<CompanyTabState> _companyKey = GlobalKey<CompanyTabState>();
  final GlobalKey<RulesTabState> _rulesKey = GlobalKey<RulesTabState>();
  final GlobalKey<NumberingTabState> _numberingKey =
      GlobalKey<NumberingTabState>();
  final GlobalKey<LanguageTabState> _languageKey =
      GlobalKey<LanguageTabState>();

  int _step = 0;
  bool _advancing = false;

  Future<void> _onNext() async {
    if (_advancing) {
      return;
    }
    setState(() => _advancing = true);
    try {
      if (_step == 0) {
        final bool ok =
            await _companyKey.currentState?.save(showSavedToast: false) ??
            false;
        if (ok && mounted) {
          setState(() => _step = 1);
        }
        return;
      }
      if (_step == 1) {
        final bool ok =
            await _rulesKey.currentState?.save(showSavedToast: false) ?? false;
        if (ok && mounted) {
          setState(() => _step = 2);
        }
        return;
      }
      final bool numbersOk =
          await _numberingKey.currentState?.save(showSavedToast: false) ??
          false;
      if (!numbersOk) {
        return;
      }
      final bool languageOk =
          await _languageKey.currentState?.save(showSavedToast: false) ?? false;
      if (languageOk && mounted) {
        final AppLocalizations l10n = AppLocalizations.of(context);
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(SnackBar(content: Text(l10n.infoSaved)));
        context.go('/dashboard');
      }
    } finally {
      if (mounted) {
        setState(() => _advancing = false);
      }
    }
  }

  void _onBack() {
    if (_step > 0 && !_advancing) {
      setState(() => _step--);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ColorScheme colors = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final List<String> stepTitles = <String>[
      l10n.setupStepCompany,
      l10n.setupStepTaxAndRules,
      l10n.setupStepNumberingAndLang,
    ];

    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
            child: Row(
              children: <Widget>[
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(l10n.setupTitle, style: textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      '${l10n.setupStepCounter('${_step + 1}', '3')} — ${stepTitles[_step]}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                TextButton(
                  onPressed: _advancing ? null : () => context.go('/dashboard'),
                  child: Text(l10n.finishLater),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1),
          Expanded(child: _buildStepBody()),
          const Divider(height: 1, thickness: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Row(
              children: <Widget>[
                if (_step > 0)
                  OutlinedButton(
                    onPressed: _advancing ? null : _onBack,
                    child: Text(l10n.back),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _advancing ? null : _onNext,
                  child: Text(_step == 2 ? l10n.finish : l10n.next),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepBody() {
    switch (_step) {
      case 0:
        return CompanyTab(key: _companyKey, showSaveButton: false);
      case 1:
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool sideBySide = constraints.maxWidth >= 900;
            final Widget taxRates = const TaxRatesTab();
            final Widget rules = RulesTab(
              key: _rulesKey,
              showSaveButton: false,
            );
            if (sideBySide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: taxRates),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(child: rules),
                ],
              );
            }
            return Column(
              children: <Widget>[
                Expanded(child: taxRates),
                const Divider(height: 1, thickness: 1),
                Expanded(child: rules),
              ],
            );
          },
        );
      default:
        return LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool sideBySide = constraints.maxWidth >= 900;
            final Widget numbering = NumberingTab(
              key: _numberingKey,
              showSaveButton: false,
            );
            final Widget language = LanguageTab(
              key: _languageKey,
              showSaveButton: false,
            );
            if (sideBySide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: numbering),
                  const VerticalDivider(width: 1, thickness: 1),
                  Expanded(child: language),
                ],
              );
            }
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  numbering,
                  const Divider(height: 1, thickness: 1),
                  language,
                ],
              ),
            );
          },
        );
    }
  }
}
