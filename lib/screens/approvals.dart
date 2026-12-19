import 'package:flutter/material.dart';

import '../api.dart';
import '../labels.dart';
import '../ui.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key});

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  bool _history = false;
  int _page = 0;

  /// The kind of request shown; null shows all.
  String? _type;

  Future<(List, Map<int, String>)> _load() async {
    final r = await Future.wait([
      Api.get('/api/admin/approvals?pending=${!_history}&page=$_page'),
      Api.get('/api/admin/categories'),
    ]);
    return (r[0] as List, {for (final c in r[1] as List) c['id'] as int: categoryName(c)});
  }

  @override
  Widget build(BuildContext context) => DataPage<(List, Map<int, String>)>(
    key: ValueKey('$_history$_page'),
    title: tr('الموافقات', 'Approvals'),
    load: _load,
    actions: (_) => [
      SegmentedButton<bool>(
        segments: [
          ButtonSegment(value: false, label: Text(tr('المعلقة', 'Pending'))),
          ButtonSegment(value: true, label: Text(tr('القرارات السابقة', 'History'))),
        ],
        selected: {_history},
        onSelectionChanged: (s) => setState(() {
          _history = s.first;
          _page = 0;
          _type = null;
        }),
      ),
    ],
    builder: (context, data, reload) {
      final (items, tabs) = data;
      final counts = <String, int>{};
      for (final r in items) {
        counts.update(r['type'] as String, (n) => n + 1, ifAbsent: () => 1);
      }
      final type = counts.containsKey(_type) ? _type : null;
      // a chip counts the page on screen, so it says so only when the page holds everything
      final complete = _page == 0 && items.length < 50;
      Widget chip(String label, String? value, int count) => ChoiceChip(
        label: Text(complete ? '$label  $count' : label),
        selected: type == value,
        showCheckmark: false,
        onSelected: (_) => setState(() => _type = value),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (counts.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  chip(tr('الكل', 'All'), null, items.length),
                  for (final e in counts.entries) chip(requestType(e.key), e.key, e.value),
                ],
              ),
            ),
          Expanded(
            child: items.isEmpty
                ? Center(child: Text(tr('لا توجد طلبات', 'No requests')))
                : CardGrid(
                    cards: [
                      for (final r in items)
                        if (type == null || r['type'] == type) _card(r, tabs, reload),
                    ],
                    footer: _page == 0 && items.length < 50
                        ? null
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton(
                                onPressed: _page == 0 ? null : () => setState(() => _page--),
                                child: Text(tr('السابق', 'Previous')),
                              ),
                              TextButton(
                                onPressed: items.length < 50 ? null : () => setState(() => _page++),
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

  Widget _card(Map r, Map<int, String> tabs, VoidCallback reload) {
    final status = r['status'] as String;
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
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Pill(requestType(r['type']), navy),
                  if (status == 'APPROVED') Pill(tr('موافق', 'Approved'), green),
                  if (status == 'REJECTED') Pill(tr('مرفوض', 'Rejected'), red),
                  if (status == 'CANCELLED') Pill(tr('سحبه صاحبه', 'Replaced'), Colors.grey),
                  Text(iso(localTime(r['createdAt'])), style: const TextStyle(fontSize: 12, color: Colors.black54)),
                  if (r['decidedBy'] != null)
                    Text('${r['decidedBy']}', style: const TextStyle(fontSize: 12, color: Colors.black54)),
                ],
              ),
              const SizedBox(height: 8),
              ..._details(r['type'], r['payload'] as Map, tabs),
              if (r['note'] != null) infoLine(Icons.sticky_note_2_outlined, tr('ملاحظة', 'Note'), r['note']),
              if (status == 'PENDING') ...[
                const Spacer(),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(onPressed: () => _decide(r['id'], true, reload), child: Text(tr('موافقة', 'Approve'))),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: red),
                        onPressed: () => _decide(r['id'], false, reload),
                        child: Text(tr('رفض', 'Reject')),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _details(String type, Map p, Map<int, String> tabs) {
    Widget line(String label, Object? value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Text.rich(
        TextSpan(
          text: '$label: ',
          style: const TextStyle(color: Colors.black54),
          children: [
            TextSpan(
              text: '${value ?? '—'}',
              style: const TextStyle(color: Colors.black87),
            ),
          ],
        ),
        style: const TextStyle(fontSize: 13),
      ),
    );
    switch (type) {
      case 'EMPLOYEE_JOIN':
        return [
          line(tr('الاسم', 'Name'), p['name']),
          line(tr('الهاتف', 'Phone'), iso(p['phone'])),
          line(tr('الجهة', 'Department'), p['department']),
        ];
      case 'FAMILY_ADD':
        return [
          line(tr('الاسم', 'Name'), '${p['name']} · ${relationName(p['relation'])}'),
          line(tr('الهاتف', 'Phone'), iso(p['phone'])),
          line(tr('تابع لـ', 'Family of'), p['employeeName']),
        ];
      case 'FAMILY_REMOVE':
        return [
          line(tr('الموظف', 'Employee'), p['employeeName']),
          line(tr('يطلب إزالة', 'Asks to remove'), '${p['name']} · ${relationName(p['relation'])}'),
          line(tr('السبب', 'Reason'), '${removalReason(p['reason'])} ${p['details']}'),
        ];
      case 'PHONE_CHANGE':
        return [
          line(tr('الاسم', 'Name'), p['name']),
          line(tr('الرقم الحالي', 'Current'), iso(p['oldPhone'])),
          line(tr('الرقم الجديد', 'New'), iso(p['newPhone'])),
        ];
      case 'MERCHANT_REGISTRATION':
        return [
          line(tr('المحل', 'Shop'), p['name']),
          line(tr('رقم الرخصة', 'License'), iso(p['licenseNo'])),
          line(tr('المالك', 'Owner'), '${p['ownerName']} · ${iso(p['ownerPhone'])}'),
          line(tr('الموقع', 'Location'), p['location']),
          line(tr('النشاط', 'Activity'), tabs[p['activityId']]),
          line(tr('رقم التواصل', 'Contact'), iso(p['contactPhone'])),
        ];
      case 'NEW_OFFER':
      case 'OFFER_EDIT':
        final after = p['after'] as Map, before = p['before'] as Map?;
        final now = offerFields(after, tabs), old = before == null ? null : offerFields(before, tabs);
        return [
          line(tr('المحل', 'Shop'), p['merchantName']),
          for (final e in now.entries)
            if (old != null && old[e.key] != e.value)
              Text(
                '${e.key}: ${old[e.key]}  ${isArabic ? '←' : '→'}  ${e.value}',
                style: const TextStyle(fontSize: 13, color: amber, fontWeight: FontWeight.w700),
              )
            else
              line(e.key, e.value),
        ];
      default:
        return [Text('$p')];
    }
  }

  Future<void> _decide(int id, bool approve, VoidCallback reload) async {
    final note = TextEditingController();
    if (approve) {
      await attempt(context, () => Api.post('/api/admin/approvals/$id/approve'));
    } else {
      await formDialog(
        context,
        title: tr('رفض الطلب', 'Reject the request'),
        fields: (_) => [field(note, tr('السبب (اختياري)', 'Reason (optional)'))],
        save: () => Api.post('/api/admin/approvals/$id/reject', {'note': note.text}),
      );
    }
    reload();
  }
}
