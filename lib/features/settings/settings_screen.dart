import 'package:flutter/material.dart';

import '../../core/l10n/app_localizations.dart';
import 'widgets/company_tab.dart';
import 'widgets/language_tab.dart';
import 'widgets/numbering_tab.dart';
import 'widgets/printers_tab.dart';
import 'widgets/rules_tab.dart';
import 'widgets/tax_rates_tab.dart';

/// Multi-tab settings screen for Admin and Owner roles.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);

    return DefaultTabController(
      length: 6,
      child: Scaffold(
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 8),
              child: Text(
                l10n.settings,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TabBar(
              isScrollable: true,
              tabs: <Tab>[
                Tab(text: l10n.settingsTabCompany),
                Tab(text: l10n.settingsTabTaxRates),
                Tab(text: l10n.settingsTabRules),
                Tab(text: l10n.settingsTabNumbering),
                Tab(text: l10n.settingsTabPrinters),
                Tab(text: l10n.settingsTabLanguage),
              ],
            ),
            const Divider(height: 1, thickness: 1),
            const Expanded(
              child: TabBarView(
                children: <Widget>[
                  CompanyTab(),
                  TaxRatesTab(),
                  RulesTab(),
                  NumberingTab(),
                  PrintersTab(),
                  LanguageTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
