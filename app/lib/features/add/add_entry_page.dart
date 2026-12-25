import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../app/tokens.dart';
import '../../core/categories.dart';
import '../../core/money.dart';
import '../../data/database.dart';
import '../../data/providers.dart';
import '../../widgets/widgets.dart';

/// 08 Add by typing. Also used to edit an entry when [editId] is given.
/// Three taps for a normal expense: amount, category, Save.
class AddEntryPage extends ConsumerStatefulWidget {
  const AddEntryPage({super.key, this.editId});
  final int? editId;

  @override
  ConsumerState<AddEntryPage> createState() => _AddEntryPageState();
}

class _AddEntryPageState extends ConsumerState<AddEntryPage> {
  int _tab = 0; // 0 spent, 1 received, 2 moved
  String _amount = '';
  Category? _category;
  String? _customCategoryKey;
  int? _fromId;
  int? _toId;
  final _title = TextEditingController();
  Entry? _editing;
  bool _loaded = false;

  static const _kinds = [EntryKind.expense, EntryKind.income, EntryKind.transfer];

  @override
  void initState() {
    super.initState();
    _fromId = ref.read(settingsProvider).lastAccountId;
    if (widget.editId != null) _loadEdit(widget.editId!);
  }

  Future<void> _loadEdit(int id) async {
    final e = await ref.read(entryRepositoryProvider).getOne(id);
    if (e == null || !mounted) return;
    setState(() {
      _editing = e;
      _tab = _kinds.indexOf(e.kind);
      _amount = formatNumber(e.amount).replaceAll(',', '');
      _category = Category.fromId(e.category);
      _fromId = e.accountId;
      _toId = e.toAccountId;
      _title.text = e.title;
      _loaded = true;
    });
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<int> _defaultAccountId() async {
    final accounts = ref.read(accountsProvider).value ?? await ref.read(accountRepositoryProvider).getActive();
    final last = _fromId;
    if (last != null && accounts.any((a) => a.id == last)) return last;
    return accounts.firstWhere((a) => a.kind == AccountKind.cash, orElse: () => accounts.first).id;
  }

  Future<void> _save() async {
    final amount = parsePaisa(_amount);
    if (amount <= 0) return;
    final repo = ref.read(entryRepositoryProvider);
    final kind = _kinds[_tab];
    final from = await _defaultAccountId();
    final cat = kind == EntryKind.transfer ? 'other' : (_customCategoryKey ?? (_category ?? Category.other).name);
    final name = ref.read(accountNameProvider);
    final defaultTitle = switch (kind) {
      EntryKind.expense => _customCategoryKey != null ? _title.text.trim() : (_category ?? Category.other).en,
      EntryKind.income => 'Received',
      EntryKind.transfer => _toId == null ? 'Moved' : 'Moved to ${name(_toId!)}',
    };
    final title = _title.text.trim().isEmpty ? defaultTitle : _title.text.trim();

    final editing = _editing;
    if (editing != null) {
      await repo.update(editing.copyWith(
        kind: kind,
        amount: amount,
        accountId: from,
        toAccountId: Value(kind == EntryKind.transfer ? _toId : null),
        category: cat,
        title: title,
        needsCheck: false,
      ));
    } else {
      await repo.add(
        kind: kind,
        amount: amount,
        accountId: from,
        toAccountId: kind == EntryKind.transfer ? _toId : null,
        category: cat,
        title: title,
      );
    }
    await ref.read(settingsProvider).setLastAccountId(from);
    if (kind == EntryKind.expense && title.isNotEmpty && title != defaultTitle) {
      final catRepo = ref.read(categoryRepositoryProvider);
      final existing = await catRepo.getSubcategories(cat);
      final match = existing.where((s) => s.name.toLowerCase() == title.toLowerCase()).firstOrNull;
      if (match != null) {
        await catRepo.bumpSubcategory(match.id);
      } else {
        await catRepo.addSubcategory(cat, title);
      }
    }
    if (mounted && kind == EntryKind.expense) {
      final budget = ref.read(settingsProvider).categoryBudget(cat);
      if (budget > 0) {
        final entries = ref.read(allEntriesProvider).value ?? const [];
        final now = DateTime.now();
        final monthStart = DateTime(now.year, now.month);
        final spent = entries
            .where((e) => e.category == cat && !e.happenedAt.isBefore(monthStart))
            .fold<int>(0, (sum, e) => sum + e.amount) + amount;
        if (spent >= budget) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red,
            content: Text('Budget exceeded for ${Category.fromId(cat).en}!'),
          ));
        } else if (spent >= budget * 0.8) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.orange,
            content: Text('${Category.fromId(cat).en} budget: ${((spent * 100) ~/ budget)}% used'),
          ));
        }
      }
    }
    if (mounted) context.pop();
  }

  Future<void> _chooseFrom() async {
    final a = await pickAccount(context, selectedId: _fromId, title: _tab == 2 ? 'Move from' : 'Choose account');
    if (a != null) setState(() => _fromId = a.id);
  }

  Future<void> _chooseTo() async {
    final a = await pickAccount(context, selectedId: _toId, title: 'Move to');
    if (a != null) setState(() => _toId = a.id);
  }

  @override
  Widget build(BuildContext context) {
    final bangla = ref.watch(settingsStateProvider).bangla;
    final name = ref.watch(accountNameProvider);
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final fromId = _fromId ?? (accounts.isEmpty ? null : accounts.firstWhere((a) => a.kind == AccountKind.cash, orElse: () => accounts.first).id);
    final amountText = _amount.isEmpty ? '0' : _amount;
    final waiting = widget.editId != null && !_loaded;
    final isMove = _tab == 2;

    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          BackTitleBar(
            title: widget.editId != null ? 'Edit entry' : 'Add by hand',
            trailing: widget.editId != null
                ? null
                : Row(mainAxisSize: MainAxisSize.min, children: [
                    RoundIconButton(
                      icon: Icons.document_scanner_outlined,
                      label: 'Scan receipt',
                      background: context.colors.control,
                      color: context.colors.text,
                      onPressed: () => context.push('/scan'),
                    ),
                    const SizedBox(width: 8),
                    RoundIconButton(
                      icon: Icons.mic,
                      label: 'Add by voice',
                      background: context.colors.control,
                      color: context.colors.text,
                      onPressed: () => context.pushReplacement('/voice'),
                    ),
                  ]),
          ),
          Expanded(
            child: SingleChildScrollView(
              child: Column(children: [
                const SizedBox(height: 8),
                SegmentedTabs(
                  labels: const ['Spent', 'Received', 'Moved'],
                  index: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),
                if (_category != null || _customCategoryKey != null || widget.editId != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(kPagePadding, 12, kPagePadding, 0),
                    child: _SubcategoryField(
                      controller: _title,
                      categoryKey: _customCategoryKey ?? _category?.name ?? 'other',
                      onItemSelected: (name) => setState(() => _title.text = name),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: FittedBox(
                    child: AppText('Tk $amountText', size: 64, weight: FontWeight.w700),
                  ),
                ),
                if (!isMove)
                  CategoryGrid(
                    selected: _customCategoryKey == null ? _category : null,
                    selectedKey: _customCategoryKey,
                    onSelect: (cat) => setState(() { _category = cat; _customCategoryKey = null; }),
                    onSelectKey: (ac) => setState(() { _category = null; _customCategoryKey = ac.key; }),
                    bangla: bangla,
                  ),
                const SizedBox(height: 12),
                _AccountRow(
                  label: isMove ? 'From' : (_tab == 1 ? 'Into' : 'From'),
                  account: fromId == null ? '' : name(fromId),
                  onChange: _chooseFrom,
                ),
                if (isMove) ...[
                  const SizedBox(height: 8),
                  _AccountRow(label: 'To', account: _toId == null ? 'Choose' : name(_toId!), onChange: _chooseTo),
                ],
                const SizedBox(height: 12),
                NumPad(onKey: (k) => setState(() => _amount = applyNumKey(_amount, k))),
              ]),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(kPagePadding),
            child: PrimaryButton(
              label: 'Save',
              onPressed: waiting || parsePaisa(_amount) <= 0 || (isMove && (_toId == null || _toId == fromId))
                  ? null
                  : _save,
            ),
          ),
        ]),
      ),
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.label, required this.account, required this.onChange});
  final String label;
  final String account;
  final VoidCallback onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: kPagePadding),
      child: InkWell(
        borderRadius: BorderRadius.circular(kRadiusCard),
        onTap: onChange,
        child: Container(
          height: 60,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border.all(color: c.line),
            borderRadius: BorderRadius.circular(kRadiusCard),
          ),
          child: Row(children: [
            Icon(Icons.account_balance_wallet_outlined, color: c.sectionAccent(Section.today)),
            const SizedBox(width: 12),
            Expanded(
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(text: '$label '),
                  TextSpan(text: account, style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: kFontFamily, fontSize: TextSizes.body, color: c.text),
              ),
            ),
            AppText('Change', size: TextSizes.body, weight: FontWeight.w700, color: c.sectionAccent(Section.today)),
          ]),
        ),
      ),
    );
  }
}

/// Text field with autocomplete for subcategory item names (e.g. "চা" under Food).
/// Saves new items automatically when the user types a new name and saves the entry.
class _SubcategoryField extends ConsumerStatefulWidget {
  const _SubcategoryField({required this.controller, required this.categoryKey, required this.onItemSelected});
  final TextEditingController controller;
  final String categoryKey;
  final ValueChanged<String> onItemSelected;

  @override
  ConsumerState<_SubcategoryField> createState() => _SubcategoryFieldState();
}

class _SubcategoryFieldState extends ConsumerState<_SubcategoryField> {
  List<Subcategory> _suggestions = [];
  String _lastKey = '';

  @override
  void didUpdateWidget(_SubcategoryField old) {
    super.didUpdateWidget(old);
    if (old.categoryKey != widget.categoryKey) _loadSuggestions();
  }

  @override
  void initState() {
    super.initState();
    _loadSuggestions();
  }

  Future<void> _loadSuggestions() async {
    _lastKey = widget.categoryKey;
    final subs = await ref.read(categoryRepositoryProvider).getSubcategories(widget.categoryKey);
    if (mounted && _lastKey == widget.categoryKey) setState(() => _suggestions = subs);
  }

  @override
  Widget build(BuildContext context) {
    return Autocomplete<String>(
      optionsBuilder: (v) {
        final text = v.text.toLowerCase().trim();
        if (text.isEmpty) return _suggestions.map((s) => s.name).take(5);
        return _suggestions.map((s) => s.name).where((n) => n.toLowerCase().contains(text)).take(5);
      },
      onSelected: widget.onItemSelected,
      fieldViewBuilder: (ctx, ctl, focus, onSubmit) {
        // Sync with the external controller.
        if (ctl.text != widget.controller.text) ctl.text = widget.controller.text;
        ctl.addListener(() {
          if (widget.controller.text != ctl.text) widget.controller.text = ctl.text;
        });
        return TextField(
          controller: ctl,
          focusNode: focus,
          decoration: InputDecoration(
            labelText: 'What for?',
            hintText: _suggestions.isEmpty ? null : _suggestions.first.name,
            suffixIcon: _suggestions.isEmpty
                ? null
                : IconButton(icon: const Icon(Icons.arrow_drop_down, size: 20), onPressed: () {}),
          ),
        );
      },
    );
  }
}
