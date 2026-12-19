import 'package:flutter/material.dart';

import '../api.dart';
import '../labels.dart';
import '../ui.dart';

const categoryIcons = <String, IconData>{
  'tag': Icons.sell,
  'health': Icons.medical_services,
  'car': Icons.directions_car,
  'food': Icons.restaurant,
  'shopping': Icons.shopping_bag,
  'beauty': Icons.spa,
  'sport': Icons.fitness_center,
  'education': Icons.school,
  'family': Icons.family_restroom,
  'home': Icons.chair,
  'store': Icons.storefront,
  'travel': Icons.flight,
  'season': Icons.celebration,
};

class TabsScreen extends StatelessWidget {
  const TabsScreen({super.key});

  Future<void> _edit(BuildContext context, VoidCallback reload, {Map? c, int? parentId}) async {
    final ar = TextEditingController(text: c?['nameAr']), en = TextEditingController(text: c?['nameEn']);
    var icon = c?['icon'] as String? ?? 'tag';
    var from = c?['startsOn'] == null ? null : DateTime.parse(c!['startsOn']);
    var to = c?['endsOn'] == null ? null : DateTime.parse(c!['endsOn']);
    var seasonal = from != null;
    final sub = parentId != null || c?['parentId'] != null;
    String? day(DateTime? d) => d?.toIso8601String().substring(0, 10);

    final saved = await formDialog(
      context,
      title: sub ? tr('تصنيف فرعي', 'Subcategory') : tr('تبويبة', 'Tab'),
      fields: (setState) => [
        field(ar, tr('الاسم بالعربية', 'Arabic name')),
        field(en, tr('الاسم بالإنجليزية', 'English name'), ltr: true),
        if (!sub)
          DropdownButtonFormField<String>(
            initialValue: categoryIcons.containsKey(icon) ? icon : 'tag',
            decoration: InputDecoration(labelText: tr('الأيقونة', 'Icon')),
            items: [for (final e in categoryIcons.entries) DropdownMenuItem(value: e.key, child: Icon(e.value))],
            onChanged: (v) => icon = v!,
          ),
        if (!sub)
          SwitchListTile(
            title: Text(tr('تبويبة موسمية', 'Seasonal tab')),
            value: seasonal,
            onChanged: (v) => setState(() => seasonal = v),
          ),
        if (seasonal)
          Wrap(
            spacing: 8,
            children: [
              for (final isStart in [true, false])
                Builder(
                  builder: (context) => OutlinedButton(
                    onPressed: () async {
                      final d = await showDatePicker(
                        context: context,
                        initialDate: (isStart ? from : to) ?? from ?? DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (d != null) setState(() => isStart ? from = d : to = d);
                    },
                    child: Text('${isStart ? tr('من', 'From') : tr('إلى', 'To')}: ${day(isStart ? from : to) ?? '—'}'),
                  ),
                ),
            ],
          ),
      ],
      save: () async {
        if (seasonal && (from == null || to == null)) {
          throw ApiError(400, 'INVALID_DATES', 'A seasonal tab needs both dates');
        }
        final body = {
          'parentId': parentId ?? c?['parentId'],
          'nameAr': ar.text,
          'nameEn': en.text,
          'icon': icon,
          'startsOn': seasonal ? day(from) : null,
          'endsOn': seasonal ? day(to) : null,
        };
        await (c == null ? Api.post('/api/admin/categories', body) : Api.put('/api/admin/categories/${c['id']}', body));
      },
    );
    if (saved) reload();
  }

  @override
  Widget build(BuildContext context) => DataPage<List>(
    title: tr('التبويبات', 'Tabs'),
    load: () async => await Api.get('/api/admin/categories') as List,
    actions: (reload) => [
      FilledButton.icon(
        onPressed: () => _edit(context, reload),
        icon: const Icon(Icons.add),
        label: Text(tr('تبويبة جديدة', 'New tab')),
      ),
    ],
    builder: (context, all, reload) {
      final tabs = all.where((c) => c['parentId'] == null).toList()
        ..sort((a, b) => (a['sortOrder'] as int).compareTo(b['sortOrder']));
      return ReorderableListView(
        buildDefaultDragHandles: false,
        // ignore: deprecated_member_use
        onReorder: (from, to) async {
          if (to > from) to--;
          final ids = [for (final t in tabs) t['id']];
          ids.insert(to, ids.removeAt(from));
          await attempt(context, () => Api.put('/api/admin/categories/order', {'ids': ids}));
          reload();
        },
        children: [
          for (final (i, c) in tabs.indexed)
            Card(
              key: ValueKey(c['id']),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    ReorderableDragStartListener(
                      index: i,
                      child: const Icon(Icons.drag_indicator, color: Colors.grey),
                    ),
                    const SizedBox(width: 10),
                    Icon(categoryIcons[c['icon']] ?? Icons.sell, color: gold),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(categoryName(c), style: const TextStyle(fontWeight: FontWeight.w700)),
                              _state(c['state']),
                              if (c['startsOn'] != null) ltr('${c['startsOn']} → ${c['endsOn']}'),
                              Text('${tr('العروض', 'Offers')}: ${c['offerCount']}'),
                            ],
                          ),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final s in all.where((s) => s['parentId'] == c['id']))
                                InputChip(
                                  label: Text(categoryName(s) + (s['hidden'] ? ' (${tr('مخفي', 'hidden')})' : '')),
                                  onPressed: () => _edit(context, reload, c: s),
                                  deleteIcon: Icon(s['hidden'] ? Icons.visibility : Icons.visibility_off, size: 16),
                                  deleteButtonTooltipMessage: s['hidden'] ? tr('إظهار', 'Show') : tr('إخفاء', 'Hide'),
                                  onDeleted: () => _toggle(context, s, reload),
                                ),
                              ActionChip(
                                avatar: const Icon(Icons.add, size: 16),
                                label: Text(tr('فرعي', 'Sub')),
                                onPressed: () => _edit(context, reload, parentId: c['id']),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => _edit(context, reload, c: c),
                      icon: const Icon(Icons.edit),
                      tooltip: tr('تعديل', 'Edit'),
                    ),
                    TextButton(
                      onPressed: () => _toggle(context, c, reload),
                      child: Text(c['hidden'] ? tr('إظهار', 'Show') : tr('إخفاء', 'Hide')),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );

  Future<void> _toggle(BuildContext context, Map c, VoidCallback reload) async {
    await attempt(context, () => Api.post('/api/admin/categories/${c['id']}/${c['hidden'] ? 'show' : 'hide'}'));
    reload();
  }

  Widget _state(String s) => switch (s) {
    'VISIBLE' => Pill(tr('ظاهرة', 'Visible'), green),
    'SCHEDULED' => Pill(tr('مجدولة', 'Scheduled'), amber),
    'ENDED' => Pill(tr('منتهية', 'Ended'), red),
    _ => Pill(tr('مخفية', 'Hidden'), Colors.grey),
  };
}
