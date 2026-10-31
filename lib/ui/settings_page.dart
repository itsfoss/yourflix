import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/paths.dart';
import '../core/tmdb.dart';
import 'home_page.dart';
import 'theme.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = LibraryScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), backgroundColor: YF.background),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(padding: const EdgeInsets.all(24), children: [
            const _Section('Libraries'),
            const Text('Folders YourFlix scans for movies and TV shows.', style: TextStyle(color: YF.textDim)),
            const SizedBox(height: 12),
            for (final dir in lib.config.libraries)
              Card(
                color: YF.surface,
                child: ListTile(
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(dir),
                  trailing: IconButton(
                    tooltip: 'Remove library',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _confirmRemove(context, dir),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            Wrap(spacing: 12, runSpacing: 12, children: [
              FilledButton.icon(
                onPressed: () => pickLibraryFolder(context),
                icon: const Icon(Icons.create_new_folder_outlined),
                label: const Text('Add folder'),
              ),
              OutlinedButton.icon(
                onPressed: lib.scanning ? null : lib.scan,
                icon: const Icon(Icons.refresh),
                label: Text(lib.scanning ? 'Scanning…' : 'Rescan'),
              ),
              OutlinedButton.icon(
                onPressed: lib.tmdb == null ? null : lib.refreshMetadata,
                icon: const Icon(Icons.cloud_download_outlined),
                label: const Text('Refresh all details'),
              ),
            ]),
            if (lib.status.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(lib.status, style: const TextStyle(color: YF.textDim)),
            ],
            const SizedBox(height: 36),
            const _Section('TMDB API key'),
            const TmdbKeyForm(),
            const SizedBox(height: 36),
            const _Section('About'),
            Text('${lib.items.length} titles · settings in ${AppPaths.configFile}',
                style: const TextStyle(color: YF.textDim)),
            const SizedBox(height: 8),
            const Text(
              'This product uses the TMDB API but is not endorsed or certified by TMDB.',
              style: TextStyle(color: YF.textDim, fontSize: 12),
            ),
          ]),
        ),
      ),
    );
  }

  Future<void> _confirmRemove(BuildContext context, String dir) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Remove library?'),
        content: Text('$dir will no longer appear in YourFlix. Your files are not touched.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok == true && context.mounted) await LibraryScope.read(context).removeLibrary(dir);
  }
}

class _Section extends StatelessWidget {
  final String title;
  const _Section(this.title);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
      );
}

/// Paste, test and save the TMDB key. Used in Settings and on first run.
class TmdbKeyForm extends StatefulWidget {
  final VoidCallback? onSaved;
  const TmdbKeyForm({super.key, this.onSaved});

  @override
  State<TmdbKeyForm> createState() => _TmdbKeyFormState();
}

class _TmdbKeyFormState extends State<TmdbKeyForm> {
  late final _ctl = TextEditingController(text: LibraryScope.read(context).config.tmdbKey);
  bool _obscure = true;
  bool _busy = false;
  String? _message;
  bool _ok = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = _ctl.text.trim();
    final lib = LibraryScope.read(context);
    if (key.isEmpty) {
      await lib.setTmdbKey('');
      setState(() {
        _ok = true;
        _message = 'Key removed.';
      });
      return;
    }
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await Tmdb(key).validate();
      await lib.setTmdbKey(key);
      setState(() {
        _ok = true;
        _message = 'Key works. Fetching posters and details…';
      });
      widget.onSaved?.call();
    } catch (e) {
      setState(() {
        _ok = false;
        _message = e is TmdbException ? e.message : 'Something went wrong talking to TMDB.';
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text.rich(
        TextSpan(children: [
          const TextSpan(
              text: 'Posters, summaries, cast and ratings come from TMDB. Get a free key from your TMDB account under '),
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: InkWell(
              onTap: () => launchUrl(Uri.parse('https://www.themoviedb.org/settings/api')),
              child: const Text('Settings → API',
                  style: TextStyle(color: YF.accent, decoration: TextDecoration.underline, decorationColor: YF.accent)),
            ),
          ),
          const TextSpan(text: '. Either the API key or the Read Access Token works.'),
        ]),
        style: const TextStyle(color: YF.textDim, height: 1.5),
      ),
      const SizedBox(height: 14),
      Row(children: [
        Expanded(
          child: TextField(
            controller: _ctl,
            obscureText: _obscure,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: 'API key or Read Access Token',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Show' : 'Hide',
                icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        FilledButton(
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20)),
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Test & Save'),
        ),
      ]),
      if (_message != null) ...[
        const SizedBox(height: 10),
        Row(children: [
          Icon(_ok ? Icons.check_circle : Icons.error_outline, size: 18, color: _ok ? Colors.greenAccent : YF.accent),
          const SizedBox(width: 8),
          Expanded(child: Text(_message!)),
        ]),
      ],
    ]);
  }
}
