import 'package:flutter/material.dart';

/// Arabic is the default language; the app rebuilds when this changes.
final language = ValueNotifier<String>('ar');
bool get isArabic => language.value == 'ar';
String tr(String ar, String en) => isArabic ? ar : en;

const navy = Color(0xFF0C3A47);
const gold = Color(0xFFB98E45);
const sand = Color(0xFFE9D3A3);
const pearl = Color(0xFFF7F5F0);

/// Every error is a blocking dialog, so it cannot be missed.
Future<void> showError(BuildContext context, Object error) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (ctx) => AlertDialog(
    icon: Icon(Icons.error_outline, color: Theme.of(ctx).colorScheme.error, size: 32),
    content: SelectableText('$error'),
    actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('حسناً', 'OK')))],
  ),
);

void showDone(BuildContext context, String message) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

/// Runs an action and reports its failure. True when it succeeded.
Future<bool> attempt(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
    return true;
  } catch (e) {
    if (context.mounted) await showError(context, e);
    return false;
  }
}

Future<bool> confirm(BuildContext context, String question) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Text(question),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('إلغاء', 'Cancel'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(tr('نعم', 'Yes'))),
        ],
      ),
    ) ??
    false;

/// A dialog that stays open while saving fails.
Future<bool> formDialog(
  BuildContext context, {
  required String title,
  required List<Widget> Function(StateSetter) fields,
  required Future<void> Function() save,
}) async =>
    await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        var busy = false;
        return StatefulBuilder(
          builder: (ctx, setState) => AlertDialog(
            title: Text(title),
            content: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final f in fields(setState)) Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: f),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('إلغاء', 'Cancel'))),
              FilledButton(
                onPressed: busy
                    ? null
                    : () async {
                        setState(() => busy = true);
                        final ok = await attempt(ctx, save);
                        if (!ctx.mounted) return;
                        if (ok) {
                          Navigator.pop(ctx, true);
                        } else {
                          setState(() => busy = false);
                        }
                      },
                child: Text(tr('حفظ', 'Save')),
              ),
            ],
          ),
        );
      },
    ) ??
    false;

TextField field(TextEditingController c, String label, {bool ltr = false, bool secret = false}) => TextField(
  controller: c,
  obscureText: secret,
  textDirection: ltr ? TextDirection.ltr : null,
  decoration: InputDecoration(labelText: label),
);

/// Keeps a phone number, date or percentage left to right inside an Arabic sentence.
String iso(Object? value) => '\u2066${value ?? '—'}\u2069';

/// Phone numbers and dates read left to right inside Arabic text.
Widget ltr(String s) => Text(s, textDirection: TextDirection.ltr);

class Pill extends StatelessWidget {
  const Pill(this.text, this.color, {super.key});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
    decoration: BoxDecoration(color: color.withValues(alpha: .13), borderRadius: BorderRadius.circular(20)),
    child: Text(
      text,
      style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12),
    ),
  );
}

const green = Color(0xFF2E6B5D);
const amber = Color(0xFF9A6B14);
const red = Color(0xFFB3382C);

/// Loads data, shows a title with actions, and offers reload. `reload` is passed to the content.
class DataPage<T> extends StatefulWidget {
  const DataPage({super.key, required this.title, required this.load, required this.builder, this.actions});
  final String title;
  final Future<T> Function() load;
  final Widget Function(BuildContext, T, VoidCallback reload) builder;
  final List<Widget> Function(VoidCallback reload)? actions;

  @override
  State<DataPage<T>> createState() => DataPageState<T>();
}

class DataPageState<T> extends State<DataPage<T>> {
  T? _data;
  Object? _error;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    reload();
  }

  Future<void> reload() async {
    final mine = ++_request;
    try {
      final data = await widget.load();
      if (mounted && mine == _request) {
        setState(() {
          _data = data;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted && mine == _request) {
        setState(() => _error = e);
        await showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            Text(widget.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ...?widget.actions?.call(reload),
                IconButton(onPressed: reload, icon: const Icon(Icons.refresh), tooltip: tr('تحديث', 'Refresh')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: _data != null
              ? widget.builder(context, _data as T, reload)
              : Center(child: _error == null ? const CircularProgressIndicator() : Text('$_error')),
        ),
      ],
    ),
  );
}

/// A table inside a card that scrolls both ways.
Widget tableCard(List<String> columns, List<List<Widget>> rows) => Card(
  child: rows.isEmpty
      ? Center(child: Text(tr('لا توجد بيانات', 'Nothing here yet')))
      : LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: box.maxWidth),
                child: DataTable(
                  columns: [for (final c in columns) DataColumn(label: Text(c))],
                  rows: [
                    for (final r in rows) DataRow(cells: [for (final c in r) DataCell(c)]),
                  ],
                ),
              ),
            ),
          ),
        ),
);

/// A server time (UTC) as the reader's local date and time.
String localTime(Object? utc) {
  final t = DateTime.tryParse('$utc')?.toLocal();
  return t == null ? '—' : t.toString().substring(0, 16);
}

/// Cards side by side, as many as fit, those of one row equally tall.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.cards, this.footer});
  final List<Widget> cards;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = (box.maxWidth / 360).floor().clamp(1, 5);
      final rows = (cards.length / columns).ceil();
      return ListView.builder(
        itemCount: rows + (footer == null ? 0 : 1),
        itemBuilder: (context, row) => row == rows
            ? footer!
            : Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < columns; i++) ...[
                        if (i > 0) const SizedBox(width: 12),
                        Expanded(child: row * columns + i < cards.length ? cards[row * columns + i] : const SizedBox()),
                      ],
                    ],
                  ),
                ),
              ),
      );
    },
  );
}

/// One line of a card: an icon and its value; the label is the tooltip.
Widget infoLine(IconData icon, String label, Object? value, {Color? color}) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 2),
  child: Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Tooltip(
        message: label,
        child: Icon(icon, size: 16, color: color ?? Colors.black45),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text('${value ?? '—'}', style: TextStyle(fontSize: 13, color: color)),
      ),
    ],
  ),
);
