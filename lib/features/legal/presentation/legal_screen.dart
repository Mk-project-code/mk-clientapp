import 'package:flutter/material.dart';

import '../../../core/theme/mk_colors.dart';
import '../../../core/theme/mk_text.dart';
import '../data/legal_docs.dart';

/// Mirrors mk-frontend's pages/legal.js (?doc= param) — real prototype
/// copy (see legal_docs.dart), not placeholder text.
class LegalScreen extends StatefulWidget {
  const LegalScreen({this.initialDoc = kDefaultLegalDoc, super.key});

  final String initialDoc;

  @override
  State<LegalScreen> createState() => _LegalScreenState();
}

class _LegalScreenState extends State<LegalScreen> {
  late String _selected = widget.initialDoc;

  @override
  Widget build(BuildContext context) {
    final doc = kLegalDocs[_selected]!;

    return Scaffold(
      backgroundColor: MkColors.cream,
      appBar: AppBar(backgroundColor: MkColors.cream, elevation: 0, title: Text('Legal', style: MkText.h3)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            // Matches pages/legal.js's pill row exactly: flexWrap:"wrap",
            // not a single unwrapped Row — a plain Row here would overflow
            // once all 3 real docs (Privacy/Terms/Accessibility) are
            // shown together on a narrow screen.
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kLegalDocs.entries
                  .map((entry) => ChoiceChip(
                        label: Text(entry.value.title),
                        selected: _selected == entry.key,
                        onSelected: (_) => setState(() => _selected = entry.key),
                      ))
                  .toList(),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                // Matches pages/legal.js's `.card.card-pad` wrapper around
                // the title/date/body — an earlier version of this screen
                // rendered that content bare on the cream background with
                // no card at all.
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: MkColors.lightGray),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(doc.title, style: MkText.h2.copyWith(fontSize: 22, fontWeight: FontWeight.w700, color: MkColors.deepNavy)),
                      const SizedBox(height: 4),
                      Text(doc.updated, style: MkText.caption.copyWith(fontSize: 12, fontWeight: FontWeight.w400, color: MkColors.mutedGray)),
                      const SizedBox(height: 22),
                      for (final paragraph in doc.body)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Text(paragraph, style: MkText.body.copyWith(fontSize: 14, height: 1.6)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
