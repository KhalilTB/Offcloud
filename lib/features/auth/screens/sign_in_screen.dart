import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:offcloud_client/core/theme/app_theme.dart';
import 'package:offcloud_client/core/theme/offcloud_colors.dart';
import 'package:offcloud_client/core/theme/offcloud_typography.dart';
import 'package:offcloud_client/core/utils/formatters.dart';
import 'package:offcloud_client/core/widgets/app_shell_header.dart';
import 'package:offcloud_client/core/widgets/empty_error_views.dart';
import 'package:offcloud_client/core/widgets/offcloud_badge.dart';
import 'package:offcloud_client/core/widgets/offcloud_card.dart';
import 'package:offcloud_client/core/widgets/offcloud_segmented_tabs.dart';
import 'package:offcloud_client/data/providers/core_providers.dart';
import 'package:offcloud_client/features/auth/providers/auth_provider.dart';
import 'package:offcloud_client/features/auth/providers/device_auth_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> {
  int _selectedTab = 0;
  bool _obscureApiKey = true;
  final _apiKeyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final deviceState = ref.read(deviceAuthProvider);
      if (deviceState.status == DeviceAuthStatus.idle) {
        ref.read(deviceAuthProvider.notifier).startFlow();
      }
    });
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = OffcloudColors.of(context);
    final authState = ref.watch(authProvider);
    final deviceState = ref.watch(deviceAuthProvider);

    return Scaffold(
      backgroundColor: c.surface,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: OffcloudMetrics.pageMargin,
                vertical: OffcloudMetrics.section,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - OffcloudMetrics.section * 2,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(c),
                        const SizedBox(height: OffcloudMetrics.gutterXl),
                        OffcloudSegmentedTabs(
                          items: const [
                            OffcloudSegmentItem(label: 'Device Code'),
                            OffcloudSegmentItem(label: 'API Key'),
                          ],
                          selectedIndex: _selectedTab,
                          onChanged: (index) {
                            setState(() => _selectedTab = index);
                            ref.read(authProvider.notifier).clearError();
                          },
                        ),
                        const SizedBox(height: OffcloudMetrics.gutterLg),
                        if (_selectedTab == 0)
                          _buildDeviceCodePanel(c, deviceState)
                        else
                          _buildApiKeyPanel(c, authState),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(
                        top: OffcloudMetrics.gutterXl,
                      ),
                      child: Container(
                        padding: const EdgeInsets.only(
                          top: OffcloudMetrics.gutterMd,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: c.outlineVariant, width: 1),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                'offcloud.com/api',
                                style: OffcloudTypography.monoSm(
                                  c.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: OffcloudMetrics.gutterSm),
                            Flexible(
                              child: Text(
                                'RFC 8628 · Bearer Auth',
                                style: OffcloudTypography.bodySm(
                                  c.onSurfaceVariant,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader(OffcloudColors c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const OffcloudLogoMark(size: 36),
            const SizedBox(width: OffcloudMetrics.gutterSm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'OFFCLOUD CLIENT',
                    style: OffcloudTypography.labelSm(c.onSurfaceVariant),
                  ),
                  Text(
                    'Connect Account',
                    style: OffcloudTypography.headlineLg(c.onSurface),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: OffcloudMetrics.gutterSm),
        Text(
          'Authorize this device with OAuth 2.0 or paste your Bearer API key from your Offcloud account.',
          style: OffcloudTypography.bodyMd(c.onSurfaceVariant),
        ),
      ],
    );
  }

  Widget _buildDeviceCodePanel(OffcloudColors c, DeviceAuthState state) {
    final linkActions = ref.read(linkActionsProvider);
    final codeResp = state.codeResponse;

    final Widget statusBadge = switch (state.status) {
      DeviceAuthStatus.polling => OffcloudBadge(
        label:
            'Polling · ${OffcloudFormatters.formatCountdown(state.remainingSeconds)}',
        tone: OffcloudBadgeTone.secondary,
        showDot: true,
      ),
      DeviceAuthStatus.loading || DeviceAuthStatus.idle => const OffcloudBadge(
        label: 'Requesting…',
        tone: OffcloudBadgeTone.neutral,
      ),
      DeviceAuthStatus.authorized => const OffcloudBadge(
        label: 'Authorized',
        tone: OffcloudBadgeTone.success,
        showDot: true,
      ),
      DeviceAuthStatus.expired => const OffcloudBadge(
        label: 'Expired',
        tone: OffcloudBadgeTone.warning,
      ),
      DeviceAuthStatus.denied => const OffcloudBadge(
        label: 'Denied',
        tone: OffcloudBadgeTone.error,
      ),
      DeviceAuthStatus.error => const OffcloudBadge(
        label: 'Error',
        tone: OffcloudBadgeTone.error,
      ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OffcloudCard(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'USER CODE',
                    style: OffcloudTypography.labelSm(c.onSurfaceVariant),
                  ),
                  statusBadge,
                ],
              ),
              const SizedBox(height: OffcloudMetrics.gutterMd),
              if (state.status == DeviceAuthStatus.loading && codeResp == null)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: CircularProgressIndicator(),
                )
              else if (codeResp != null) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: OffcloudMetrics.gutterLg,
                    vertical: OffcloudMetrics.gutterMd,
                  ),
                  decoration: BoxDecoration(
                    color: c.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(
                      OffcloudMetrics.radiusSm,
                    ),
                    border: Border.all(color: c.outlineVariant, width: 1),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          codeResp.userCode,
                          style: OffcloudTypography.displayMonoMobile(
                            c.onSurface,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: OffcloudMetrics.gutterSm),
                      OffcloudIconButton(
                        icon: Icons.content_copy_outlined,
                        tooltip: 'Copy device code',
                        onPressed: () => linkActions.copy(
                          context,
                          codeResp.userCode,
                          successMessage: 'Device code copied',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: OffcloudMetrics.gutterMd),
                Container(
                  padding: const EdgeInsets.all(OffcloudMetrics.gutterMd),
                  decoration: BoxDecoration(
                    color: c.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(
                      OffcloudMetrics.radiusMd,
                    ),
                    border: Border.all(color: c.outlineVariant, width: 1),
                  ),
                  child: Column(
                    children: [
                      QrImageView(
                        data: codeResp.verificationUriComplete,
                        version: QrVersions.auto,
                        size: 120,
                        padding: EdgeInsets.zero,
                        eyeStyle: QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: c.onSurface,
                        ),
                        dataModuleStyle: QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: c.onSurface,
                        ),
                      ),
                      const SizedBox(height: OffcloudMetrics.gutterSm),
                      Text(
                        OffcloudFormatters.stripProtocol(
                          codeResp.verificationUri,
                        ),
                        style: OffcloudTypography.monoSm(c.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: OffcloudMetrics.gutterMd),
                Text(
                  state.status == DeviceAuthStatus.expired
                      ? 'This code has expired. Generate a new code to continue.'
                      : 'Visit the activation URL on any browser and enter the code above, or scan the QR code. Checking for authorization every ${state.pollIntervalSeconds}s.',
                  style: OffcloudTypography.bodySm(c.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
              ],
              if (state.errorMessage != null) ...[
                const SizedBox(height: OffcloudMetrics.gutterMd),
                OffcloudErrorBanner(message: state.errorMessage!),
              ],
            ],
          ),
        ),
        const SizedBox(height: OffcloudMetrics.gutterLg),
        FilledButton.icon(
          onPressed: codeResp != null && state.status == DeviceAuthStatus.polling
              ? () => linkActions.openUrl(
                  context,
                  codeResp.verificationUriComplete,
                  errorMessage: 'Unable to open browser for authorization.',
                )
              : null,
          icon: const Icon(Icons.open_in_new, size: 17),
          label: const Text('Authorize in Browser'),
        ),
        const SizedBox(height: OffcloudMetrics.gutterSm),
        OutlinedButton(
          onPressed: state.status == DeviceAuthStatus.loading
              ? null
              : () => ref.read(deviceAuthProvider.notifier).startFlow(),
          child: const Text('Generate New Code'),
        ),
      ],
    );
  }

  Widget _buildApiKeyPanel(OffcloudColors c, AuthState authState) {
    return OffcloudCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'API Key',
            style: OffcloudTypography.labelLg(c.onSurface),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _apiKeyController,
            obscureText: _obscureApiKey,
            autocorrect: false,
            enableSuggestions: false,
            style: OffcloudTypography.monoMd(c.onSurface),
            decoration: InputDecoration(
              hintText: 'oc_live_9d4f...',
              hintStyle: OffcloudTypography.monoMd(c.onSurfaceVariant),
              suffixIcon: IconButton(
                tooltip: _obscureApiKey ? 'Show API key' : 'Hide API key',
                onPressed: () {
                  setState(() => _obscureApiKey = !_obscureApiKey);
                },
                icon: Icon(
                  _obscureApiKey
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: c.onSurfaceVariant,
                ),
              ),
            ),
            onSubmitted: (_) => _submitApiKey(),
          ),
          const SizedBox(height: 6),
          Text(
            'Sent via Authorization: Bearer header on all requests.',
            style: OffcloudTypography.bodySm(c.onSurfaceVariant),
          ),
          if (authState.errorMessage != null) ...[
            const SizedBox(height: OffcloudMetrics.gutterMd),
            OffcloudErrorBanner(message: authState.errorMessage!),
          ],
          const SizedBox(height: OffcloudMetrics.gutterMd),
          FilledButton(
            onPressed: authState.isVerifying ? null : _submitApiKey,
            child: authState.isVerifying
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: c.onPrimary,
                    ),
                  )
                : const Text('Verify & Connect'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitApiKey() async {
    await ref
        .read(authProvider.notifier)
        .signInWithApiKey(_apiKeyController.text);
  }
}
