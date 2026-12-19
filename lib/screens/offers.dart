import 'package:flutter/material.dart';

import '../api.dart';
import '../labels.dart';
import '../ui.dart';

class OffersScreen extends StatelessWidget {
  const OffersScreen({super.key});

  @override
  Widget build(BuildContext context) => DataPage<(List, Map<int, String>)>(
    title: tr('العروض', 'Offers'),
    load: () async {
      final r = await Future.wait([Api.get('/api/admin/offers'), Api.get('/api/admin/categories')]);
      return (r[0] as List, {for (final c in r[1] as List) c['id'] as int: categoryName(c)});
    },
    builder: (context, data, _) {
      final (offers, tabs) = data;
      return tableCard(
        [
          tr('المحل', 'Shop'),
          tr('العنوان', 'Title'),
          tr('الخصم', 'Discount'),
          tr('التبويبات', 'Tabs'),
          tr('ساري إلى', 'Ends'),
          tr('الحالة', 'Status'),
        ],
        [
          for (final o in offers)
            [
              Text('${o['merchantName']}'),
              Tooltip(message: '${o['terms']}', child: Text('${o['title']}')),
              ltr(discountText(o['discountType'], o['discountValue'])),
              Text((o['categoryIds'] as List).map((i) => tabs[i] ?? i).join('، ')),
              ltr('${o['endsOn']}'),
              Wrap(
                spacing: 4,
                children: [
                  switch (o['state']) {
                    'PUBLISHED' => Pill(tr('منشور', 'Published'), green),
                    'SCHEDULED' => Pill(tr('مجدول', 'Scheduled'), amber),
                    'PENDING' => Pill(tr('بانتظار الموافقة', 'Pending'), amber),
                    'PAUSED' => Pill(tr('موقوف مؤقتاً', 'Paused'), red),
                    'EXPIRED' => Pill(tr('منتهي', 'Expired'), Colors.grey),
                    _ => Pill(tr('مرفوض', 'Rejected'), red),
                  },
                  if (o['editPending']) Pill(tr('تعديل معلق', 'Change pending'), amber),
                ],
              ),
            ],
        ],
      );
    },
  );
}
