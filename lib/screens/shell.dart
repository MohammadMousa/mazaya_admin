import 'dart:async';

import 'package:flutter/material.dart';

import '../api.dart';
import '../ui.dart';
import 'admins.dart';
import 'approvals.dart';
import 'employees.dart';
import 'merchants.dart';
import 'offers.dart';
import 'reports.dart';
import 'settings.dart';
import 'statistics.dart';
import 'tabs.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

int _selected = 0; // survives a language switch

class _ShellState extends State<Shell> {
  /// What is waiting for an admin, by page icon.
  Map<IconData, int> _waiting = {};
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) => _count());
    _count();
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _count() async {
    try {
      final c = await Api.get('/api/admin/counts') as Map;
      if (mounted) setState(() => _waiting = {Icons.task_alt: c['requests'], Icons.flag: c['reports']});
    } catch (_) {
      // the badges are not worth an error dialog; the pages report their own failures
    }
  }

  @override
  Widget build(BuildContext context) {
    void open(IconData icon, List<(IconData, String, Widget)> pages) =>
        setState(() => _selected = pages.indexWhere((p) => p.$1 == icon));
    late final List<(IconData, String, Widget)> pages;
    pages = [
      (
        Icons.space_dashboard,
        tr('لوحة المعلومات', 'Dashboard'),
        StatisticsScreen(onApprovals: () => open(Icons.task_alt, pages), onReports: () => open(Icons.flag, pages)),
      ),
      (Icons.task_alt, tr('الموافقات', 'Approvals'), const ApprovalsScreen()),
      (Icons.groups, tr('الموظفين والعائلات', 'Employees'), const EmployeesScreen()),
      (Icons.dashboard_customize, tr('التبويبات', 'Tabs'), const TabsScreen()),
      (Icons.storefront, tr('التجار', 'Merchants'), const MerchantsScreen()),
      (Icons.local_offer, tr('العروض', 'Offers'), const OffersScreen()),
      (Icons.flag, tr('البلاغات', 'Reports'), const ReportsScreen()),
      (Icons.settings, tr('الإعدادات', 'Settings'), const SettingsScreen()),
      (Icons.admin_panel_settings, tr('المستخدمون والسجل', 'Admins & audit'), const AdminsScreen()),
    ];
    final wide = MediaQuery.sizeOf(context).width >= 900;
    Widget menu(bool drawer) => Container(
      width: 240,
      color: navy,
      child: Material(
        color: Colors.transparent,
        child: ListView(
          padding: const EdgeInsets.all(10),
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'مزايا',
                style: TextStyle(color: sand, fontSize: 28, fontWeight: FontWeight.w700),
              ),
            ),
            for (final (i, p) in pages.indexed)
              ListTile(
                leading: Icon(p.$1),
                trailing: (_waiting[p.$1] ?? 0) > 0 ? Badge(label: Text('${_waiting[p.$1]}')) : null,
                title: Text(p.$2),
                selected: i == _selected,
                iconColor: Colors.white70,
                textColor: Colors.white70,
                selectedColor: navy,
                selectedTileColor: sand,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                onTap: () {
                  setState(() => _selected = i);
                  _count();
                  if (drawer) Navigator.pop(context);
                },
              ),
            const Divider(color: Colors.white24),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(isArabic ? 'English' : 'العربية'),
              iconColor: Colors.white70,
              textColor: Colors.white70,
              onTap: () => language.value = isArabic ? 'en' : 'ar',
            ),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text('${tr('خروج', 'Sign out')} · ${Api.username}'),
              iconColor: Colors.white70,
              textColor: Colors.white70,
              onTap: () async {
                try {
                  await Api.post('/api/admin/auth/logout');
                } catch (_) {}
                await Api.clear();
              },
            ),
          ],
        ),
      ),
    );
    return Scaffold(
      appBar: wide ? null : AppBar(title: Text(pages[_selected].$2)),
      drawer: wide ? null : Drawer(child: menu(true)),
      body: Row(
        children: [
          if (wide) menu(false),
          Expanded(
            child: KeyedSubtree(key: ValueKey(_selected), child: pages[_selected].$3),
          ),
        ],
      ),
    );
  }
}
