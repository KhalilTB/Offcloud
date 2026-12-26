import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';
import 'package:offcloud_client/core/widgets/app_shell_header.dart';
import 'package:offcloud_client/core/widgets/empty_error_views.dart';
import 'package:offcloud_client/core/widgets/offcloud_badge.dart';
import 'package:offcloud_client/core/widgets/offcloud_card.dart';
import 'package:offcloud_client/core/widgets/offcloud_segmented_tabs.dart';
import 'package:offcloud_client/data/models/account_models.dart';
import 'package:offcloud_client/features/account/providers/account_sites_provider.dart';
import 'package:offcloud_client/features/account/providers/theme_provider.dart';
import 'package:offcloud_client/features/auth/providers/auth_provider.dart';

class AccountSitesScreen extends ConsumerStatefulWidget {
  const AccountSitesScreen({super.key});

  @override
  ConsumerState<AccountSitesScreen> createState() => _AccountSitesScreenState();
}

class _AccountSitesScreenState extends ConsumerState<AccountSitesScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final state = ref.watch(accountSitesProvider);
    final notifier = ref.read(accountSitesProvider.notifier);
    final themeMode = ref.watch(themeModeProvider);

    return Column(
      children: [
        AppShellHeader(
          title: 'Account & Sites',
          trailing: OutlinedButton(
            onPressed: () => _confirmDisconnect(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: c.error,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: const Size(0, 30),
              textStyle: OffcloudTypography.labelSm(c.error),
            ),
            child: const Text('Disconnect'),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: c.primary,
            onRefresh: notifier.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                OffcloudMetrics.pageMargin,
                OffcloudMetrics.gutterLg,
                OffcloudMetrics.pageMargin,
                OffcloudMetrics.section,
              ),
              children: [
                if (state.error != null) ...[
                  OffcloudErrorBanner(
                    message: state.error!.displayMessage,
                    code: state.error!.code.apiValue,
                    onRetry: notifier.load,
                  ),
                  const SizedBox(height: OffcloudMetrics.gutterMd),
                ],
                if (state.account != null)
                  _AccountInfoCard(account: state.account!)
                else if (state.isLoading)
                  const OffcloudCard(
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: CircularProgressIndicator(),
                      ),
                    ),
                  ),
                const SizedBox(height: OffcloudMetrics.gutterMd),
                _AppearanceCard(
                  themeMode: themeMode,
                  onChanged: (mode) =>
                      ref.read(themeModeProvider.notifier).setThemeMode(mode),
                ),
                const SizedBox(height: OffcloudMetrics.gutterXl),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Supported Video Sites',
                        style: OffcloudTypography.titleMd(c.onSurface),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: OffcloudMetrics.gutterSm),
                    Text(
                      '${state.upCount} up · ${state.downCount} down',
                      style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                    ),
                  ],
                ),
                const SizedBox(height: OffcloudMetrics.gutterMd),
                TextField(
                  controller: _searchController,
                  onChanged: notifier.setSearchQuery,
                  style: OffcloudTypography.bodyMd(c.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Filter by domain or alias...',
                    prefixIcon: Icon(
                      Icons.search,
                      size: 18,
                      color: c.onSurfaceVariant,
                    ),
                    suffixIcon: state.searchQuery.isNotEmpty
                        ? IconButton(
                            tooltip: 'Clear filter',
                            icon: Icon(
                              Icons.close,
                              size: 16,
                              color: c.onSurfaceVariant,
                            ),
                            onPressed: () {
                              _searchController.clear();
                              notifier.setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: OffcloudMetrics.gutterMd),
                if (state.isLoading && state.sites.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 32),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (state.filteredSites.isEmpty)
                  OffcloudEmptyState(
                    icon: Icons.language_outlined,
                    title: state.sites.isEmpty
                        ? 'No supported sites loaded'
                        : 'No matching sites',
                    message: state.sites.isEmpty
                        ? 'Pull down to refresh the list of supported video hosts.'
                        : 'Try another domain or alias filter. Torrents, magnets, HTTP, HTTPS, and FTP links are always supported.',
                  )
                else
                  _SitesListCard(sites: state.filteredSites),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDisconnect(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final c = OffcloudColors.of(ctx);
        return AlertDialog(
          title: const Text('Disconnect account?'),
          content: const Text(
            'Your stored Offcloud API key will be removed from this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: c.error,
                foregroundColor: c.onError,
              ),
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Disconnect'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await ref.read(authProvider.notifier).disconnect();
    }
  }
}

class _AccountInfoCard extends StatelessWidget {
  const _AccountInfoCard({required this.account});

  final AccountInfo account;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return OffcloudCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.email.isNotEmpty ? account.email : 'Offcloud User',
                      style: OffcloudTypography.titleMd(c.onSurface),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'user_id: ${account.userId}',
                      style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: OffcloudMetrics.gutterSm),
              OffcloudBadge(
                label: account.isPremium ? 'Premium Active' : 'Free Plan',
                tone: account.isPremium
                    ? OffcloudBadgeTone.success
                    : OffcloudBadgeTone.neutral,
              ),
            ],
          ),
          const SizedBox(height: OffcloudMetrics.gutterMd),
          Divider(color: c.outlineVariant, height: 1),
          const SizedBox(height: OffcloudMetrics.gutterSm),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Expiration Date',
                      style: OffcloudTypography.labelSm(c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      account.expirationDate ?? '—',
                      style: OffcloudTypography.monoMd(c.onSurface),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Download Access',
                      style: OffcloudTypography.labelSm(c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      account.canDownload ? 'Enabled' : 'Disabled',
                      style: OffcloudTypography.bodyMd(
                        account.canDownload ? c.success : c.error,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({
    required this.themeMode,
    required this.onChanged,
  });

  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final selectedIndex = switch (themeMode) {
      ThemeMode.light => 0,
      ThemeMode.dark => 1,
      ThemeMode.system => 2,
    };

    return OffcloudCard(
      padding: const EdgeInsets.all(OffcloudMetrics.gutterMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Appearance',
            style: OffcloudTypography.labelSm(c.onSurfaceVariant),
          ),
          const SizedBox(height: OffcloudMetrics.gutterSm),
          OffcloudSegmentedTabs(
            items: const [
              OffcloudSegmentItem(label: 'Light'),
              OffcloudSegmentItem(label: 'Dark'),
              OffcloudSegmentItem(label: 'System'),
            ],
            selectedIndex: selectedIndex,
            onChanged: (idx) {
              final next = switch (idx) {
                1 => ThemeMode.dark,
                2 => ThemeMode.system,
                _ => ThemeMode.light,
              };
              onChanged(next);
            },
          ),
        ],
      ),
    );
  }
}

class _SitesListCard extends StatelessWidget {
  const _SitesListCard({required this.sites});

  final List<SupportedSite> sites;

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    return OffcloudCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < sites.length; i++) ...[
            if (i > 0) Divider(color: c.outlineVariant, height: 1),
            Padding(
              padding: const EdgeInsets.all(OffcloudMetrics.gutterMd),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sites[i].name,
                          style: OffcloudTypography.bodyMd(c.onSurface),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          sites[i].aliases.join(', '),
                          style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: OffcloudMetrics.gutterSm),
                  OffcloudBadge(
                    label: sites[i].isUp ? 'UP' : 'DOWN',
                    tone: sites[i].isUp
                        ? OffcloudBadgeTone.success
                        : OffcloudBadgeTone.error,
                    showDot: true,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
