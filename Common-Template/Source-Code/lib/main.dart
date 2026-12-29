import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'services/checklist_service.dart';
import 'services/checklist_share_service.dart';
import 'services/checklist_template_service.dart';
import 'services/dashboard_service.dart';
import 'services/gear_category_service.dart';
import 'services/gear_library_service.dart';
import 'services/local_auth_service.dart';
import 'services/local_data_store.dart';
import 'services/trip_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final authService = LocalAuthService(prefs);
  final store = LocalDataStore(prefs, authService);
  final checklistService = LocalChecklistService(store);
  final tripService = LocalTripService(store);
  runApp(
    PackWiseApp(
      authService: authService,
      checklistService: checklistService,
      checklistShareService: const LocalChecklistShareService(),
      checklistTemplateService: LocalChecklistTemplateService(store),
      dashboardService: LocalDashboardService(
        tripService: tripService,
        checklistService: checklistService,
      ),
      gearCategoryService: LocalGearCategoryService(store),
      gearLibraryService: LocalGearLibraryService(store),
      tripService: tripService,
    ),
  );
}
