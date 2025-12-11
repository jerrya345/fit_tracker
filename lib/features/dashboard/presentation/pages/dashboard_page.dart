import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../../activities/data/repositories/activity_repository_impl.dart';
import '../../../activities/domain/usecases/get_activities.dart';
import '../../../activities/domain/usecases/create_activity.dart';
import '../../../activities/domain/usecases/update_activity.dart';
import '../../../activities/domain/usecases/delete_activity.dart';
import '../../../activities/domain/usecases/get_activities_by_type.dart';
import '../../../activities/domain/usecases/get_daily_minutes.dart';
import '../../../activities/domain/usecases/get_current_streak.dart';
import '../../../activities/presentation/cubit/activity_cubit.dart';
import '../../../goals/data/repositories/goal_repository_impl.dart';
import '../../../goals/domain/usecases/create_weekly_goal.dart';
import '../../../goals/domain/usecases/get_current_weekly_goal.dart';
import '../../../goals/domain/usecases/calculate_weekly_progress.dart';
import '../../../goals/presentation/cubit/goal_cubit.dart';
import '../../../weather/data/repositories/weather_repository_impl.dart';
import '../../../weather/data/datasources/weather_remote_datasource.dart';
import '../../../weather/domain/usecases/get_current_weather.dart';
import '../../../weather/presentation/cubit/weather_cubit.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late ActivityCubit _activityCubit;
  late GoalCubit _goalCubit;
  late WeatherCubit _weatherCubit;

  @override
  void initState() {
    super.initState();
    final activityRepo = ActivityRepositoryImpl();
    final goalRepo = GoalRepositoryImpl();
    final weatherRepo = WeatherRepositoryImpl(
      remoteDataSource: WeatherRemoteDataSourceImpl(dio: Dio()),
    );

    _activityCubit = ActivityCubit(
      getActivities: GetActivities(activityRepo),
      createActivity: CreateActivity(activityRepo),
      updateActivity: UpdateActivity(activityRepo),
      deleteActivity: DeleteActivity(activityRepo),
      getActivitiesByType: GetActivitiesByType(activityRepo),
      getDailyMinutes: GetDailyMinutes(activityRepo),
      getCurrentStreak: GetCurrentStreak(activityRepo),
      activityRepository: activityRepo,
    );

    _goalCubit = GoalCubit(
      createWeeklyGoal: CreateWeeklyGoal(goalRepo),
      getCurrentWeeklyGoal: GetCurrentWeeklyGoal(goalRepo),
      calculateWeeklyProgress: CalculateWeeklyProgress(goalRepo),
      goalRepository: goalRepo,
    );

    _weatherCubit = WeatherCubit(
      getCurrentWeather: GetCurrentWeather(weatherRepo),
    );

    _loadData();
  }

  void _loadData() {
    _activityCubit.loadActivities();
    _goalCubit.loadCurrentGoal();
    // Obtener ubicación del usuario (por ahora usar coordenadas por defecto)
    _weatherCubit.getWeather(latitude: 40.7128, longitude: -74.0060);
  }

  @override
  void dispose() {
    _activityCubit.close();
    _goalCubit.close();
    _weatherCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _activityCubit),
        BlocProvider.value(value: _goalCubit),
        BlocProvider.value(value: _weatherCubit),
      ],
      child: WillPopScope(
        onWillPop: () async {
          // Prevenir que el usuario salga de la app desde el dashboard
          // Si quiere salir, debe usar el botón de logout en el perfil
          return false;
        },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6366F1).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(Icons.fitness_center, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              const Text(
                'FitTracker',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          automaticallyImplyLeading: false,
          actions: [
            Container(
              margin: const EdgeInsets.only(right: 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => context.go('/profile'),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFF1F5F9),
                          const Color(0xFFE2E8F0),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE2E8F0),
                        width: 1,
                      ),
                    ),
                    child: const Icon(
                      Icons.account_circle,
                      color: Color(0xFF6366F1),
                      size: 24,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: () async {
            _loadData();
          },
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                _buildWeatherCard(),
                const SizedBox(height: 20),
                _buildSummaryCards(),
                const SizedBox(height: 20),
                _buildWeeklyProgress(),
                const SizedBox(height: 20),
                _buildQuickActions(),
                const SizedBox(height: 80), // Espacio para el FAB
              ],
            ),
          ),
        ),
        floatingActionButton: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF6366F1).withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: FloatingActionButton.extended(
            onPressed: () => context.go('/activity/form'),
            backgroundColor: Colors.transparent,
            elevation: 0,
            icon: const Icon(Icons.add, color: Colors.white),
            label: const Text(
              'Agregar Actividad',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        ),
      ),
    );
  }

  Widget _buildWeatherCard() {
    return BlocBuilder<WeatherCubit, WeatherState>(
      builder: (context, state) {
        if (state is WeatherLoaded) {
          return Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF6366F1).withOpacity(0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.wb_sunny, size: 40, color: Colors.white),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${state.weather.temperature.toStringAsFixed(1)}°C',
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          state.weather.description,
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          state.weather.activityRecommendation,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withOpacity(0.9),
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        if (state is WeatherError) {
          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(Icons.cloud_off, size: 32, color: Color(0xFF94A3B8)),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Clima no disponible',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1E293B),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          state.message.contains('API') || state.message.contains('TU_WEATHER')
                              ? 'Configura tu API key de OpenWeatherMap'
                              : state.message,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          padding: const EdgeInsets.all(40.0),
          child: const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }

  Widget _buildSummaryCards() {
    return BlocBuilder<ActivityCubit, ActivityState>(
      builder: (context, state) {
        if (state is ActivityLoaded) {
          final now = DateTime.now();
          final weekStart = now.subtract(Duration(days: now.weekday - 1));
          final weekEnd = weekStart.add(const Duration(days: 6));

          final weekActivities = state.activities.where((a) {
            return a.activityDate.isAfter(weekStart) &&
                a.activityDate.isBefore(weekEnd.add(const Duration(days: 1)));
          }).toList();

          final totalMinutes = weekActivities.fold<int>(
            0,
            (sum, activity) => sum + activity.durationMinutes,
          );

          final avgDaily = weekActivities.isNotEmpty
              ? totalMinutes / weekActivities.length
              : 0.0;

          return Row(
            children: [
              Expanded(
                child: _buildSummaryCard(
                  'Minutos Semana',
                  totalMinutes.toString(),
                  Icons.timer,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSummaryCard(
                  'Promedio Diario',
                  avgDaily.toStringAsFixed(1),
                  Icons.trending_up,
                ),
              ),
            ],
          );
        }
        return const SizedBox();
      },
    );
  }

  Widget _buildSummaryCard(String title, String value, IconData icon) {
    final colors = icon == Icons.timer
        ? [const Color(0xFF10B981), const Color(0xFF059669)]
        : [const Color(0xFF3B82F6), const Color(0xFF2563EB)];
    
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors[0].withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 28, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                color: Colors.white.withOpacity(0.9),
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyProgress() {
    return BlocBuilder<GoalCubit, GoalState>(
      builder: (context, state) {
        if (state is GoalLoaded && state.currentGoal != null) {
          final goal = state.currentGoal!;
          final progress = goal.targetMinutes > 0
              ? (goal.actualMinutes / goal.targetMinutes).clamp(0.0, 1.0)
              : 0.0;

          return Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.flag, color: Colors.white, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Text(
                      'Meta Semanal',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 12,
                    backgroundColor: const Color(0xFFF1F5F9),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      progress >= 1.0 ? const Color(0xFF10B981) : const Color(0xFF6366F1),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${goal.actualMinutes}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF6366F1),
                      ),
                    ),
                    Text(
                      '/ ${goal.targetMinutes} minutos',
                      style: const TextStyle(
                        fontSize: 16,
                        color: Color(0xFF64748B),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                if (progress >= 1.0)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(Icons.celebration, color: const Color(0xFF10B981), size: 16),
                        const SizedBox(width: 4),
                        Text(
                          '¡Meta alcanzada!',
                          style: TextStyle(
                            fontSize: 12,
                            color: const Color(0xFF10B981),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        }
        return const SizedBox();
      },
    );
  }

  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Acciones Rápidas',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 16),
        // Primera fila con 2 botones grandes
        Row(
          children: [
            Expanded(
              child: _buildActionButton(
                'Calendario',
                Icons.calendar_month,
                () => context.go('/activities/calendar'),
                isLarge: true,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildActionButton(
                'Metas',
                Icons.flag_circle,
                () => context.go('/goals'),
                isLarge: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        // Segunda fila con 1 botón grande
        _buildActionButton(
          'Estadísticas',
          Icons.insights,
          () => context.go('/statistics'),
          isLarge: false,
        ),
      ],
    );
  }

  Widget _buildActionButton(String label, IconData icon, VoidCallback onTap, {bool isLarge = false}) {
    final colorMap = {
      'Calendario': [const Color(0xFF3B82F6), const Color(0xFF2563EB)],
      'Metas': [const Color(0xFFF59E0B), const Color(0xFFD97706)],
      'Estadísticas': [const Color(0xFF8B5CF6), const Color(0xFF7C3AED)],
    };
    final colors = colorMap[label] ?? [const Color(0xFF6366F1), const Color(0xFF4F46E5)];
    
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: colors[0].withOpacity(0.3),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: EdgeInsets.all(isLarge ? 24.0 : 20.0),
          child: isLarge
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(icon, size: 36, color: Colors.white),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                )
              : Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Icon(icon, size: 32, color: Colors.white),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      color: Colors.white.withOpacity(0.8),
                      size: 20,
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}


