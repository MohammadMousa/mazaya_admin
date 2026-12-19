import 'package:flutter/material.dart';

import '../api.dart';
import '../labels.dart';
import '../ui.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  int _page = 0;

  /// Open, handled, or (null) both.
  String? _status;

  @override
  Widget build(BuildContext context) => DataPage<List>(
    key: ValueKey(_page),
    title: tr('البلاغات', 'Reports'),
    load: () async => await Api.get('/api/admin/reports?page=$_page') as List,
    builder: (context, items, reload) {
      final open = items.where((r) => r['status'] == 'OPEN').length;
      final complete = _page == 0 && items.length < 100;
      Widget chip(String label, String? value, int count) => ChoiceChip(
        label: Text(complete ? '$label  $count' : label),
        selected: _status == value,
        showCheckmark: false,
        onSelected: (_) => setState(() => _status = value),
      );
      final shown = [
        for (final r in items)
          if (_status == null || r['status'] == _status) r as Map,
      ];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (items.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  chip(tr('الكل', 'All'), null, items.length),
                  chip(tr('قيد المراجعة', 'Under review'), 'OPEN', open),
                  chip(tr('تم التعامل معه', 'Handled'), 'HANDLED', items.length - open),
                ],
              ),
            ),
          Expanded(
            child: shown.isEmpty && _page == 0
                ? Center(child: Text(tr('لا توجد بلاغات', 'No reports')))
                : CardGrid(
                    cards: [for (final r in shown) _card(r, reload)],
                    footer: _page == 0 && items.length < 100
                        ? null
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton(
                                onPressed: _page == 0 ? null : () => setState(() => _page--),
                                child: Text(tr('السابق', 'Previous')),
                              ),
                              TextButton(
                                onPressed: items.length < 100 ? null : () => setState(() => _page++),
                                child: Text(tr('التالي', 'Next')),
                              ),
                            ],
                          ),
                  ),
          ),
        ],
      );
    },
  );

  Widget _card(Map r, VoidCallback reload) {
    final isOpen = r['status'] == 'OPEN', paused = r['offersPaused'] == 1;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: SelectionArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  isOpen ? Pill(tr('قيد المراجعة', 'Under review'), amber) : Pill(tr('تم التعامل معه', 'Handled'), green),
                  if (paused) Pill(tr('عروض المحل موقوفة', 'Shop offers paused'), red),
                ],
              ),
              const SizedBox(height: 8),
              Text('${r['shop']}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${r['title']}', style: const TextStyle(fontSize: 13, color: Colors.black54)),
              const SizedBox(height: 6),
              Text(reportReason(r['reason']), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              if (r['details'] != null) Text('${r['details']}', style: const TextStyle(fontSize: 13)),
              const SizedBox(height: 6),
              infoLine(Icons.person_outline, tr('من', 'From'), '${r['reporter']} · ${iso(r['phone'])}'),
              infoLine(Icons.event, tr('التاريخ', 'Date'), iso(r['date'])),
              infoLine(
                Icons.flag_outlined,
                tr('بلاغات على هذا المحل', 'Reports on this shop'),
                '${tr('بلاغات على هذا المحل', 'Reports on this shop')}: ${r['shopReports']}',
              ),
              const Spacer(),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonal(
                      onPressed: () async {
                        await attempt(
                          context,
                          () => Api.put('/api/admin/reports/${r['id']}', {'status': isOpen ? 'HANDLED' : 'OPEN'}),
                        );
                        reload();
                      },
                      child: Text(
                        isOpen ? tr('تم التعامل معه', 'Mark handled') : tr('إعادة فتح', 'Reopen'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        if (!paused &&
                            !await confirm(context, tr('إيقاف عروض ${r['shop']} مؤقتاً؟', 'Pause the offers of ${r['shop']}?'))) {
                          return;
                        }
                        if (!mounted) return;
                        await attempt(
                          context,
                          () => Api.post('/api/admin/merchants/${r['merchantId']}/${paused ? 'resume' : 'pause'}'),
                        );
                        reload();
                      },
                      child: Text(
                        paused ? tr('استئناف عروض المحل', 'Resume shop offers') : tr('إيقاف عروض المحل', 'Pause shop offers'),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
