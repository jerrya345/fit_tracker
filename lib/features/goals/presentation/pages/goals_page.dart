import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/utils/supabase_helper.dart';
import '../../data/repositories/goal_repository_impl.dart';
import '../../domain/entities/weekly_goal.dart';
import '../../domain/usecases/create_weekly_goal.dart';
import '../../domain/usecases/get_current_weekly_goal.dart';
import '../../domain/usecases/calculate_weekly_progress.dart';
import '../cubit/goal_cubit.dart';

class GoalsPage extends StatefulWidget {
  const GoalsPage({super.key});

  @override
  State<GoalsPage> createState() => _GoalsPageState();
}

class _GoalsPageState extends State<GoalsPage> {
  final _targetMinutesController = TextEditingController();
  Timer? _timer;
  int _currentElapsedSeconds = 0;

  @override
  void dispose() {
    _targetMinutesController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer(WeeklyGoal goal) {
    if (goal.status == GoalStatus.active && goal.startTime != null) {
      _currentElapsedSeconds = goal.elapsedMinutes * 60;
      
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (mounted) {
          setState(() {
            _currentElapsedSeconds++;
          });
        }
      });
    }
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  String _formatTime(int totalSeconds) {
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;
    return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final repository = GoalRepositoryImpl();
    return BlocProvider(
      create: (context) => GoalCubit(
        createWeeklyGoal: CreateWeeklyGoal(repository),
        getCurrentWeeklyGoal: GetCurrentWeeklyGoal(repository),
        calculateWeeklyProgress: CalculateWeeklyProgress(repository),
        goalRepository: repository,
      )..loadCurrentGoal(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Metas Semanales'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/dashboard');
              }
            },
          ),
        ),
        body: BlocListener<GoalCubit, GoalState>(
          listenWhen: (previous, current) {
            // Escuchar todos los cambios de estado para debugging
            print('🔄 Estado cambiado: ${previous.runtimeType} -> ${current.runtimeType}');
            return true;
          },
          listener: (context, state) {
            print('👂 BlocListener recibió estado: ${state.runtimeType}');
            
            if (state is GoalAchieved) {
              _showCelebrationAnimation(context);
            } else if (state is GoalError) {
              // Mostrar error siempre con más detalles
              print('🚨 Error en UI: ${state.message}');
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Error: ${state.message}'),
                  backgroundColor: Colors.red,
                  duration: const Duration(seconds: 8),
                  action: SnackBarAction(
                    label: 'Ver detalles',
                    textColor: Colors.white,
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Error'),
                          content: SingleChildScrollView(
                            child: Text(state.message),
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Cerrar'),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              );
            } else if (state is GoalLoaded) {
              if (state.currentGoal != null) {
                print('✅ Meta cargada en UI: ${state.currentGoal!.id}');
                // Solo mostrar mensaje de éxito si acabamos de crear (no al cargar inicialmente)
                // Esto lo detectamos viendo si el estado anterior era GoalLoading
              }
            }
          },
          child: BlocBuilder<GoalCubit, GoalState>(
            builder: (context, state) {
              if (state is GoalLoading) {
                return const Center(child: CircularProgressIndicator());
              }

              if (state is GoalError) {
                // Mostrar error pero permitir crear meta
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Card(
                        color: Colors.red.shade50,
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              const Icon(Icons.error, color: Colors.red, size: 48),
                              const SizedBox(height: 8),
                              Text(
                                'Error: ${state.message}',
                                style: const TextStyle(color: Colors.red),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Expanded(child: _buildGoalsView(context, null)),
                  ],
                );
              }

              if (state is GoalLoaded) {
                final goal = state.currentGoal;
                if (goal != null && goal.status == GoalStatus.active && goal.startTime != null) {
                  _startTimer(goal);
                } else {
                  _stopTimer();
                }
                
                return _buildGoalsView(context, goal);
              }

              if (state is GoalsListLoaded) {
                return _buildGoalsListView(context, state.goals);
              }

              // Estado inicial - mostrar formulario para crear meta
              return _buildGoalsView(context, null);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildGoalsView(BuildContext context, WeeklyGoal? currentGoal) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (currentGoal != null) ...[
            _buildCurrentGoalCard(context, currentGoal),
            const SizedBox(height: 16),
          ],
          ElevatedButton.icon(
            onPressed: () => _showCreateGoalDialog(context),
            icon: const Icon(Icons.add),
            label: const Text('Crear Nueva Meta'),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              context.read<GoalCubit>().loadAllGoals(includeArchived: false);
            },
            child: const Text('Ver Todas las Metas'),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentGoalCard(BuildContext context, WeeklyGoal goal) {
    final totalElapsedSeconds = goal.status == GoalStatus.active && goal.startTime != null
        ? _currentElapsedSeconds
        : goal.elapsedMinutes * 60;
    
    final progress = goal.targetMinutes > 0
        ? (totalElapsedSeconds / 60.0 / goal.targetMinutes).clamp(0.0, 1.0)
        : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Meta Actual',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'archive',
                      child: Row(
                        children: [
                          Icon(Icons.archive),
                          SizedBox(width: 8),
                          Text('Archivar'),
                        ],
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Eliminar', style: TextStyle(color: Colors.red)),
                        ],
                      ),
                    ),
                  ],
                  onSelected: (value) {
                    if (value == 'archive') {
                      context.read<GoalCubit>().archiveGoal(goal.id);
                    } else if (value == 'delete') {
                      _showDeleteConfirmation(context, goal.id);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Contador de tiempo
            Center(
              child: Column(
                children: [
                  Text(
                    _formatTime(totalElapsedSeconds),
                    style: const TextStyle(
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Objetivo: ${goal.targetMinutes} minutos',
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: progress,
              minHeight: 20,
            ),
            const SizedBox(height: 16),
            // Botones de control
            if (goal.status != GoalStatus.completed)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  if (goal.status == GoalStatus.active && goal.startTime != null)
                    ElevatedButton.icon(
                      onPressed: () => context.read<GoalCubit>().pauseGoal(goal.id),
                      icon: const Icon(Icons.pause),
                      label: const Text('Pausar'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
                    )
                  else if (goal.status == GoalStatus.paused || goal.status == GoalStatus.active)
                    ElevatedButton.icon(
                      onPressed: () => context.read<GoalCubit>().startGoal(goal.id),
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Iniciar'),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                    ),
                  ElevatedButton.icon(
                    onPressed: () => context.read<GoalCubit>().completeGoal(goal.id),
                    icon: const Icon(Icons.check),
                    label: const Text('Finalizar'),
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                  ),
                ],
              ),
            const SizedBox(height: 8),
            if (goal.status == GoalStatus.completed)
              const Chip(
                label: Text('¡Meta Completada!'),
                backgroundColor: Colors.green,
              )
            else if (goal.status == GoalStatus.paused)
              const Chip(
                label: Text('Pausada'),
                backgroundColor: Colors.orange,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildGoalsListView(BuildContext context, List<WeeklyGoal> goals) {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: goals.length,
      itemBuilder: (context, index) {
        final goal = goals[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            title: Text('Meta: ${goal.targetMinutes} minutos'),
            subtitle: Text(
              'Creada: ${DateFormat('dd/MM/yyyy').format(goal.createdAt)}\n'
              'Estado: ${_getStatusText(goal.status)}\n'
              'Tiempo: ${goal.elapsedMinutes} minutos',
            ),
            trailing: PopupMenuButton(
              itemBuilder: (context) => [
                if (!goal.archived)
                  const PopupMenuItem(
                    value: 'archive',
                    child: Row(
                      children: [
                        Icon(Icons.archive),
                        SizedBox(width: 8),
                        Text('Archivar'),
                      ],
                    ),
                  ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Eliminar', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
              onSelected: (value) {
                if (value == 'archive') {
                  context.read<GoalCubit>().archiveGoal(goal.id);
                } else if (value == 'delete') {
                  _showDeleteConfirmation(context, goal.id);
                }
              },
            ),
          ),
        );
      },
    );
  }

  String _getStatusText(GoalStatus status) {
    switch (status) {
      case GoalStatus.active:
        return 'Activa';
      case GoalStatus.paused:
        return 'Pausada';
      case GoalStatus.completed:
        return 'Completada';
    }
  }

  void _showCreateGoalDialog(BuildContext context) {
    // Obtener el cubit antes de abrir el diálogo para asegurar que tenemos el contexto correcto
    final cubit = context.read<GoalCubit>();
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Crear Nueva Meta'),
        content: TextField(
          controller: _targetMinutesController,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Minutos objetivo',
            hintText: 'Ej: 150',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _targetMinutesController.clear();
              Navigator.pop(dialogContext);
            },
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              final minutes = int.tryParse(_targetMinutesController.text);
              if (minutes == null || minutes <= 0) {
                ScaffoldMessenger.of(dialogContext).showSnackBar(
                  const SnackBar(
                    content: Text('Por favor ingresa un número válido de minutos'),
                    backgroundColor: Colors.orange,
                  ),
                );
                return;
              }
              
              print('🎯 Diálogo: Intentando crear meta con $minutes minutos');
              
              final now = DateTime.now();
              final weekStart = now.subtract(Duration(days: now.weekday - 1));
              
              print('📅 Diálogo: weekStart = $weekStart');
              print('👤 Diálogo: userId = ${SupabaseHelper.currentUser?.id}');
              
              _targetMinutesController.clear();
              Navigator.pop(dialogContext);
              
              // Crear la meta después de cerrar el diálogo
              print('🚀 Diálogo: Llamando a createGoal...');
              try {
                await cubit.createGoal(
                  weekStart: weekStart,
                  targetMinutes: minutes,
                );
                print('✅ Diálogo: createGoal completado');
              } catch (e) {
                print('❌ Diálogo: Excepción al crear meta: $e');
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 5),
                  ),
                );
              }
            },
            child: const Text('Crear'),
          ),
        ],
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, String goalId) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Eliminar Meta'),
        content: const Text('¿Estás seguro de que quieres eliminar esta meta?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              context.read<GoalCubit>().deleteGoal(goalId);
              Navigator.pop(context);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
  }

  void _showCelebrationAnimation(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Lottie.asset(
                'assets/animations/celebration.json',
                width: 200,
                height: 200,
                errorBuilder: (context, error, stackTrace) {
                  return const Icon(Icons.celebration, size: 100);
                },
              ),
              const Text(
                '¡Felicidades!',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const Text('Has cumplido tu meta semanal'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Continuar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


