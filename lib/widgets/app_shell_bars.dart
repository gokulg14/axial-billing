part of 'app_shell.dart';

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.collapsed,
    required this.branding,
    required this.items,
    required this.currentPath,
    required this.l10n,
    required this.onToggleCollapse,
    required this.onSelectRoute,
  });

  final bool collapsed;
  final AppBranding branding;
  final List<_NavItem> items;
  final String currentPath;
  final AppLocalizations l10n;
  final VoidCallback onToggleCollapse;
  final ValueChanged<String> onSelectRoute;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    final double width = collapsed ? 72 : 220;
    final String? logoPath = branding.appLogoPath;
    final bool hasLogo =
        logoPath != null && logoPath.isNotEmpty && File(logoPath).existsSync();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: width,
      color: colors.surfaceContainerLow,
      child: Column(
        children: <Widget>[
          SizedBox(
            height: 48,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 4 : 12),
              child: Row(
                mainAxisAlignment: collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  if (!collapsed) ...<Widget>[
                    if (hasLogo) ...<Widget>[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: Image.file(
                          File(logoPath),
                          width: 24,
                          height: 24,
                          fit: BoxFit.contain,
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    Expanded(
                      child: Text(
                        branding.appName,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                  IconButton(
                    tooltip: collapsed ? branding.appName : l10n.cancel,
                    onPressed: onToggleCollapse,
                    icon: Icon(collapsed ? Icons.menu_open : Icons.menu),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, thickness: 1, color: colors.outlineVariant),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
              itemCount: items.length,
              itemBuilder: (BuildContext context, int index) {
                final _NavItem item = items[index];
                final bool selected =
                    currentPath == item.route ||
                    currentPath.startsWith('${item.route}/');
                final String label = item.label(l10n);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Tooltip(
                    message: label,
                    child: Material(
                      color: selected
                          ? colors.primaryContainer
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => onSelectRoute(item.route),
                        child: SizedBox(
                          height: 40,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Row(
                              mainAxisAlignment: collapsed
                                  ? MainAxisAlignment.center
                                  : MainAxisAlignment.start,
                              children: <Widget>[
                                Icon(
                                  item.icon,
                                  size: 20,
                                  color: selected
                                      ? colors.onPrimaryContainer
                                      : colors.onSurfaceVariant,
                                ),
                                if (!collapsed) ...<Widget>[
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      label,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                        color: selected
                                            ? colors.onPrimaryContainer
                                            : colors.onSurface,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.userName,
    required this.locale,
    required this.l10n,
    required this.onLocaleChanged,
    required this.onLogout,
  });

  final String? userName;
  final Locale locale;
  final AppLocalizations l10n;
  final ValueChanged<Locale> onLocaleChanged;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: <Widget>[
          const Spacer(),
          if (userName != null) ...<Widget>[
            Text(userName!, style: textTheme.bodyMedium),
            const SizedBox(width: 12),
          ],
          SegmentedButton<String>(
            segments: <ButtonSegment<String>>[
              ButtonSegment<String>(value: 'en', label: Text(l10n.english)),
              ButtonSegment<String>(value: 'ml', label: Text(l10n.malayalam)),
            ],
            selected: <String>{locale.languageCode},
            onSelectionChanged: (Set<String> selected) {
              if (selected.isNotEmpty) {
                onLocaleChanged(Locale(selected.first));
              }
            },
          ),
          if (userName != null) ...<Widget>[
            const SizedBox(width: 12),
            TextButton.icon(
              onPressed: onLogout,
              icon: const Icon(Icons.logout, size: 18),
              label: Text(l10n.logout),
            ),
          ],
        ],
      ),
    );
  }
}
