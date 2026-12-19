import 'dart:convert';

import 'package:flutter/material.dart';

import '../api.dart';
import '../labels.dart';
import '../ui.dart';
import 'settings.dart';

class AdminsScreen extends StatefulWidget {
  const AdminsScreen({super.key});

  @override
  State<AdminsScreen> createState() => _AdminsScreenState();
}

class _AdminsScreenState extends State<AdminsScreen> {
  int _page = 0;

  Future<void> _add(VoidCallback reload) async {
    final name = TextEditingController(), password = TextEditingController();
    final saved = await formDialog(
      context,
      title: tr('مستخدم إدارة جديد', 'New admin'),
      fields: (_) => [
        field(name, tr('اسم المستخدم', 'Username'), ltr: true),
        field(password, tr('كلمة المرور (12 حرفاً على الأقل)', 'Password (12+ characters)'), ltr: true, secret: true),
      ],
      save: () => Api.post('/api/admin/admins', {'username': name.text, 'password': password.text}),
    );
    if (saved) reload();
  }

  Future<void> _disable(Map a, VoidCallback reload) async {
    if (!await confirm(context, tr('إيقاف المستخدم ${a['username']}؟', 'Disable ${a['username']}?')) || !mounted) return;
    await attempt(context, () => Api.post('/api/admin/admins/${a['id']}/disable'));
    reload();
  }

  @override
  Widget build(BuildContext context) => DataPage<(List, List)>(
    key: ValueKey(_page),
    title: tr('المستخدمون والسجل', 'Admins & audit'),
    load: () async {
      final r = await Future.wait([Api.get('/api/admin/admins'), Api.get('/api/admin/audit?page=$_page')]);
      return (r[0] as List, r[1] as List);
    },
    actions: (reload) => [
      FilledButton.icon(onPressed: () => _add(reload), icon: const Icon(Icons.add), label: Text(tr('مستخدم', 'Admin'))),
    ],
    builder: (context, data, reload) {
      final (admins, log) = data;
      final names = {for (final a in admins) a['id']: '${a['username']}'};
      final people = Card(
        margin: EdgeInsets.zero,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final a in admins)
              ListTile(
                dense: true,
                leading: CircleAvatar(
                  radius: 15,
                  backgroundColor: sand,
                  child: Text('${a['username']}'.characters.first.toUpperCase(), style: const TextStyle(color: navy)),
                ),
                title: Text('${a['username']}', overflow: TextOverflow.ellipsis),
                trailing: a['username'] == Api.username
                    ? Pill(tr('أنت', 'You'), navy)
                    : a['active'] == true || a['active'] == 1
                    ? TextButton(onPressed: () => _disable(a, reload), child: Text(tr('إيقاف', 'Disable')))
                    : Pill(tr('موقوف', 'Disabled'), red),
              ),
          ],
        ),
      );
      final history = Column(
        children: [
          Expanded(
            child: tableCard(
              [tr('الوقت', 'Time'), tr('من', 'Who'), tr('العملية', 'Action'), tr('التفاصيل', 'Details')],
              [
                for (final l in log)
                  [ltr(localTime(l['at'])), Text('${l['admin']}'), Text(_action('${l['action']}')), _detail(l as Map, names)],
              ],
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(onPressed: _page == 0 ? null : () => setState(() => _page--), child: Text(tr('السابق', 'Previous'))),
              TextButton(onPressed: log.length < 50 ? null : () => setState(() => _page++), child: Text(tr('التالي', 'Next'))),
            ],
          ),
        ],
      );
      return LayoutBuilder(
        builder: (context, box) => box.maxWidth >= 900
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 270,
                    height: box.maxHeight,
                    child: Align(alignment: Alignment.topCenter, child: people),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(height: box.maxHeight, child: history),
                  ),
                ],
              )
            : Column(
                children: [
                  SizedBox(height: 180, child: people),
                  Expanded(child: history),
                ],
              ),
      );
    },
  );

  Widget _detail(Map l, Map<dynamic, String> admins) {
    final text = auditDetail(l, admins);
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 330),
      child: Tooltip(
        message: text.$2 ?? text.$1,
        child: Text(text.$1, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  String _action(String a) => switch (a) {
    'EMPLOYEE_ADDED' => tr('إضافة موظف', 'Employee added'),
    'EMPLOYEE_UPDATED' => tr('تعديل موظف', 'Employee changed'),
    'EMPLOYEE_SUSPENDED' => tr('إيقاف موظف', 'Employee suspended'),
    'EMPLOYEE_ACTIVATED' => tr('تفعيل موظف', 'Employee activated'),
    'EMPLOYEES_IMPORTED' => tr('استيراد موظفين', 'Employees imported'),
    'TAB_CREATED' => tr('إنشاء تبويبة', 'Tab created'),
    'TAB_UPDATED' => tr('تعديل تبويبة', 'Tab changed'),
    'TAB_HIDDEN' => tr('إخفاء تبويبة', 'Tab hidden'),
    'TAB_SHOWN' => tr('إظهار تبويبة', 'Tab shown'),
    'TABS_REORDERED' => tr('ترتيب التبويبات', 'Tabs reordered'),
    'REPORT_HANDLED' => tr('معالجة بلاغ', 'Report handled'),
    'REPORT_OPEN' => tr('إعادة فتح بلاغ', 'Report reopened'),
    'SETTINGS_CHANGED' => tr('تغيير الإعدادات', 'Settings changed'),
    'REQUEST_APPROVED' => tr('الموافقة على طلب', 'Request approved'),
    'REQUEST_REJECTED' => tr('رفض طلب', 'Request rejected'),
    'ADMIN_CREATED' => tr('إضافة مستخدم إدارة', 'Admin added'),
    'ADMIN_DISABLED' => tr('إيقاف مستخدم إدارة', 'Admin disabled'),
    'DATA_EXPORTED' => tr('تصدير البيانات', 'Data exported'),
    'MERCHANT_OFFERS_PAUSED' => tr('إيقاف عروض محل', 'Shop offers paused'),
    'MERCHANT_OFFERS_RESUMED' => tr('استئناف عروض محل', 'Shop offers resumed'),
    _ => a,
  };
}

/// What an entry was about: a line for the table and, when there is more, the full text.
(String, String?) auditDetail(Map l, Map<dynamic, String> admins) {
  Map d = const {};
  if (l['details'] != null) {
    final decoded = jsonDecode('${l['details']}');
    if (decoded is Map) d = decoded;
  }
  final id = l['entityId'];
  final number = id == null ? '' : iso('#$id');
  switch (l['action']) {
    case 'SETTINGS_CHANGED':
      final all = [for (final e in d.entries) '${settingName('${e.key}')}: ${iso(e.value)}'];
      // the portal sends every setting on each save, so a long list says nothing about what changed
      if (all.length > 3) return ('${tr('حُفظت الإعدادات', 'Settings saved')} (${all.length})', all.join('\n'));
      return (all.join(' · '), null);
    case 'EMPLOYEES_IMPORTED':
      return (
        '${tr('أضيف', 'Added')} ${d['added']} · ${tr('حُدّث', 'Updated')} ${d['updated']} · ${tr('مرفوض', 'Rejected')} ${d['errors']}',
        null,
      );
    case 'REQUEST_APPROVED' || 'REQUEST_REJECTED':
      return ('${requestType('${d['type']}')} $number', null);
  }
  final name = d['name'] ?? d['username'] ?? (l['entity'] == 'admin' ? admins[id] : null);
  if (name != null) return ('$name', null);
  final kind = switch (l['entity']) {
    'employee' => tr('موظف', 'Employee'),
    'report' => tr('بلاغ', 'Report'),
    'merchant' => tr('محل', 'Shop'),
    'category' => id == null ? '' : tr('تبويبة', 'Tab'),
    'admin' => tr('مستخدم', 'Admin'),
    'data' => tr('كل البيانات', 'All data'),
    _ => '',
  };
  return ('$kind $number'.trim(), null);
}
