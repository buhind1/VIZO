import 'package:material_ui/material_ui.dart';
import 'package:vizo_ui/vizo_ui.dart';

void main() => runApp(const VizoAdminApp());

/// Internal dashboard for the VIZO team. Arabic only for now.
///
/// Security model (from Phase 5): sign-in with an admin account, and every
/// sensitive action (verifying photographers, refunds, suspensions) goes
/// through a Supabase Edge Function that re-checks the admin role and writes
/// to the audit log. The service-role key never reaches the browser.
class VizoAdminApp extends StatelessWidget {
  const VizoAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VIZO Admin',
      debugShowCheckedModeBanner: false,
      theme: VizoTheme.light(),
      darkTheme: VizoTheme.dark(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: const AdminHomePage(),
    );
  }
}

class _Section {
  const _Section(this.label, this.icon);

  final String label;
  final IconData icon;
}

const _sections = [
  _Section('لوحة التحكم', Icons.dashboard_outlined),
  _Section('المصورون', Icons.photo_camera_outlined),
  _Section('الحجوزات', Icons.event_note_outlined),
  _Section('المدفوعات', Icons.payments_outlined),
  _Section('التقييمات', Icons.star_outline),
  _Section('الفئات', Icons.category_outlined),
  _Section('الإعدادات', Icons.settings_outlined),
];

class AdminHomePage extends StatefulWidget {
  const AdminHomePage({super.key});

  @override
  State<AdminHomePage> createState() => _AdminHomePageState();
}

class _AdminHomePageState extends State<AdminHomePage> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final section = _sections[_selected];
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            extended: MediaQuery.sizeOf(context).width >= 1000,
            selectedIndex: _selected,
            onDestinationSelected: (index) => setState(() => _selected = index),
            leading: const Padding(
              padding: EdgeInsetsDirectional.symmetric(
                vertical: VizoSpacing.md,
              ),
              child: Text(
                'VIZO',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            destinations: [
              for (final s in _sections)
                NavigationRailDestination(
                  icon: Icon(s.icon),
                  label: Text(s.label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(
            child: Scaffold(
              appBar: AppBar(title: Text(section.label)),
              body: VizoEmptyState(
                icon: section.icon,
                title: 'قيد الإنشاء',
                message: 'سيُبنى هذا القسم في مرحلة لوحة الإدارة.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
