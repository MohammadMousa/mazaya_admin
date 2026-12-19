import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../api.dart';
import '../labels.dart';
import '../ui.dart';

class EmployeesScreen extends StatefulWidget {
  const EmployeesScreen({super.key});

  @override
  State<EmployeesScreen> createState() => _EmployeesScreenState();
}

class _EmployeesScreenState extends State<EmployeesScreen> {
  final _search = TextEditingController();
  final _list = GlobalKey<DataPageState<Map>>();
  int _page = 0;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _edit(VoidCallback reload, [Map? e]) async {
    final name = TextEditingController(text: e?['name']), phone = TextEditingController(text: e?['phone']);
    final department = TextEditingController(text: e?['department']);
    final saved = await formDialog(
      context,
      title: e == null ? tr('إضافة موظف', 'Add employee') : tr('تعديل موظف', 'Edit employee'),
      fields: (_) => [
        field(name, tr('الاسم', 'Name')),
        if (e == null) field(phone, tr('رقم الهاتف', 'Phone'), ltr: true),
        field(department, tr('القسم أو الجهة', 'Department')),
      ],
      save: () {
        final body = {'name': name.text, 'phone': phone.text, 'department': department.text};
        return e == null ? Api.post('/api/admin/employees', body) : Api.put('/api/admin/employees/${e['id']}', body);
      },
    );
    if (saved) reload();
  }

  Future<void> _import(VoidCallback reload) async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: ['csv', 'xlsx'], withData: true);
    final file = picked?.files.single;
    if (file?.bytes == null || !mounted) return;
    Map? result;
    if (!await attempt(context, () async => result = await Api.upload('/api/admin/employees/import', file!.name, file.bytes!))) {
      return;
    }
    reload();
    if (!mounted) return;
    final errors = result!['errors'] as List;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('نتيجة الاستيراد', 'Import result')),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${tr('أضيف', 'Added')}: ${result!['added']}'),
                Text('${tr('حُدّث', 'Updated')}: ${result!['updated']}'),
                Text('${tr('أسطر لم تُقبل', 'Rejected rows')}: ${errors.length}'),
                for (final x in errors.take(100))
                  Text('${tr('سطر', 'Row')} ${x['row']}: ${ApiError(400, x['code'], x['message'])}'),
              ],
            ),
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('حسناً', 'OK')))],
      ),
    );
  }

  Future<void> _family(Map e) async {
    List? members;
    if (!await attempt(context, () async => members = await Api.get('/api/admin/employees/${e['id']}/family')) || !mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${tr('عائلة', 'Family of')} ${e['name']}'),
        content: SizedBox(
          width: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (members!.isEmpty) Text(tr('لا يوجد أفراد', 'No members')),
              for (final m in members!)
                ListTile(
                  title: Text('${m['name']} · ${relationName(m['relation'])}'),
                  subtitle: ltr('${m['phone']}'),
                  trailing: m['status'] == 'ACTIVE'
                      ? Pill(tr('نشط', 'Active'), green)
                      : Pill(tr('بانتظار الموافقة', 'Pending'), amber),
                ),
            ],
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('حسناً', 'OK')))],
      ),
    );
  }

  Future<void> _toggle(Map e, VoidCallback reload) async {
    final active = e['active'] as bool;
    if (active && !await confirm(context, tr('إيقاف ${e['name']} وكل أفراد عائلته؟', 'Suspend ${e['name']} and their family?'))) {
      return;
    }
    if (!mounted) return;
    await attempt(context, () => Api.post('/api/admin/employees/${e['id']}/${active ? 'suspend' : 'activate'}'));
    reload();
  }

  void _go(int page) {
    _page = page;
    _list.currentState?.reload();
  }

  @override
  Widget build(BuildContext context) => DataPage<Map>(
    key: _list,
    title: tr('الموظفين والعائلات', 'Employees & families'),
    load: () async => await Api.get('/api/admin/employees?page=$_page&q=${Uri.encodeQueryComponent(_search.text)}') as Map,
    actions: (reload) => [
      SizedBox(
        width: 220,
        child: TextField(
          controller: _search,
          onSubmitted: (_) => _go(0),
          decoration: InputDecoration(hintText: tr('بحث', 'Search'), prefixIcon: const Icon(Icons.search)),
        ),
      ),
      OutlinedButton.icon(
        onPressed: () => _import(reload),
        icon: const Icon(Icons.upload_file),
        label: Text(tr('استيراد Excel/CSV', 'Import Excel/CSV')),
      ),
      FilledButton.icon(onPressed: () => _edit(reload), icon: const Icon(Icons.add), label: Text(tr('إضافة', 'Add'))),
    ],
    builder: (context, data, reload) => Column(
      children: [
        Expanded(
          child: tableCard(
            [
              tr('الاسم', 'Name'),
              tr('الهاتف', 'Phone'),
              tr('القسم', 'Department'),
              tr('العائلة', 'Family'),
              tr('الحالة', 'Status'),
              '',
            ],
            [
              for (final e in data['items'] as List)
                [
                  Text('${e['name']}'),
                  ltr('${e['phone']}'),
                  Text('${e['department'] ?? '—'}'),
                  TextButton(onPressed: () => _family(e), child: Text('${e['familyCount']}')),
                  e['active'] ? Pill(tr('نشط', 'Active'), green) : Pill(tr('موقوف', 'Suspended'), red),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(onPressed: () => _edit(reload, e), icon: const Icon(Icons.edit), tooltip: tr('تعديل', 'Edit')),
                      TextButton(
                        onPressed: () => _toggle(e, reload),
                        child: Text(e['active'] ? tr('إيقاف', 'Suspend') : tr('تفعيل', 'Activate')),
                      ),
                    ],
                  ),
                ],
            ],
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(onPressed: _page == 0 ? null : () => _go(_page - 1), child: Text(tr('السابق', 'Previous'))),
            Text('${tr('الإجمالي', 'Total')}: ${data['total']}'),
            TextButton(
              onPressed: (_page + 1) * 50 >= data['total'] ? null : () => _go(_page + 1),
              child: Text(tr('التالي', 'Next')),
            ),
          ],
        ),
      ],
    ),
  );
}
