import 'money_rules.dart';

/// Days and date for a goal, at a given saving per day.
class GoalPlan {
  const GoalPlan(this.days, this.date);

  /// Null = cannot tell (not saving yet, or fewer than 7 days of data).
  final int? days;
  final DateTime? date;
}

/// [basePerDay] is what the user saves now. [lessPerDay] is the extra they chose to save by spending less.
GoalPlan planFor({
  required int price,
  required int saved,
  required int basePerDay,
  int lessPerDay = 0,
  required bool enoughData,
  required DateTime today,
}) {
  if (!enoughData) return const GoalPlan(null, null);
  final days = daysForGoal(price: price, saved: saved, perDay: basePerDay + lessPerDay);
  if (days == null) return const GoalPlan(null, null);
  return GoalPlan(days, today.add(Duration(days: days)));
}
