import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';

class FileInformation extends StatelessWidget {
  final String path;
  final bool inline;
  const FileInformation(this.path, {super.key, this.inline = false});

  void _message(BuildContext context, String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text), duration: const Duration(seconds: 2)));
  }

  Future<void> _copy(BuildContext context, String value, String label) async {
    try {
      await Clipboard.setData(ClipboardData(text: value));
      if (context.mounted) _message(context, '$label copied');
    } on PlatformException {
      if (context.mounted) _message(context, 'Could not copy to the clipboard.');
    }
  }

  Future<void> _openFolder(BuildContext context, String location) async {
    final folder = Directory(location).absolute;
    try {
      if (await folder.exists() && await launchUrl(folder.uri, mode: LaunchMode.externalApplication)) return;
    } on PlatformException catch (e) {
      debugPrint('Could not open folder: $e');
    }
    if (context.mounted) _message(context, 'Could not open the folder. Check that it is still available.');
  }

  @override
  Widget build(BuildContext context) {
    final location = p.dirname(path);
    const shape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(8)));
    final fields = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      _row(context, 'File name', p.basename(path), 'File name'),
      _row(context, 'Location', location, 'Folder path'),
      TextButton.icon(
        onPressed: () => _openFolder(context, location),
        icon: const Icon(Icons.folder_open_outlined, size: 20),
        label: const Text('Open folder'),
      ),
    ]);
    if (inline) {
      return Material(
        color: YF.surface,
        shape: shape,
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: fields),
      );
    }
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1100),
      child: ExpansionTile(
        shape: shape,
        collapsedShape: shape,
        backgroundColor: YF.surface,
        collapsedBackgroundColor: YF.surface,
        leading: const Icon(Icons.insert_drive_file_outlined),
        title: const Text('File information', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        children: [fields],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, String copyLabel) {
    return Row(children: [
      SizedBox(width: 96, child: Text(label, style: const TextStyle(color: YF.textDim))),
      Flexible(child: SelectableText(value)),
      const SizedBox(width: 8),
      IconButton(
        tooltip: 'Copy ${copyLabel.toLowerCase()}',
        icon: const Icon(Icons.copy_rounded, size: 18),
        onPressed: () => _copy(context, value, copyLabel),
      ),
    ]);
  }
}
