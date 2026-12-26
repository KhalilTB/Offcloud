import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abstraction for clipboard and external URL launching so widgets remain
/// cleanly testable without platform channel side effects.
class LinkActions {
  const LinkActions({
    Future<void> Function(String text)? copyToClipboard,
    Future<bool> Function(Uri uri)? openExternalUrl,
  }) : _copy = copyToClipboard,
       _open = openExternalUrl;

  final Future<void> Function(String text)? _copy;
  final Future<bool> Function(Uri uri)? _open;

  Future<void> copy(
    BuildContext context,
    String text, {
    String successMessage = 'Copied to clipboard',
  }) async {
    if (_copy != null) {
      await _copy(text);
    } else {
      await Clipboard.setData(ClipboardData(text: text));
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(successMessage)));
  }

  Future<bool> openUrl(
    BuildContext context,
    String rawUrl, {
    String errorMessage = 'Could not open link',
  }) async {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(errorMessage)));
      }
      return false;
    }

    bool launched;
    if (_open != null) {
      launched = await _open(uri);
    } else {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    }

    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(errorMessage)));
    }
    return launched;
  }
}
