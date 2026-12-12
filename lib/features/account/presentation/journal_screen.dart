import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../../../core/widgets/mk_screen_header.dart';
import '../application/account_extras_controller.dart';
import '../data/journal_models.dart';

/// Mirrors mk-frontend's pages/account/journal.js — free-text personal
/// notes/ratings on products (app/routers/journal.py). A strain-name
/// entry (not tied to a catalogue product) is a real, supported shape —
/// see AddJournalEntryRequest's product_id being optional.
class JournalScreen extends ConsumerWidget {
  const JournalScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journalAsync = ref.watch(journalControllerProvider);

    return Scaffold(
      backgroundColor: MkColors.cream,
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddSheet(context, ref),
        child: const Icon(Icons.add),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const MkScreenHeader(title: 'Cannabis Journal'),
            Expanded(
              child: journalAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Center(child: Text('Could not load your journal.', style: MkText.body)),
                data: (entries) {
                  if (entries.isEmpty) {
                    return Center(child: Text('No journal entries yet.', style: MkText.body));
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: entries.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _JournalRow(entry: entries[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSheet(BuildContext context, WidgetRef ref) {
    final strainController = TextEditingController();
    final effectsController = TextEditingController();
    final notesController = TextEditingController();
    int rating = 3;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('New entry', style: MkText.h3),
              const SizedBox(height: 14),
              TextField(controller: strainController, decoration: const InputDecoration(labelText: 'Strain / product name')),
              const SizedBox(height: 10),
              TextField(controller: effectsController, decoration: const InputDecoration(labelText: 'Effects')),
              const SizedBox(height: 10),
              TextField(controller: notesController, maxLines: 3, decoration: const InputDecoration(labelText: 'Notes')),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('Rating', style: MkText.caption),
                  const SizedBox(width: 10),
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setSheetState(() => rating = i),
                      icon: Icon(i <= rating ? Icons.star : Icons.star_border, color: MkColors.amber, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () {
                  if (strainController.text.trim().isEmpty) return;
                  ref.read(journalControllerProvider.notifier).add(
                        strainName: strainController.text.trim(),
                        effects: effectsController.text.trim().isEmpty ? null : effectsController.text.trim(),
                        notes: notesController.text.trim().isEmpty ? null : notesController.text.trim(),
                        rating: rating,
                      );
                  Navigator.of(context).pop();
                },
                child: const Text('Save entry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JournalRow extends ConsumerWidget {
  const _JournalRow({required this.entry});
  final MkJournalEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.product?.productName ?? entry.strainName ?? 'Entry', style: MkText.h3.copyWith(fontSize: 14)),
                if (entry.effects != null) Text(entry.effects!, style: MkText.bodySmall),
                if (entry.notes != null) Text(entry.notes!, style: MkText.caption),
                if (entry.rating != null) ...[
                  const SizedBox(height: 4),
                  Row(
                    children: List.generate(
                      5,
                      (i) => Icon(i < entry.rating! ? Icons.star : Icons.star_border, size: 14, color: MkColors.amber),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            onPressed: () => ref.read(journalControllerProvider.notifier).remove(entry.id),
            icon: const Icon(Icons.delete_outline, size: 20, color: MkColors.mutedGray),
          ),
        ],
      ),
    );
  }
}
