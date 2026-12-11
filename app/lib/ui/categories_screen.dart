import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'widgets/category_icon.dart';
import 'widgets/colour_sheet.dart';
import 'widgets/panel.dart';
import 'widgets/sheet.dart';
import 'widgets/pressable.dart';
import 'widgets/shell.dart';

/// The icons a user can pick from. A fixed set beats a free icon search:
/// every category still looks like it belongs to the same app.
/// The picker's icons, straight from the one map that defines them, so
/// adding an icon there is all it takes to be able to choose it.
final pickableIcons = categoryIcons.keys.toList();

const pickableColours = ['amber', 'jade', 'blue', 'lilac', 'grey'];

class CategoriesScreen extends StatelessWidget {
  const CategoriesScreen({super.key, this.embedded = false});

  /// Inside a Settings pane rather than pushed on its own. It then draws
  /// no header and no background of its own — the pane it sits in has
  /// both already.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final l = context.l;

    final body = AnimatedBuilder(
      animation: Repo.instance,
      builder: (context, _) =>
                FutureBuilder<(List<Category>, List<Category>)>(
              future: _load(),
              builder: (context, snap) {
                final expense = snap.data?.$1 ?? const <Category>[];
                final income = snap.data?.$2 ?? const <Category>[];

                return ListView(
                  padding: EdgeInsets.only(bottom: embedded ? 110 : 30),
                  children: [
                    if (!embedded)
                      ScreenHeader(
                        caption: l.t('settings'),
                        title: l.t('categories'),
                        trailing: RoundIconButton(
                          icon: Icons.close,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                      ),
                    Padding(
                      padding:
                          EdgeInsets.fromLTRB(22, embedded ? 18 : 22, 22, 0),
                      child: Text(
                        l.t('categoriesSub'),
                        style: AppText.body.copyWith(color: context.c.text3),
                      ),
                    ),
                    _Group(
                      title: l.t('expenseCategories'),
                      items: expense,
                      kind: TxnKind.expense,
                      addLabel: l.t('addCategory'),
                    ),
                    _Group(
                      title: l.t('incomeSources'),
                      items: income,
                      kind: TxnKind.income,
                      addLabel: l.t('addIncomeSource'),
                    ),
                  ],
                );
              },
            ),
    );

    if (embedded) return body;
    return Scaffold(
      body: VillageScaffold(
        child: SafeArea(bottom: false, child: body),
      ),
    );
  }

  Future<(List<Category>, List<Category>)> _load() async {
    final expense = await Repo.instance.allCategories(kind: TxnKind.expense);
    final income = await Repo.instance.allCategories(kind: TxnKind.income);
    return (expense, income);
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.items,
    required this.kind,
    required this.addLabel,
  });

  final String title;
  final List<Category> items;
  final TxnKind kind;
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
          child: Caption(title, small: true),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++)
                _CategoryRow(category: items[i], first: i == 0),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          child: GhostButton(
            label: addLabel,
            icon: Icons.add,
            onTap: () => editCategory(context, kind: kind),
          ),
        ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.first});

  final Category category;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final hidden = category.isArchived;

    return InkWell(
      onTap: () => editCategory(context, existing: category),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.hair)),
        ),
        child: Opacity(
          opacity: hidden ? 0.45 : 1,
          child: Row(
            children: [
              CategoryBadge(
                icon: category.icon,
                colorKey: category.colorKey,
                size: 36,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  l.isBn ? category.nameBn : category.nameEn,
                  style: AppText.rowTitle,
                ),
              ),
              if (hidden)
                Text(
                  l.t('hidden'),
                  style: AppText.rowSub.copyWith(color: c.text4),
                ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, size: 18, color: c.text5),
            ],
          ),
        ),
      ),
    );
  }
}

/// One sheet for both adding and editing: the fields are identical, and a
/// separate "add" screen would only duplicate them.
/// Returns the id of a category it created, so the caller can select it.
Future<int?> editCategory(
  BuildContext context, {
  Category? existing,
  TxnKind? kind,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final l = context.l;

  final result = await showAppSheet<_EditResult>(
    context,
    builder: (_) => _EditSheet(
      existing: existing,
      kind: kind ?? existing?.kind ?? TxnKind.expense,
    ),
  );

  if (result == null) return null;

  switch (result.action) {
    case _Action.save:
      if (existing == null) {
        return Repo.instance.addCategory(
          name: result.name,
          kind: result.kind,
          icon: result.icon,
          colorKey: result.colour,
        );
      } else {
        await Repo.instance.updateCategory(
          existing.id,
          name: result.name,
          icon: result.icon,
          colorKey: result.colour,
        );
      }
    case _Action.hide:
      await Repo.instance.setCategoryHidden(existing!.id, true);
    case _Action.unhide:
      await Repo.instance.setCategoryHidden(existing!.id, false);
    case _Action.remove:
      final gone = await Repo.instance.removeCategory(existing!.id);
      if (!gone) {
        messenger.showSnackBar(
          SnackBar(content: Text(l.t('keptBecauseUsed'))),
        );
      }
  }
  return null;
}

enum _Action { save, hide, unhide, remove }

class _EditResult {
  const _EditResult({
    required this.action,
    required this.name,
    required this.icon,
    required this.colour,
    required this.kind,
  });

  final _Action action;
  final String name;
  final String icon;
  final String colour;
  final TxnKind kind;
}

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.existing, required this.kind});

  final Category? existing;
  final TxnKind kind;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  late final _controller =
      TextEditingController(text: widget.existing?.nameEn ?? '');
  late String _icon = widget.existing?.icon ?? 'more';
  late String _colour = widget.existing?.colorKey ?? 'grey';
  int _usage = 0;

  @override
  void initState() {
    super.initState();
    if (widget.existing != null) {
      Repo.instance.categoryUsage(widget.existing!.id).then((n) {
        if (mounted) setState(() => _usage = n);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _pop(_Action action) {
    Navigator.pop(
      context,
      _EditResult(
        action: action,
        name: _controller.text.trim(),
        icon: _icon,
        colour: _colour,
        kind: widget.kind,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final editing = widget.existing != null;

    return AppSheet(
      title: editing
          ? l.t('editCategory')
          : widget.kind == TxnKind.income
              ? l.t('addIncomeSource')
              : l.t('addCategory'),
      child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
                  child: Caption(l.t('nameLabel'), small: true),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: c.panel,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Center(
                      child: TextField(
                        controller: _controller,
                        autofocus: !editing,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(fontSize: 16),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
                  child: Caption(l.t('iconLabel'), small: true),
                ),
                // Two rows that run off to the right. Fifty-odd icons
                // in one row would be a very long swipe; in a vertical
                // grid they would push the colour and the save button
                // off the sheet.
                SizedBox(
                  height: 112,
                  child: ScrollConfiguration(
                    // So it can be dragged with a mouse as well as a
                    // finger: on the web the default allows neither.
                    behavior: ScrollConfiguration.of(context).copyWith(
                      dragDevices: PointerDeviceKind.values.toSet(),
                      scrollbars: false,
                    ),
                    child: GridView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        mainAxisExtent: 44,
                      ),
                      itemCount: pickableIcons.length,
                      itemBuilder: (context, i) {
                        final name = pickableIcons[i];
                        final selected = name == _icon;
                        return Pressable(
                          onTap: () => setState(() => _icon = name),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: selected ? c.panel : c.sunken2,
                              border: selected
                                  ? Border.all(color: c.accent, width: 1.4)
                                  : null,
                            ),
                            child: Icon(
                              iconFor(name),
                              size: 19,
                              color: selected ? c.inkFor(_colour) : c.text4,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 0),
                  child: Caption(l.t('colourLabel'), small: true),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                  child: Row(
                    children: [
                      for (final key in pickableColours) ...[
                        Pressable(
                          onTap: () => setState(() => _colour = key),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: c.tintFor(key),
                              border: key == _colour
                                  ? Border.all(color: c.inkFor(key), width: 2)
                                  : null,
                            ),
                            child: key == _colour
                                ? Icon(Icons.check,
                                    size: 16, color: c.inkFor(key))
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      // And one more, for a colour that is not in the
                      // five. It keeps the swatch it is given, so the
                      // category shows its own colour rather than a
                      // rainbow placeholder once one is chosen.
                      Pressable(
                        onTap: () async {
                          final picked = await pickColour(
                            context,
                            Palette.customColour(_colour) ?? c.accent,
                          );
                          if (picked != null) {
                            setState(() => _colour =
                                '#${picked.toARGB32().toRadixString(16).substring(2).toUpperCase()}');
                          }
                        },
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Palette.customColour(_colour) == null
                                ? null
                                : c.tintFor(_colour),
                            gradient: Palette.customColour(_colour) == null
                                ? const SweepGradient(
                                    colors: [
                                      Color(0xFFE2655F),
                                      Color(0xFFE5B65C),
                                      Color(0xFF5FD39B),
                                      Color(0xFF5BA8E8),
                                      Color(0xFFB07FE8),
                                      Color(0xFFE2655F),
                                    ],
                                  )
                                : null,
                            border: Palette.customColour(_colour) != null
                                ? Border.all(
                                    color: c.inkFor(_colour), width: 2)
                                : null,
                          ),
                          child: Icon(
                            Palette.customColour(_colour) != null
                                ? Icons.check
                                : Icons.add,
                            size: 16,
                            color: Palette.customColour(_colour) != null
                                ? c.inkFor(_colour)
                                : Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (editing && _usage > 0)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                    child: Text(
                      '${l.digits('$_usage')} ${l.t('usedBy')}',
                      style: AppText.rowSub.copyWith(color: c.text3),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 22, 18, 18),
                  child: Column(
                    children: [
                      PrimaryButton(
                        label: l.t('save'),
                        onTap: () {
                          if (_controller.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(l.t('nameNeeded'))),
                            );
                            return;
                          }
                          _pop(_Action.save);
                        },
                      ),
                      if (editing) ...[
                        const SizedBox(height: 10),
                        GhostButton(
                          label: widget.existing!.isArchived
                              ? l.t('unhide')
                              : l.t('hide'),
                          onTap: () => _pop(widget.existing!.isArchived
                              ? _Action.unhide
                              : _Action.hide),
                        ),
                        const SizedBox(height: 10),
                        TextButton(
                          onPressed: () => _pop(_Action.remove),
                          child: Text(
                            l.t('remove'),
                            style: TextStyle(color: c.coral, fontSize: 12.5),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }
}
