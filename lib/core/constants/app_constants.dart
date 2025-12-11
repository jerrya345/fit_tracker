class AppConstants {
  // Supabase Configuration
  static const String supabaseUrl = 'https://xxcevaqbnhgncubooyns.supabase.co';
  static const String supabaseAnonKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inh4Y2V2YXFibmhnbmN1Ym9veW5zIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjIxOTE1MzgsImV4cCI6MjA3Nzc2NzUzOH0.nrtZKi11D0gsz_BxNjBeBeeXuke1ZyTaDt--prZ5zXI';
  static const String supabaseServiceRoleKey = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Inh4Y2V2YXFibmhnbmN1Ym9veW5zIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc2MjE5MTUzOCwiZXhwIjoyMDc3NzY3NTM4fQ.ckcuJYRuAbpxy9QxFGi1wX9eKVk5v3gG9immPI9pg_c';
  
  // Weather API Configuration
  // ⚠️ INSTRUCCIONES PARA CONFIGURAR LA API KEY:
  // 1. Ve a https://openweathermap.org/api y crea una cuenta (es gratis)
  // 2. Inicia sesión y ve a "API keys" en tu perfil
  // 3. Copia tu API key y reemplaza 'TU_WEATHER_API_KEY_AQUI' con tu clave
  // 4. El plan gratuito incluye 1,000 llamadas API por día
  // 
  // Ejemplo: static const String weatherApiKey = 'abc123def456ghi789';
  static const String weatherApiKey = 'e421a869282dd0e7986a8ab67d284e88';
  static const String weatherBaseUrl = 'https://api.openweathermap.org/data/2.5';
  static const Duration weatherCacheDuration = Duration(minutes: 10);
  
  // Activity Types
  static const List<String> activityTypes = [
    'Correr',
    'Caminar',
    'Ciclismo',
    'Natación',
    'Gimnasio',
    'Yoga',
  ];
  
  // Activity Levels
  static const List<String> activityLevels = [
    'sedentary',
    'light',
    'moderate',
    'active',
  ];
  
  // Validation Limits
  static const int minDurationMinutes = 1;
  static const int maxDurationMinutes = 480;
  static const double minDistanceKm = 0.0;
  static const double maxDistanceKm = 999.0;
  
  // Deep Linking
  static const String deepLinkScheme = 'fittracker';
  static const String deepLinkActivityPath = '/activity';
}
