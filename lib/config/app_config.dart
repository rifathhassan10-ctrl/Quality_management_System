/// Application-wide configuration and authoritative QMS reference data
/// matching https://qualiflow-iota.vercel.app/.
class AppConfig {
  AppConfig._();

  /// Shared Express/MongoDB backend URL.
  /// Override at build/run time with:
  /// `--dart-define=API_BASE_URL=https://your-backend.example.com/api`
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://qualiflow-1cn0.onrender.com/api',
  );

  /// When true, falls back to local seeded data if the remote backend is
  /// unreachable (e.g., offline shop-floor testing or Render cold start).
  static const bool enableOfflineFallback = bool.fromEnvironment(
    'ENABLE_OFFLINE_FALLBACK',
    defaultValue: true,
  );

  static const Duration httpTimeout = Duration(seconds: 20);

  /// Google OAuth Web Client ID (also returned by `/api/auth/config`)
  /// used as `serverClientId` so Android issues ID tokens for the backend.
  static const String googleWebClientId = String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
    defaultValue:
        '354450970055-kgom7mlkanoqmsv5ddcrt8hv443gcp9m.apps.googleusercontent.com',
  );

  /// Android OAuth Client ID registered in Google Cloud Console (project 354450970055)
  /// for `com.example.quality_management_system`.
  static const String googleAndroidClientId =
      '354450970055-aoe5js3gqheem1kr54osp3d8o0louafu.apps.googleusercontent.com';

  /// Seeded primary Administration account (matches web specification).
  static const String seededAdminEmail = 'poovendranhari@gmail.com';
  static const String seededAdminPassword = r'123456';

  /// Task categories matching `/api/tasks` metadata.
  static const List<String> taskCategories = [
    'Inward Inspection',
    'Device Inspection',
    'Vendor-line Inspection',
  ];

  static const Map<String, List<String>> subCategoriesByCategory = {
    'Inward Inspection': [
      'Mechanical components Inward',
      'Electrical & Electronics components Inward',
      'Bought - out (Consumables)',
      'Sub - Assembly QC',
    ],
    'Device Inspection': [
      'Intermediate QC',
      'Final QC',
      'Final Visual Inspection',
    ],
    'Vendor-line Inspection': [
      'Vendor Visit Inspection',
      'CAPA Visit',
    ],
  };

  static const List<String> deviceStages = [
    'In-Process Assembly',
    'Final Functional QC',
    'Burn-In Test',
  ];

  static const List<String> priorityLevels = [
    'Low',
    'Medium',
    'High',
    'Critical',
  ];

  static const List<String> taskStatuses = [
    'To Do',
    'In Progress',
    'Review',
    'Complete',
  ];

  static const List<String> dispositions = [
    'Accepted',
    'Accepted with Deviation',
    'Rejected',
    'On Hold',
  ];

  /// 24 IIR inspection parameters from Qualiflow web spec.
  static const List<String> iirParameters = [
    'Outer Diameter (OD)',
    'Inner Diameter (ID)',
    'Length',
    'Width',
    'Height / Thickness',
    'Wall Thickness',
    'Hole Diameter',
    'Center-to-Center Distance',
    'Thread Pitch / Go-NoGo',
    'Chamfer / Radius',
    'Surface Finish (Ra)',
    'Concentricity / Runout',
    'Flatness / Straightness',
    'Perpendicularity',
    'Hardness',
    'Weight',
    'Coating / Plating Thickness',
    'Visual Finish / Burrs',
    'Marking / Labeling',
    'Continuity / Resistance',
    'Voltage / Current Output',
    'Insulation Resistance',
    'Solder Joint Quality',
    'Dimensional Fitment',
  ];

  /// 23 IIR inspection instruments from Qualiflow web spec.
  static const List<String> iirInstruments = [
    'Vernier Caliper',
    'Digital Vernier Caliper',
    'Outside Micrometer',
    'Inside Micrometer',
    'Depth Micrometer',
    'Height Gauge',
    'Dial Indicator / Plunger Dial',
    'Bore Gauge',
    'Pin Gauge / Plug Gauge',
    'Thread Ring / Plug Gauge',
    'Feeler Gauge',
    'Radius Gauge',
    'Bevel Protractor',
    'Surface Roughness Tester',
    'CMM (Coordinate Measuring Machine)',
    'Profile Projector',
    'Hardness Tester (Rockwell / Shore)',
    'Weighing Scale / Balance',
    'Torque Wrench',
    'Visual Inspection',
    'Multimeter',
    'LCR Meter',
    'Oscilloscope',
  ];

  /// 26 IIR Units of Measurement from Qualiflow web spec.
  static const List<String> iirUoms = [
    'mm',
    'µm',
    'cm',
    'm',
    'inch',
    'deg (°)',
    'HRC',
    'HRB',
    'HV',
    'Shore A',
    'Shore D',
    'Ra (µm)',
    'g',
    'kg',
    'N',
    'N·m',
    'bar',
    'psi',
    '°C',
    'Ω',
    'V',
    'A',
    'Hz',
    '%',
    'Nos',
    'Visual',
  ];
}
