import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';

class MerchantsScreen extends StatelessWidget {
  const MerchantsScreen({super.key});

  Future<void> _details(BuildContext context, int id) async {
    Map? d;
    if (!await attempt(context, () async => d = await Api.get('/api/admin/merchants/$id')) || !context.mounted) return;
    final m = d!['merchant'] as Map;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${m['name']}'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (m['hasLogo'] && m['status'] == 'ACTIVE') Image.network('$apiBase/resource/logos/$id', height: 90),
                SelectableText('${tr('رقم الرخصة', 'License')}: ${m['licenseNo']}'),
                SelectableText('${tr('التواصل', 'Contact')}: ${m['contactPhone']}'),
                SelectableText('${tr('الموقع', 'Location')}: ${m['location']}'),
                const Divider(),
                Text(tr('الفروع', 'Branches'), style: const TextStyle(fontWeight: FontWeight.w700)),
                for (final b in d!['branches'] as List) Text('${b['name']} ${b['address'] ?? ''}'),
                const Divider(),
                Text(tr('موظفو المحل (كاشير)', 'Cashiers'), style: const TextStyle(fontWeight: FontWeight.w700)),
                for (final c in d!['cashiers'] as List) Text('${c['name']} · ${c['phone']}'),
              ],
            ),
          ),
        ),
        actions: [FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('حسناً', 'OK')))],
      ),
    );
  }

  Future<void> _pause(BuildContext context, Map m, VoidCallback reload) async {
    final paused = m['offersPaused'] as bool;
    if (!paused && !await confirm(context, tr('إيقاف عروض ${m['name']} مؤقتاً؟', 'Pause the offers of ${m['name']}?'))) return;
    if (!context.mounted) return;
    await attempt(context, () => Api.post('/api/admin/merchants/${m['id']}/${paused ? 'resume' : 'pause'}'));
    reload();
  }

  @override
  Widget build(BuildContext context) => DataPage<List>(
    title: tr('التجار', 'Merchants'),
    load: () async => await Api.get('/api/admin/merchants') as List,
    builder: (context, items, reload) => tableCard(
      [tr('المحل', 'Shop'), tr('المالك', 'Owner'), tr('الهاتف', 'Phone'), tr('الرخصة', 'License'), tr('الحالة', 'Status'), ''],
      [
        for (final m in items)
          [
            TextButton(onPressed: () => _details(context, m['id']), child: Text('${m['name']}')),
            Text('${m['owner']['name']}'),
            ltr('${m['owner']['phone']}'),
            ltr('${m['licenseNo']}'),
            switch (m['status']) {
              'ACTIVE' =>
                m['offersPaused'] ? Pill(tr('العروض موقوفة', 'Offers paused'), red) : Pill(tr('معتمد', 'Approved'), green),
              'PENDING' => Pill(tr('بانتظار الموافقة', 'Pending'), amber),
              _ => Pill(tr('مرفوض', 'Rejected'), red),
            },
            m['status'] == 'ACTIVE'
                ? TextButton(
                    onPressed: () => _pause(context, m, reload),
                    child: Text(m['offersPaused'] ? tr('استئناف العروض', 'Resume offers') : tr('إيقاف العروض', 'Pause offers')),
                  )
                : const SizedBox(),
          ],
      ],
    ),
  );
}
