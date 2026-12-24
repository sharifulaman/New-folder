import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/csv_export.dart';
import '../../core/report_doc.dart';
import '../../core/report_math.dart';
import '../../data/providers.dart';
import '../../pdf/pdf_export.dart';
import '../../platform/file_output.dart';
import '../../widgets/widgets.dart';

/// 13 PDF report: Weekly or Monthly, a preview of the paper, Share or Save.
class PdfPage extends ConsumerStatefulWidget {
  const PdfPage({super.key});

  @override
  ConsumerState<PdfPage> createState() => _PdfPageState();
}

class _PdfPageState extends ConsumerState<PdfPage> {
  int _tab = 0; // 0 weekly, 1 monthly
  bool _everyExpense = false;
  int _previewPage = 0;
  bool _busy = false;
  final _keys = <GlobalKey>[];

  ReportDoc _doc(WidgetRef ref) {
    final all = ref.watch(allEntriesProvider).value ?? const [];
    final bangla = ref.watch(settingsStateProvider).bangla;
    final report = buildReport(
      all,
      _tab == 0 ? ReportPeriod.week : ReportPeriod.month,
      ref.watch(nowProvider),
    );
    final settings = ref.watch(settingsProvider);
    return buildReportDoc(
      report: report,
      all: all,
      userName: settings.userName,
      bangla: bangla,
      includeAll: _everyExpense,
      accountName: ref.watch(accountNameProvider),
      categoryBudget: settings.categoryBudget,
    );
  }

  String _fileName() {
    final d = ref.read(nowProvider);
    final stamp =
        '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    return 'Takzo-${_tab == 0 ? 'weekly' : 'monthly'}-$stamp.pdf';
  }

  Future<void> _exportCsv() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final entries = ref.read(allEntriesProvider).value ?? const [];
      final accountName = ref.read(accountNameProvider);
      final bytes = exportCsv(entries, accountName);
      final d = ref.read(nowProvider);
      final name = 'Takzo-${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}.csv';
      final out = ref.read(fileOutputProvider);
      await out.share(name, bytes, mime: 'text/csv');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(behavior: SnackBarBehavior.floating, content: Text('Could not export CSV.')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Draws every page and makes the PDF. Pages are drawn at once, off screen.
  Future<void> _make(
    Future<String?> Function(String name, List<int> bytes) then,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final pngs = await capturePages(_keys);
      final bytes = await pdfFromPngs(pngs);
      final message = await then(_fileName(), bytes);
      if (mounted && message != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(behavior: SnackBarBehavior.floating, content: Text(message)),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            content: Text('I could not make the PDF. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final doc = _doc(ref);
    final out = ref.watch(fileOutputProvider);
    if (_keys.length != doc.pageCount) {
      _keys
        ..clear()
        ..addAll(List.generate(doc.pageCount, (_) => GlobalKey()));
    }
    if (_previewPage >= doc.pageCount) _previewPage = 0;

    return SectionPage(
      section: Section.reports,
      title: 'PDF report',
      leading: RoundIconButton(
        icon: Icons.chevron_left,
        label: 'Back',
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      hero: HeroTabs(
        trackColor: c.isBlack ? Colors.white12 : Section.reports.dark,
        labels: const ['Weekly', 'Monthly'],
        index: _tab,
        onChanged: (i) => setState(() {
          _tab = i;
          _previewPage = 0;
        }),
      ),
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // The real pages, far off screen, so they can be turned into pictures.
            Positioned(
              left: -10000,
              top: 0,
              child: Column(
                children: [
                  for (var i = 0; i < doc.pageCount; i++)
                    RepaintBoundary(
                      key: _keys[i],
                      child: ReportPaper(doc: doc, page: i),
                    ),
                ],
              ),
            ),
            Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      kPagePadding,
                      16,
                      kPagePadding,
                      8,
                    ),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDFF5EC),
                          borderRadius: BorderRadius.circular(
                            kRadiusScreenCard,
                          ),
                        ),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: FittedBox(
                                fit: BoxFit.fitWidth,
                                child: ReportPaper(
                                  doc: doc,
                                  page: _previewPage,
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            GestureDetector(
                              onTap: doc.pageCount > 1
                                  ? () => setState(
                                      () => _previewPage =
                                          (_previewPage + 1) % doc.pageCount,
                                    )
                                  : null,
                              child: HeroPill(
                                doc.pageLabel(_previewPage),
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const AppText.name('Add every expense'),
                        subtitle: const AppText.small(
                          'Full list after the summary',
                          maxLines: 2,
                        ),
                        value: _everyExpense,
                        onChanged: (v) => setState(() {
                          _everyExpense = v;
                          _previewPage = 0;
                        }),
                      ),
                      const SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: AppText.name('Make it automatically'),
                        subtitle: AppText.small(
                          'Coming later: every Saturday morning, or the 1st',
                          maxLines: 2,
                        ),
                        value: false,
                        onChanged: null,
                      ),
                      const SizedBox(height: 8),
                      PrimaryButton(
                        label: 'Export CSV',
                        secondary: true,
                        onPressed: _busy ? null : _exportCsv,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    kPagePadding,
                    4,
                    kPagePadding,
                    kPagePadding,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: HeroButton(
                          label: 'Share',
                          yellow: true,
                          expand: true,
                          onPressed: () => _make((n, b) async {
                            await out.share(n, Uint8List.fromList(b));
                            return null;
                          }),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PrimaryButton(
                          label: _busy ? 'Making…' : 'Save PDF',
                          section: Section.reports,
                          onPressed: _busy
                              ? null
                              : () => _make(
                                  (n, b) async =>
                                      'Saved to ${await out.save(n, Uint8List.fromList(b))}',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
