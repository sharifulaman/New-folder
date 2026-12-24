import 'package:flutter/material.dart';

import '../app/tokens.dart';
import '../core/money.dart';
import '../core/report_doc.dart';

/// One A4 page of the PDF report, drawn with Flutter so Bangla joined letters are always right.
/// The preview on screen and the PDF both use this same widget. Fixed light colours, like paper.
class ReportPaper extends StatelessWidget {
  const ReportPaper({super.key, required this.doc, required this.page});
  final ReportDoc doc;
  final int page;

  /// A4 in points.
  static const width = 595.0;
  static const height = 842.0;

  static const _green = Color(0xFF0B6B50);
  static const _line = Color(0xFFE3E7EF);
  static const _grey = Color(0xFF5B6478);

  TextStyle _t(double size, {FontWeight w = FontWeight.w400, Color color = kInk}) =>
      TextStyle(fontFamily: kFontFamily, fontSize: size, fontWeight: w, color: color, height: 1.25);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DefaultTextStyle(
        style: _t(13),
        child: ColoredBox(
          color: Colors.white,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(44, 44, 44, 32),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _header(),
              const SizedBox(height: 22),
              Expanded(child: page == 0 ? _summary() : _list()),
              const SizedBox(height: 16),
              _footer(),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _header() => Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: _green, borderRadius: BorderRadius.circular(10)),
          child: Text('T', style: _t(20, w: FontWeight.w700, color: Colors.white)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Takzo', style: _t(18, w: FontWeight.w700)),
            if (doc.userName.isNotEmpty) Text(doc.userName, style: _t(13, color: _grey)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(doc.title, style: _t(16, w: FontWeight.w700, color: _green)),
          Text(doc.range, style: _t(13, color: _grey)),
        ]),
      ]);

  Widget _summary() => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          for (var i = 0; i < doc.stats.length; i++) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFF2F5FA), borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(doc.stats[i].label, style: _t(12, color: _grey)),
                  const SizedBox(height: 2),
                  FittedBox(fit: BoxFit.scaleDown, child: Text(doc.stats[i].value, style: _t(17, w: FontWeight.w700))),
                ]),
              ),
            ),
          ],
        ]),
        const SizedBox(height: 22),
        SizedBox(height: 150, child: _bars()),
        const SizedBox(height: 18),
        Expanded(
          child: Column(children: [
            for (final c in doc.categories.take(8))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Container(width: 12, height: 12, decoration: BoxDecoration(color: c.category.solid, shape: BoxShape.circle)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(doc.bangla ? c.category.bn : c.category.en, style: _t(14))),
                  Text(doc.bangla ? '${toBanglaDigits('${c.percent}')}%' : '${c.percent}%', style: _t(13, color: _grey)),
                  const SizedBox(width: 16),
                  SizedBox(
                    width: c.budget > 0 ? 160 : 110,
                    child: c.budget > 0
                        ? Text(
                            '${doc.bangla ? '৳' : 'Tk'} ${formatWhole(c.paisa, bangla: doc.bangla)} / ${formatWhole(c.budget, bangla: doc.bangla)}',
                            textAlign: TextAlign.end,
                            style: _t(14, w: FontWeight.w700, color: c.paisa >= c.budget ? const Color(0xFFC62828) : kInk),
                          )
                        : Text('${doc.bangla ? '৳' : 'Tk'} ${formatWhole(c.paisa, bangla: doc.bangla)}',
                            textAlign: TextAlign.end, style: _t(14, w: FontWeight.w700)),
                  ),
                ]),
              ),
            if (doc.categories.isEmpty) Text(doc.bangla ? 'এই সময়ে কোনো খরচ নেই।' : 'No spending in this time.', style: _t(14, color: _grey)),
          ]),
        ),
        Container(height: 1, color: _line),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(children: [
            Expanded(child: Text(doc.bangla ? 'মোট' : 'Total', style: _t(17, w: FontWeight.w700))),
            Text(doc.total, style: _t(20, w: FontWeight.w700, color: _green)),
          ]),
        ),
      ]);

  Widget _bars() {
    final top = doc.bars.fold<int>(0, (m, b) => b.paisa > m ? b.paisa : m);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      for (final b in doc.bars)
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
            Expanded(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: top == 0 ? 0.02 : (b.paisa / top).clamp(0.02, 1.0),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 6),
                    decoration: BoxDecoration(
                      color: b.paisa == top && top > 0 ? kYellow : _green,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(b.label, style: _t(11, color: _grey))),
          ]),
        ),
    ]);
  }

  Widget _list() => Column(children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: Row(children: [
            SizedBox(width: 64, child: Text(doc.bangla ? 'তারিখ' : 'Date', style: _t(12, color: _grey))),
            Expanded(child: Text(doc.bangla ? 'কীসের জন্য' : 'What for', style: _t(12, color: _grey))),
            SizedBox(width: 100, child: Text(doc.bangla ? 'অ্যাকাউন্ট' : 'Account', style: _t(12, color: _grey))),
            SizedBox(width: 90, child: Text(doc.bangla ? 'টাকা' : 'Amount', textAlign: TextAlign.end, style: _t(12, color: _grey))),
          ]),
        ),
        Container(height: 1, color: _line),
        for (final r in doc.rowsOnPage(page))
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: _line))),
            child: Row(children: [
              SizedBox(width: 64, child: Text(r.date, style: _t(13))),
              Expanded(child: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(13, w: FontWeight.w600))),
              SizedBox(width: 100, child: Text(r.account, maxLines: 1, overflow: TextOverflow.ellipsis, style: _t(12, color: _grey))),
              SizedBox(width: 90, child: Text(formatNumber(r.paisa, bangla: doc.bangla), textAlign: TextAlign.end, style: _t(13, w: FontWeight.w700))),
            ]),
          ),
      ]);

  Widget _footer() => Row(children: [
        Expanded(child: Text(doc.bangla ? 'ট্যাকজো · সব তথ্য আপনার ফোনেই থাকে' : 'Takzo · all your data stays on your phone', style: _t(11, color: _grey))),
        Text(doc.pageLabel(page), style: _t(11, color: _grey)),
      ]);
}
