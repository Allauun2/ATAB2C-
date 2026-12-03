// API base URL. Production by default; `--dart-define=API_BASE=...` points a
// debug build somewhere else (the local CORS proxy used for web testing).
String? baseURL = const String.fromEnvironment(
  'API_BASE',
  defaultValue: 'https://api.atasomalia.com/',
);
