import 'package:material_ui/material_ui.dart';

import '../services/checklist_service.dart';
import '../services/checklist_share_service.dart';
import '../services/checklist_template_service.dart';
import '../services/dashboard_service.dart';
import '../services/gear_category_service.dart';
import '../services/gear_library_service.dart';
import '../services/local_auth_service.dart';
import '../services/trip_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({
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
    return StreamBuilder<bool>(
      stream: authService.authStateChanges,
      initialData: authService.isLoggedIn,
      builder: (context, snapshot) {
        final isLoggedIn = snapshot.data ?? false;
        if (isLoggedIn) {
          return HomeScreen(
            checklistService: checklistService,
            checklistShareService: checklistShareService,
            checklistTemplateService: checklistTemplateService,
            dashboardService: dashboardService,
            gearCategoryService: gearCategoryService,
            gearLibraryService: gearLibraryService,
            tripService: tripService,
            displayName: authService.currentDisplayName,
            email: authService.currentEmail,
            onSignOut: authService.signOut,
          );
        }

        return LoginScreen(authService: authService);
      },
    );
  }
}
