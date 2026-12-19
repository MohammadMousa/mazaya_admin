import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';

// country: (Arabic, English, phone code, currency, time zone)
const _countries = {
  'SA': ('السعودية', 'Saudi Arabia', '966', 'SAR', 'Asia/Riyadh'),
  'AE': ('الإمارات', 'United Arab Emirates', '971', 'AED', 'Asia/Dubai'),
  'KW': ('الكويت', 'Kuwait', '965', 'KWD', 'Asia/Kuwait'),
  'QA': ('قطر', 'Qatar', '974', 'QAR', 'Asia/Qatar'),
  'BH': ('البحرين', 'Bahrain', '973', 'BHD', 'Asia/Bahrain'),
  'OM': ('عُمان', 'Oman', '968', 'OMR', 'Asia/Muscat'),
  'JO': ('الأردن', 'Jordan', '962', 'JOD', 'Asia/Amman'),
  'EG': ('مصر', 'Egypt', '20', 'EGP', 'Africa/Cairo'),
};

/// key: (Arabic label, English label, Arabic help, English help)
const _numbers = {
  'FAMILY_DIRECT_LIMIT': (
    'أفراد العائلة المضافين مباشرة',
    'Added without approval',
    'ما زاد على هذا العدد ينتظر موافقة الإدارة',
    'Members beyond this number wait for an admin',
  ),
  'FAMILY_MAX': ('الحد الأقصى لأفراد العائلة', 'Maximum family members', 'لا يمكن تجاوزه', 'Nobody can go beyond it'),
  'OTP_TTL_SECONDS': ('صلاحية رمز التحقق (ثانية)', 'Code lifetime (seconds)', 'ينتهي الرمز بعدها', 'The code expires after this'),
  'OTP_MAX_ATTEMPTS': ('محاولات إدخال الرمز', 'Code attempts', 'لكل رمز مرسل', 'For each code sent'),
  'OTP_RESEND_SECONDS': (
    'الانتظار قبل إعادة الإرسال (ثانية)',
    'Resend wait (seconds)',
    'أقل مدة بين رمزين',
    'Shortest time between two codes',
  ),
  'OTP_MAX_PER_HOUR': ('رموز لكل رقم في الساعة', 'Codes per number per hour', 'للحد من إساءة الاستخدام', 'Limits abuse'),
  'QR_TTL_SECONDS': (
    'مدة تغيّر رمز البطاقة (ثانية)',
    'Card code rotation (seconds)',
    'يتجدد رمز QR كل هذه المدة',
    'The QR code is renewed this often',
  ),
  'QR_GRACE_SECONDS': (
    'مهلة إضافية للرمز (ثانية)',
    'Card code grace (seconds)',
    'يُقبل الرمز المنتهي خلالها',
    'An expired code is still accepted this long',
  ),
  'REDEEM_PER_DAY': (
    'استخدام العرض في اليوم',
    'Uses per offer per day',
    'لكل مستفيد، ما لم يحدد العرض غير ذلك',
    'Per person, unless the offer sets its own',
  ),
  'NEW_BADGE_THRESHOLD': (
    'إخفاء شارة «جديد» بعد (استخدام)',
    '"New" badge ends after (uses)',
    'عدد مرات استخدام العرض',
    'Number of times the offer was used',
  ),
  'ENDING_SOON_DAYS': (
    'إشعار «قرب الانتهاء» قبل (يوم)',
    '"Ending soon" notice (days ahead)',
    '0 لإيقاف الإشعار',
    '0 turns the notice off',
  ),
};

// section: (icon, Arabic, English, settings)
const _sections = [
  (Icons.family_restroom, 'العائلة', 'Family', ['FAMILY_DIRECT_LIMIT', 'FAMILY_MAX']),
  (
    Icons.sms_outlined,
    'رمز التحقق',
    'Sign-in codes',
    ['OTP_TTL_SECONDS', 'OTP_MAX_ATTEMPTS', 'OTP_RESEND_SECONDS', 'OTP_MAX_PER_HOUR'],
  ),
  (Icons.qr_code_2, 'البطاقة', 'Membership card', ['QR_TTL_SECONDS', 'QR_GRACE_SECONDS']),
  (Icons.local_offer_outlined, 'العروض', 'Offers', ['REDEEM_PER_DAY', 'NEW_BADGE_THRESHOLD', 'ENDING_SOON_DAYS']),
];

/// The setting's name for a reader, or the key itself when unknown.
String settingName(String key) {
  final n = _numbers[key];
  if (n != null) return tr(n.$1, n.$2);
  return switch (key) {
    'COUNTRY' => tr('الدولة', 'Country'),
    'PHONE_COUNTRY_CODE' => tr('مفتاح الهاتف', 'Phone code'),
    'CURRENCY' => tr('العملة', 'Currency'),
    'TIMEZONE' => tr('المنطقة الزمنية', 'Time zone'),
    _ => key,
  };
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => DataPage<Map>(
    title: tr('الإعدادات', 'Settings'),
    load: () async => await Api.get('/api/admin/settings') as Map,
    builder: (context, values, reload) =>
        _Form(key: ValueKey(values.toString()), values: values.cast<String, String>(), reload: reload),
  );
}

class _Form extends StatefulWidget {
  const _Form({super.key, required this.values, required this.reload});
  final Map<String, String> values;
  final VoidCallback reload;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late String _country = widget.values['COUNTRY']!;
  late final _text = {for (final k in _numbers.keys) k: TextEditingController(text: widget.values[k])};

  @override
  void dispose() {
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final c = _countries[_country];
    final changes = {
      for (final e in _text.entries) e.key: e.value.text.trim(),
      if (c != null && _country != widget.values['COUNTRY']) ...{
        'COUNTRY': _country,
        'PHONE_COUNTRY_CODE': c.$3,
        'CURRENCY': c.$4,
        'TIMEZONE': c.$5,
      },
    };
    if (await attempt(context, () => Api.put('/api/admin/settings', changes)) && mounted) {
      showDone(context, tr('تم الحفظ', 'Saved'));
      widget.reload();
    }
  }

  Widget _section(IconData icon, String title, List<Widget> fields) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: gold),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) {
              final width = box.maxWidth >= 460 ? (box.maxWidth - 12) / 2 : box.maxWidth;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [for (final f in fields) SizedBox(width: width, child: f)],
              );
            },
          ),
        ],
      ),
    ),
  );

  Widget _number(String key) {
    final n = _numbers[key]!;
    return TextField(
      controller: _text[key],
      textDirection: TextDirection.ltr,
      textAlign: isArabic ? TextAlign.right : TextAlign.left,
      decoration: InputDecoration(labelText: tr(n.$1, n.$2), helperText: tr(n.$3, n.$4), helperMaxLines: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _countries[_country];
    final cards = [
      _section(Icons.public, tr('الدولة والمنطقة', 'Country and region'), [
        DropdownButtonFormField<String>(
          initialValue: _countries.containsKey(_country) ? _country : null,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: tr('الدولة', 'Country'),
            helperText: tr('تحدد مفتاح الهاتف والعملة والوقت', 'Sets the phone code, currency and time'),
            helperMaxLines: 2,
          ),
          items: [for (final e in _countries.entries) DropdownMenuItem(value: e.key, child: Text(tr(e.value.$1, e.value.$2)))],
          onChanged: (v) => setState(() => _country = v!),
        ),
        if (c != null)
          InputDecorator(
            decoration: InputDecoration(labelText: tr('مفتاح الهاتف · العملة · المنطقة الزمنية', 'Phone · currency · time zone')),
            child: Text(iso('+${c.$3} · ${c.$4} · ${c.$5}')),
          ),
      ]),
      for (final s in _sections) _section(s.$1, tr(s.$2, s.$3), [for (final k in s.$4) _number(k)]),
    ];
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth < 800) {
                return ListView(
                  children: [for (final card in cards) Padding(padding: const EdgeInsets.only(bottom: 12), child: card)],
                );
              }
              // two columns: country, family and card beside sign-in codes and offers
              Widget column(List<int> picked) => Expanded(
                child: Column(
                  children: [for (final i in picked) Padding(padding: const EdgeInsets.only(bottom: 12), child: cards[i])],
                ),
              );
              return SingleChildScrollView(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    column([0, 1, 3]),
                    const SizedBox(width: 12),
                    column([2, 4]),
                  ],
                ),
              );
            },
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: FilledButton.icon(onPressed: _save, icon: const Icon(Icons.check), label: Text(tr('حفظ', 'Save'))),
        ),
      ],
    );
  }
}
