import 'ui.dart';

String categoryName(Map c) => '${c[isArabic ? 'nameAr' : 'nameEn']}';

String requestType(String t) => switch (t) {
  'EMPLOYEE_JOIN' => tr('انضمام موظف', 'Employee join'),
  'FAMILY_ADD' => tr('إضافة فرد فوق الحد', 'Extra family member'),
  'FAMILY_REMOVE' => tr('طلب استثنائي لإزالة فرد', 'Remove family member'),
  'PHONE_CHANGE' => tr('تغيير رقم هاتف', 'Phone change'),
  'MERCHANT_REGISTRATION' => tr('تسجيل تاجر', 'Merchant registration'),
  'NEW_OFFER' => tr('عرض جديد', 'New offer'),
  'OFFER_EDIT' => tr('تعديل عرض', 'Offer change'),
  _ => t,
};

String relationName(Object? r) => switch (r) {
  'HUSBAND' => tr('زوج', 'Husband'),
  'WIFE' => tr('زوجة', 'Wife'),
  'SON' => tr('ابن', 'Son'),
  'DAUGHTER' => tr('ابنة', 'Daughter'),
  'FATHER' => tr('أب', 'Father'),
  'MOTHER' => tr('أم', 'Mother'),
  'BROTHER' => tr('أخ', 'Brother'),
  'SISTER' => tr('أخت', 'Sister'),
  _ => '$r',
};

String removalReason(Object? r) => switch (r) {
  'DEATH' => tr('وفاة', 'Death'),
  'SEPARATION' => tr('انفصال', 'Separation'),
  'PHONE_CHANGE' => tr('تغيير رقم الهاتف', 'Phone change'),
  _ => tr('أخرى', 'Other'),
};

String discountText(Object? type, Object? value) {
  final v = value is num && value == value.roundToDouble() ? value.toInt() : value;
  return switch (type) {
    'PERCENT' => iso('$v%'),
    'AMOUNT' => '${tr('خصم', 'Off')} $v',
    'BOGO' => iso('1+1'),
    _ => tr('مجاني', 'Free'),
  };
}

Map<String, String> offerFields(Map o, Map<int, String> tabs) => {
  tr('العنوان', 'Title'): '${o['title']}',
  tr('الخصم', 'Discount'): discountText(o['discountType'], o['discountValue']),
  tr('الشروط', 'Terms'): '${o['terms']}',
  tr('من', 'From'): iso(o['startsOn']),
  tr('إلى', 'To'): iso(o['endsOn']),
  tr('التبويبات', 'Tabs'): (o['categoryIds'] as List).map((i) => tabs[i] ?? i).join('، '),
  tr('التصنيف الفرعي', 'Subcategory'): o['subcategoryId'] == null ? '—' : tabs[o['subcategoryId']] ?? '${o['subcategoryId']}',
  tr('مرات الاستخدام في اليوم', 'Uses per day'): '${o['perDay'] ?? tr('الافتراضي', 'Default')}',
};

String reportReason(Object? r) => switch (r) {
  'NOT_HONORED' => tr('المحل لم يلتزم بالعرض', 'Offer not honoured'),
  'DIFFERENT' => tr('العرض منتهي أو مختلف', 'Offer ended or different'),
  'BAD_TREATMENT' => tr('سوء تعامل', 'Bad treatment'),
  _ => tr('أخرى', 'Other'),
};
