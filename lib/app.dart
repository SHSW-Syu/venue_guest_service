import 'package:material_ui/material_ui.dart';

import 'package:venue_guest_service/data/repositories/venue_repository.dart';
import 'package:venue_guest_service/ui/core/theme/app_colors.dart';
import 'package:venue_guest_service/ui/core/widgets/ipad_device_frame.dart';
import 'package:venue_guest_service/ui/matrix/view_models/matrix_view_model.dart';
import 'package:venue_guest_service/ui/matrix/widgets/matrix_screen.dart';

class VenueApp extends StatefulWidget {
  final VenueRepository? repository;
  final MatrixViewModel? matrixViewModel;

  const VenueApp({super.key, this.repository, this.matrixViewModel});

  @override
  State<VenueApp> createState() => _VenueAppState();
}

class _VenueAppState extends State<VenueApp> {
  VenueRepository? _ownedRepository;
  MatrixViewModel? _ownedMatrixViewModel;

  VenueRepository get _effectiveRepository =>
      widget.repository ?? (_ownedRepository ??= VenueRepository());

  MatrixViewModel get _effectiveMatrixViewModel =>
      widget.matrixViewModel ??
      (_ownedMatrixViewModel ??= MatrixViewModel(
        repository: _effectiveRepository,
      ));

  static ThemeData _buildLightTheme() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.surfaceBg,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primaryDark,
        surface: AppColors.surfaceBg,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.cardBg,
        surfaceTintColor: AppColors.cardBg,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AppColors.primaryDark,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }

  @override
  void dispose() {
    _ownedMatrixViewModel?.dispose();
    _ownedRepository?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Venue Ops Center',
      debugShowCheckedModeBanner: false,
      theme: _buildLightTheme(),
      builder: (context, child) {
        return IPadDeviceFrame(child: child ?? const SizedBox.shrink());
      },
      home: MatrixScreen(
        repository: _effectiveRepository,
        viewModel: _effectiveMatrixViewModel,
      ),
    );
  }
}
