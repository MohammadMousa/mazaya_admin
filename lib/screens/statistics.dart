import 'dart:math';

import 'package:flutter/material.dart';

import '../api.dart';
import '../download.dart';
import '../labels.dart';
import '../ui.dart';

class _Data {
  _Data(this.stats, this.previous, this.counts);
  final Map stats;

  /// The period of the same length just before the shown one.
  final Map previous;
  final Map counts;
}

/// The landing page: it fits a desktop screen without scrolling.
class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key, required this.onApprovals, required this.onReports});
  final VoidCallback onApprovals;
  final VoidCallback onReports;

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  /// Null means the server's default: the last 30 days.
  DateTimeRange? _range;
  bool _exporting = false;

  String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  Future<_Data> _load() async {
    final query = _range == null ? '' : '?from=${_day(_range!.start)}&to=${_day(_range!.end)}';
    final r = await Future.wait([Api.get('/api/admin/stats$query'), Api.get('/api/admin/counts')]);
    final stats = r[0] as Map;
    final from = DateTime.parse('${stats['from']}T00:00:00Z'), to = DateTime.parse('${stats['to']}T00:00:00Z');
    final end = from.subtract(const Duration(days: 1));
    final start = end.subtract(to.difference(from));
    final previous = await Api.get('/api/admin/stats?from=${_day(start)}&to=${_day(end)}') as Map;
    return _Data(stats, previous['period'] as Map, r[1] as Map);
  }

  Future<void> _pick() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2024),
      lastDate: now,
      initialDateRange: _range,
    );
    if (picked != null) setState(() => _range = picked);
  }

  Future<void> _export() async {
    setState(() => _exporting = true);
    await attempt(context, () async {
      final bytes = await Api.bytes('/api/admin/export');
      downloadFile(
        bytes,
        'mazaya-${_day(DateTime.now())}.xlsx',
        'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
    });
    if (mounted) setState(() => _exporting = false);
  }

  @override
  Widget build(BuildContext context) => DataPage<_Data>(
    key: ValueKey(_range),
    title: tr('لوحة المعلومات', 'Dashboard'),
    load: _load,
    actions: (_) => [
      OutlinedButton.icon(
        onPressed: _pick,
        icon: const Icon(Icons.date_range),
        label: Text(_range == null ? tr('آخر 30 يوماً', 'Last 30 days') : iso('${_day(_range!.start)} – ${_day(_range!.end)}')),
      ),
      if (_range != null)
        TextButton(onPressed: () => setState(() => _range = null), child: Text(tr('آخر 30 يوماً', 'Last 30 days'))),
      FilledButton.icon(
        onPressed: _exporting ? null : _export,
        icon: const Icon(Icons.download),
        label: Text(tr('تصدير كل البيانات (Excel)', 'Export all data (Excel)')),
      ),
    ],
    builder: (context, data, _) => LayoutBuilder(builder: (context, box) => _dashboard(data, box)),
  );

  Widget _dashboard(_Data data, BoxConstraints box) {
    final totals = data.stats['totals'] as Map, period = data.stats['period'] as Map;
    final wide = box.maxWidth >= 900;
    final tiles = [
      _tile(tr('مرات الاستخدام', 'Uses'), period['uses'], previous: data.previous['uses']),
      _tile(tr('المستفيدين', 'People using offers'), period['people'], previous: data.previous['people']),
      _tile(tr('الموظفين', 'Employees'), totals['employees']),
      _tile(tr('أفراد العائلات', 'Family members'), totals['family']),
      _tile(tr('التجار', 'Merchants'), totals['merchants']),
      _tile(tr('العروض الظاهرة', 'Offers showing'), totals['offers']),
    ];
    final attention = [
      _attention(
        Icons.task_alt,
        tr('طلبات بانتظار الموافقة', 'Requests waiting'),
        data.counts['requests'] as int,
        widget.onApprovals,
      ),
      _attention(Icons.flag, tr('بلاغات مفتوحة', 'Open reports'), data.counts['reports'] as int, widget.onReports),
    ];
    final chart = _daily(data.stats);
    final lists = [
      _ranking(tr('أكثر العروض استخداماً', 'Most used offers'), [
        for (final r in data.stats['topOffers']) ('${r['title']}', '${r['shop']}', r['uses'] as int),
      ]),
      _ranking(tr('أكثر المحلات', 'Top shops'), [
        for (final r in data.stats['topShops']) ('${r['shop']}', null, r['uses'] as int),
      ]),
      _ranking(tr('الاستخدام حسب التبويبة', 'Use by tab'), [
        for (final r in data.stats['byTab']) (categoryName(r), null, r['uses'] as int),
      ]),
    ];
    const gap = SizedBox(width: 12, height: 12);

    if (!wide) {
      return ListView(
        children: [
          Wrap(spacing: 12, runSpacing: 12, children: [for (final t in tiles) SizedBox(width: 160, height: 108, child: t)]),
          gap,
          for (final a in attention) ...[SizedBox(height: 90, child: a), gap],
          SizedBox(height: 300, child: chart),
          for (final l in lists) ...[gap, SizedBox(height: 340, child: l)],
        ],
      );
    }
    return SingleChildScrollView(
      child: SizedBox(
        height: max(box.maxHeight, 700),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 108,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, t) in tiles.indexed) ...[if (i > 0) gap, Expanded(child: t)],
                ],
              ),
            ),
            gap,
            Expanded(
              flex: 9,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: chart),
                  gap,
                  SizedBox(
                    width: 250,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(child: attention[0]),
                        gap,
                        Expanded(child: attention[1]),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            gap,
            Expanded(
              flex: 11,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, l) in lists.indexed) ...[if (i > 0) gap, Expanded(child: l)],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panel(Widget child) => Card(
    margin: EdgeInsets.zero,
    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), child: child),
  );

  static const _muted = TextStyle(fontSize: 12, color: Colors.black54);
  static const _heading = TextStyle(fontWeight: FontWeight.w700);

  Widget _tile(String label, Object? value, {Object? previous}) {
    final now = value as num, before = previous as num?;
    Widget? change;
    if (before != null && before > 0) {
      final percent = ((now - before) * 100 / before).round();
      final color = percent > 0
          ? green
          : percent < 0
          ? red
          : Colors.black54;
      change = Tooltip(
        message: '${tr('الفترة السابقة', 'Previous period')}: $before',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              percent > 0
                  ? Icons.arrow_upward
                  : percent < 0
                  ? Icons.arrow_downward
                  : Icons.remove,
              size: 13,
              color: color,
            ),
            Text(
              iso('${percent.abs()}%'),
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
            ),
          ],
        ),
      );
    }
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: _muted),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$now',
                  style: const TextStyle(fontSize: 28, height: 1.4, fontWeight: FontWeight.w700, color: navy),
                ),
                if (change != null) ...[const SizedBox(width: 8), change],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _attention(IconData icon, String label, int count, VoidCallback open) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: open,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: (count > 0 ? amber : green).withValues(alpha: .13),
              child: Icon(icon, color: count > 0 ? amber : green),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$count',
                      style: const TextStyle(fontSize: 30, height: 1.3, fontWeight: FontWeight.w700, color: navy),
                    ),
                    Text(label, style: _muted),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );

  /// One column per day; long periods are summed by week. The server leaves out days without use.
  Widget _daily(Map stats) {
    final from = DateTime.parse('${stats['from']}T00:00:00Z'), to = DateTime.parse('${stats['to']}T00:00:00Z');
    final uses = {for (final r in stats['byDay']) '${r['day']}': r['uses'] as int};
    final days = to.difference(from).inDays + 1;
    final step = days > 62 ? 7 : 1;
    final columns = <(DateTime, int)>[];
    for (var i = 0; i < days; i += step) {
      var sum = 0;
      for (var j = i; j < min(i + step, days); j++) {
        sum += uses[_day(from.add(Duration(days: j)))] ?? 0;
      }
      columns.add((from.add(Duration(days: i)), sum));
    }
    final peak = columns.fold(0, (m, c) => max(m, c.$2));
    // the top of the scale: a round number above the peak whose half is whole
    var top = 2;
    for (var unit = 1; top < peak; unit *= 10) {
      for (final m in [1, 2, 3, 4, 5]) {
        if (top < peak) top = max(top, 2 * m * unit);
      }
    }
    final labelEvery = max(1, (columns.length / 6).ceil());
    String short(DateTime d) => iso('${d.day}/${d.month}');

    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(step == 1 ? tr('الاستخدام اليومي', 'Daily use') : tr('الاستخدام الأسبوعي', 'Weekly use'), style: _heading),
          Text('${iso(stats['from'])} – ${iso(stats['to'])}', style: _muted),
          const SizedBox(height: 8),
          Expanded(
            child: peak == 0
                ? Center(child: Text(tr('لا يوجد استخدام في هذه الفترة', 'No use in this period')))
                : LayoutBuilder(
                    builder: (context, box) {
                      const axis = 40.0, labels = 22.0, head = 8.0;
                      final plot = box.maxHeight - labels - head;
                      final slot = (box.maxWidth - axis) / columns.length;
                      return Stack(
                        children: [
                          for (final (share, value) in [(1.0, top), (.5, top ~/ 2), (0.0, 0)])
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: labels + plot * share - 8,
                              height: 16,
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: axis,
                                    child: Text('$value', style: _muted.copyWith(height: 1)),
                                  ),
                                  const Expanded(child: Divider(height: 1, thickness: 1, color: Color(0xFFE8E6E0))),
                                ],
                              ),
                            ),
                          PositionedDirectional(
                            start: axis,
                            end: 0,
                            top: head,
                            bottom: 0,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                for (final (day, value) in columns)
                                  Expanded(
                                    child: Tooltip(
                                      message: '${iso(_day(day))}: $value',
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          Container(
                                            height: plot * value / top,
                                            width: min(24, max(2, slot - 4)),
                                            decoration: const BoxDecoration(
                                              color: navy,
                                              borderRadius: BorderRadius.vertical(top: Radius.circular(4)),
                                            ),
                                          ),
                                          const SizedBox(height: labels),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          for (var i = 0; i < columns.length; i += labelEvery)
                            PositionedDirectional(
                              start: axis + slot * i + slot / 2 - 24,
                              width: 48,
                              bottom: 0,
                              child: Text(short(columns[i].$1), textAlign: TextAlign.center, style: _muted),
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  /// A ranked list, each row with a thin bar scaled to the first. Rows that do not fit are left out.
  Widget _ranking(String title, List<(String, String?, int)> rows) {
    final top = rows.fold(1, (m, r) => max(m, r.$3));
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: _heading),
          const SizedBox(height: 4),
          Expanded(
            child: rows.isEmpty
                ? Center(child: Text(tr('لا يوجد استخدام في هذه الفترة', 'No use in this period')))
                : LayoutBuilder(
                    builder: (context, box) {
                      const least = 34.0;
                      final shown = min(rows.length, max(1, box.maxHeight ~/ least));
                      final height = min(46.0, box.maxHeight / shown);
                      return Column(
                        children: [
                          for (final (name, note, value) in rows.take(shown))
                            SizedBox(
                              height: height,
                              child: Tooltip(
                                message: note == null ? name : '$name · $note',
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text.rich(
                                            TextSpan(
                                              text: name,
                                              children: [if (note != null) TextSpan(text: '  $note', style: _muted)],
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontSize: 13),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text('$value', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                      ],
                                    ),
                                    const SizedBox(height: 3),
                                    Align(
                                      alignment: AlignmentDirectional.centerStart,
                                      child: FractionallySizedBox(
                                        widthFactor: value / top,
                                        child: Container(
                                          height: 5,
                                          decoration: const BoxDecoration(
                                            color: navy,
                                            borderRadius: BorderRadiusDirectional.horizontal(end: Radius.circular(4)),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
