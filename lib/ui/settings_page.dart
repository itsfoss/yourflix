import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/config.dart';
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
            const _Section('TMDB'),
            const TmdbStatus(),
            const SizedBox(height: 14),
            const TmdbKeyForm(),
            if (AppConfig.hasBuiltInTmdbKey)
              Theme(
                data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                child: const ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.only(bottom: 8),
                  title: Text('How to get your own key', style: TextStyle(fontSize: 15)),
                  children: [TmdbKeyGuide()],
                ),
              )
            else ...[
              const SizedBox(height: 16),
              const TmdbKeyGuide(),
            ],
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

/// One line saying which TMDB key is in use, or that there is none.
class TmdbStatus extends StatelessWidget {
  const TmdbStatus({super.key});

  @override
  Widget build(BuildContext context) {
    final lib = LibraryScope.of(context);
    final c = lib.config;
    final (IconData icon, Color color, String text) = switch (()) {
      _ when lib.tmdbKeyRejected && c.usingBuiltInTmdbKey => (
        Icons.error_outline,
        YF.accent,
        "YourFlix's built-in key stopped working. Add your own free key below to keep getting posters and details.",
      ),
      _ when lib.tmdbKeyRejected => (
        Icons.error_outline,
        YF.accent,
        'TMDB rejected your key. Check it on your TMDB account page and paste it again.',
      ),
      _ when c.usingBuiltInTmdbKey => (
        Icons.check_circle,
        Colors.greenAccent,
        "Posters, summaries, cast and ratings come from TMDB, using YourFlix's built-in key. "
            'You can use your own key instead if you prefer.',
      ),
      _ when c.hasOwnTmdbKey => (Icons.check_circle, Colors.greenAccent, 'Using your own TMDB key.'),
      _ => (
        Icons.info_outline,
        YF.textDim,
        'Posters, summaries, cast and ratings come from TMDB, which needs a free API key. '
            'Without one, YourFlix shows file names only.',
      ),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 18, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: const TextStyle(color: YF.textDim, height: 1.5)),
        ),
      ],
    );
  }
}

/// Step-by-step instructions for getting a TMDB key, with links.
class TmdbKeyGuide extends StatelessWidget {
  const TmdbKeyGuide({super.key});

  static Widget _link(String text, String url) => InkWell(
    onTap: () => launchUrl(Uri.parse(url)),
    child: Text(
      text,
      style: const TextStyle(color: YF.accent, decoration: TextDecoration.underline, decorationColor: YF.accent),
    ),
  );

  Widget _step(int n, List<InlineSpan> spans) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: YF.surfaceHigh, shape: BoxShape.circle),
          child: Text('$n', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text.rich(
              TextSpan(children: spans),
              style: const TextStyle(color: YF.textDim, height: 1.5),
            ),
          ),
        ),
      ],
    ),
  );

  static InlineSpan _w(Widget w) =>
      WidgetSpan(alignment: PlaceholderAlignment.baseline, baseline: TextBaseline.alphabetic, child: w);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _step(1, [
          const TextSpan(text: 'Create a free account at '),
          _w(_link('themoviedb.org', 'https://www.themoviedb.org/signup')),
          const TextSpan(text: ' and confirm your email address.'),
        ]),
        _step(2, [
          const TextSpan(text: 'Open your account\'s '),
          _w(_link('Settings → API', 'https://www.themoviedb.org/settings/api')),
          const TextSpan(
            text:
                ' page and request an API key. The form asks a few questions about how you will use it; '
                'personal, non-commercial use is free.',
          ),
        ]),
        _step(3, [
          const TextSpan(text: 'Copy the '),
          const TextSpan(
            text: 'API Key',
            style: TextStyle(fontWeight: FontWeight.w600, color: YF.text),
          ),
          const TextSpan(text: ' (or the longer '),
          const TextSpan(
            text: 'API Read Access Token',
            style: TextStyle(fontWeight: FontWeight.w600, color: YF.text),
          ),
          const TextSpan(text: ') and paste it into the box, then choose Test & Save.'),
        ]),
      ],
    );
  }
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
        _message = AppConfig.hasBuiltInTmdbKey ? 'Your key removed. Using the built-in key again.' : 'Key removed.';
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
      Row(children: [
        Expanded(
          child: TextField(
            controller: _ctl,
            obscureText: _obscure,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: AppConfig.hasBuiltInTmdbKey
                  ? 'Your own API key or Read Access Token (optional)'
                  : 'API key or Read Access Token',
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
