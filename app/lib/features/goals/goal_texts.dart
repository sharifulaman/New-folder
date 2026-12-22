import '../../core/month_summary.dart';

/// Words shown instead of a number of days when we cannot tell yet.
String noDaysMessage(MonthSummary m) => !m.enoughData
    ? 'I need a few more days to know'
    : 'You are not saving yet. Try spending Tk 100 less each day.';
