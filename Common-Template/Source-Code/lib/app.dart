import 'package:material_ui/material_ui.dart';

import 'screens/auth_gate.dart';
import 'services/checklist_service.dart';
import 'services/checklist_share_service.dart';
import 'services/checklist_template_service.dart';
import 'services/dashboard_service.dart';
import 'services/gear_category_service.dart';
import 'services/gear_library_service.dart';
import 'services/local_auth_service.dart';
import 'services/trip_service.dart';
import 'theme/app_theme.dart';

class PackWiseApp extends StatelessWidget {
  const PackWiseApp({
    super.key,
    required this.authService,
    required this.checklistService,
    required this.checklistShareService,
    required this.checklistTemplateService,
    required this.dashboardService,
    required this.gearCategoryService,
    required this.gearLibraryService,
    required this.tripService,
  });

  final LocalAuthService authService;
  final ChecklistService checklistService;
  final ChecklistShareService checklistShareService;
  final ChecklistTemplateService checklistTemplateService;
  final DashboardService dashboardService;
  final GearCategoryService gearCategoryService;
  final GearLibraryService gearLibraryService;
  final TripService tripService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PackWise',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.light,
      home: AuthGate(
        authService: authService,
        checklistService: checklistService,
        checklistShareService: checklistShareService,
        checklistTemplateService: checklistTemplateService,
        dashboardService: dashboardService,
        gearCategoryService: gearCategoryService,
        gearLibraryService: gearLibraryService,
        tripService: tripService,
      ),
    );
  }
}
