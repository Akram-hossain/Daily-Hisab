import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'add_entry_sheet.dart';

/// What you can do to an entry once it exists: change it, or take it back.
///
/// Deleting used to be a long press and nothing else, which is a gesture
/// nobody finds and nobody trusts. A tap opens this instead, so both are
/// in plain sight, and the destructive one is the one that asks.
Future<void> showEntryActions(BuildContext context, TxnView view) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: kSheetMotion,
    backgroundColor: Colors.transparent,
    builder: (sheet) => _EntrySheet(view: view),
  );
}

class _EntrySheet extends StatelessWidget {
  const _EntrySheet({required this.view});

  final TxnView view;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final name = l.isBn ? view.category.nameBn : view.category.nameEn;

    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.panel,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: c.hair),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 4),
              child: Text(
                view.txn.note?.isNotEmpty == true ? view.txn.note! : name,
                style: AppText.sheetTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
              child: Text(
                '$name · ${l.shortDate(DateTime.parse(view.txn.occurredOn))}',
                style: AppText.rowSub.copyWith(color: c.text3),
              ),
            ),
            Divider(height: 1, color: c.hair),
            _Action(
              icon: Icons.edit_outlined,
              label: l.t('editAction'),
              onTap: () async {
                Navigator.of(context).pop();
                await AddEntrySheet.show(context, existing: view);
              },
            ),
            Divider(height: 1, color: c.hair),
            _Action(
              icon: Icons.delete_outline,
              label: l.t('deleteAction'),
              danger: true,
              onTap: () async {
                final messenger = ScaffoldMessenger.of(context);
                final undo = l.t('undo');
                final deleted = l.t('deleted');
                Navigator.of(context).pop();
                await Repo.instance.deleteTxn(view.txn.id);
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(deleted),
                    // Undo rather than a confirmation dialog: the entry is
                    // only hidden, so taking it back is one tap and asking
                    // first would slow down the common case.
                    action: SnackBarAction(
                      label: undo,
                      onPressed: () => Repo.instance.undoDelete(view.txn.id),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final tint = danger ? c.coral : c.text;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 19, color: tint),
            const SizedBox(width: 14),
            Text(label, style: AppText.rowTitle.copyWith(color: tint)),
          ],
        ),
      ),
    );
  }
}
