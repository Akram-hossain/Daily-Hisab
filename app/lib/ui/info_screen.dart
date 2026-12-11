import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show Clipboard, ClipboardData;

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'widgets/panel.dart';
import 'widgets/pressable.dart';
import 'widgets/shell.dart';

/// The details worth keeping beside the money: an account number, a bike's
/// papers, the name of the man who services it. Free text on purpose —
/// every attempt to give this a fixed set of fields is wrong by the second
/// page someone writes.
///
/// It is stored like everything else here, in the clear on the device, and
/// the screen says so rather than letting anyone assume otherwise.
class InfoScreen extends StatefulWidget {
  const InfoScreen({super.key});

  @override
  State<InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<InfoScreen> {
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    return Scaffold(
      backgroundColor: c.base,
      body: AnimatedBuilder(
        animation: Repo.instance,
        builder: (context, _) => FutureBuilder<List<InfoNote>>(
          future: Repo.instance.notes(),
          builder: (context, snap) {
            final notes = snap.data;
            if (notes == null) return const SizedBox.shrink();

            return Column(
              children: [
                ScreenHeader(
                  caption: l.t('settings').toUpperCase(),
                  title: l.t('infoBook'),
                  // There was no way off this page at all: it is pushed,
                  // and the only button was Add.
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RoundIconButton(
                        icon: Icons.add,
                        onTap: () => showInfoSheet(context),
                      ),
                      const SizedBox(width: 10),
                      RoundIconButton(
                        icon: Icons.close,
                        onTap: () => Navigator.of(context).maybePop(),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(bottom: 40),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 4, 22, 0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.lock_outline, size: 13, color: c.text5),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l.t('infoWarning'),
                                style: AppText.rowSub.copyWith(
                                  color: c.text4,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (notes.isEmpty)
                        const _Empty()
                      else
                        Panel(
                          padding: EdgeInsets.zero,
                          child: Column(
                            children: [
                              for (var i = 0; i < notes.length; i++)
                                _NoteRow(note: notes[i], first: i == 0),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

IconData _glyphFor(String kind) => switch (kind) {
      'bank' => Icons.account_balance_outlined,
      'vehicle' => Icons.two_wheeler_outlined,
      'document' => Icons.description_outlined,
      'person' => Icons.person_outline,
      _ => Icons.sticky_note_2_outlined,
    };

class _NoteRow extends StatelessWidget {
  const _NoteRow({required this.note, required this.first});

  final InfoNote note;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: () => showInfoSheet(context, existing: note),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: BoxDecoration(
          border:
              first ? null : Border(top: BorderSide(color: c.hair, width: 1)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration:
                  BoxDecoration(shape: BoxShape.circle, color: c.sunken2),
              child: Icon(_glyphFor(note.kind), size: 17, color: c.text2),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    note.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowTitle,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    note.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowSub.copyWith(color: c.text3, height: 1.5),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, size: 18, color: c.text5),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 60, 40, 0),
      child: Column(
        children: [
          Container(
            width: 74,
            height: 74,
            decoration:
                BoxDecoration(shape: BoxShape.circle, color: c.sunken2),
            child: Icon(Icons.menu_book_outlined, size: 32, color: c.text4),
          ),
          const SizedBox(height: 22),
          Text(l.t('noInfo'), style: AppText.sheetTitle),
          const SizedBox(height: 10),
          Text(
            l.t('noInfoBlurb'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.6, color: c.text3),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 220,
            child: PrimaryButton(
              label: l.t('newInfo'),
              icon: Icons.add,
              onTap: () => showInfoSheet(context),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showInfoSheet(BuildContext context, {InfoNote? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: kSheetMotion,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _InfoSheet(existing: existing),
  );
}

class _InfoSheet extends StatefulWidget {
  const _InfoSheet({this.existing});

  final InfoNote? existing;

  @override
  State<_InfoSheet> createState() => _InfoSheetState();
}

class _InfoSheetState extends State<_InfoSheet> {
  late final _title =
      TextEditingController(text: widget.existing?.title ?? '');
  late final _body = TextEditingController(text: widget.existing?.body ?? '');
  late String _kind = widget.existing?.kind ?? 'bank';
  bool _saving = false;

  bool get _editing => widget.existing != null;
  bool get _valid => _title.text.trim().isNotEmpty;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final repo = Repo.instance;
    if (_editing) {
      await repo.updateNote(
        id: widget.existing!.id,
        title: _title.text,
        kind: _kind,
        body: _body.text,
      );
    } else {
      await repo.addNote(title: _title.text, kind: _kind, body: _body.text);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    final l = context.l;
    final id = widget.existing!.id;
    Navigator.of(context).pop();
    await Repo.instance.deleteNote(id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l.t('deleted')),
        action: SnackBarAction(
          label: l.t('undo'),
          onPressed: () => Repo.instance.undoDeleteNote(id),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    return Padding(
      padding: EdgeInsets.only(
        top: 54,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        child: Container(
          decoration: BoxDecoration(
            gradient: glossGradient(
              c.base,
              dark: Theme.of(context).brightness == Brightness.dark,
            ),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(34)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: c.faint,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.t(_editing ? 'editInfo' : 'newInfo'),
                            style: AppText.sheetTitle,
                          ),
                        ),
                        if (_editing)
                          Pressable(
                            onTap: _delete,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Icon(Icons.delete_outline,
                                  size: 20, color: c.coral),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                      children: [
                        for (final kind in infoKinds.keys)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Pressable(
                              onTap: () => setState(() => _kind = kind),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                curve: Curves.easeOut,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 10),
                                decoration: BoxDecoration(
                                  color: _kind == kind ? c.fill : c.sunken,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      _glyphFor(kind),
                                      size: 15,
                                      color:
                                          _kind == kind ? c.onFill : c.text3,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      l.t('kind${kind[0].toUpperCase()}'
                                          '${kind.substring(1)}'),
                                      style: AppText.rowSub.copyWith(
                                        fontSize: 12,
                                        color:
                                            _kind == kind ? c.onFill : c.text3,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  _InfoField(
                    label: l.t('infoTitle'),
                    hint: l.t('infoTitleHint'),
                    controller: _title,
                    onChanged: (_) => setState(() {}),
                    autofocus: !_editing,
                  ),
                  _InfoField(
                    label: l.t('infoBody'),
                    hint: l.t('infoBodyHint'),
                    controller: _body,
                    maxLines: 7,
                    minLines: 4,
                  ),
                  if (_editing)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 0, 22, 8),
                      child: Pressable(
                        onTap: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          await Clipboard.setData(
                              ClipboardData(text: _body.text));
                          messenger.showSnackBar(
                            SnackBar(content: Text(l.t('copied'))),
                          );
                        },
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.copy_outlined,
                                size: 14, color: c.text3),
                            const SizedBox(width: 8),
                            Text(
                              l.t('copyWord'),
                              style: AppText.rowSub.copyWith(color: c.text3),
                            ),
                          ],
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 14, 22, 20),
                    child: PrimaryButton(
                      height: 54,
                      label: l.t(_editing ? 'saveChanges' : 'save'),
                      busy: _saving,
                      onTap: _valid ? _save : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoField extends StatelessWidget {
  const _InfoField({
    required this.label,
    required this.hint,
    required this.controller,
    this.onChanged,
    this.maxLines = 1,
    this.minLines,
    this.autofocus = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final int maxLines;
  final int? minLines;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Caption(label),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
            decoration: BoxDecoration(
              color: c.sunken,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              maxLines: maxLines,
              minLines: minLines,
              autofocus: autofocus,
              style: AppText.rowTitle.copyWith(fontSize: 16, height: 1.5),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle:
                    AppText.rowTitle.copyWith(fontSize: 16, color: c.text5),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
