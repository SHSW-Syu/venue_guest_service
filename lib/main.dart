import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/app.dart';
import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/data/services/local_db/sqlite_venue_service.dart';
import 'package:venue_guest_service/data/services/venue_data_source.dart';
import 'package:venue_guest_service/ui/matrix/view_models/matrix_view_model.dart';

const bool _useMockDataSource = bool.fromEnvironment(
  'USE_MOCK',
  defaultValue: false,
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final VenueDataSource dataSource = _useMockDataSource
      ? InMemoryVenueDataSource()
      : SqliteVenueService();

  final VenueRepository repository = VenueRepository(dataSource: dataSource);
  try {
    await repository.initialize();
  } catch (error, stackTrace) {
    debugPrint('SQLite initialization failed: $error\n$stackTrace');
  }

  final MatrixViewModel matrixViewModel = MatrixViewModel(
    repository: repository,
  );

  runApp(VenueApp(repository: repository, matrixViewModel: matrixViewModel));
}