import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/utils/supabase_helper.dart';
import '../../domain/entities/activity.dart';
import '../cubit/activity_cubit.dart';
import '../../data/repositories/activity_repository_impl.dart';
import '../../domain/usecases/get_activities.dart';
import '../../domain/usecases/create_activity.dart';
import '../../domain/usecases/update_activity.dart';
import '../../domain/usecases/delete_activity.dart';
import '../../domain/usecases/get_activities_by_type.dart';
import '../../domain/usecases/get_daily_minutes.dart';
import '../../domain/usecases/get_current_streak.dart';

class ActivityFormPage extends StatefulWidget {
  final String? activityId;

  const ActivityFormPage({super.key, this.activityId});

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _durationController = TextEditingController();
  final _distanceController = TextEditingController();
  final _caloriesController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedActivityType;
  DateTime _selectedDate = DateTime.now();
  TimeOfDay _selectedTime = TimeOfDay.now();
  bool _isEditing = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _isEditing = widget.activityId != null;
  }

  Future<void> _loadActivity(BuildContext context) async {
    if (widget.activityId == null) return;
    
    if (!mounted) return;
    if (!context.mounted) return;
    
    final cubit = context.read<ActivityCubit>();
    await cubit.loadActivities();
    
    // Esperar a que se carguen las actividades
    await Future.delayed(const Duration(milliseconds: 100));
    
    if (!mounted) return;
    
    final state = cubit.state;
    if (state is ActivityLoaded) {
      try {
        final activity = state.activities.firstWhere(
          (a) => a.id == widget.activityId,
        );
        
        // Validar que solo se puede editar actividades del día actual
        final today = DateTime.now();
        final activityDay = DateTime(
          activity.activityDate.year,
          activity.activityDate.month,
          activity.activityDate.day,
        );
        final todayDay = DateTime(today.year, today.month, today.day);
        
        if (!activityDay.isAtSameMomentAs(todayDay)) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Solo puedes editar actividades del día actual'),
              ),
            );
            context.pop();
          }
          return;
        }
        
        if (mounted) {
          setState(() {
            _selectedActivityType = activity.activityType;
            _durationController.text = activity.durationMinutes.toString();
            _distanceController.text = activity.distanceKm?.toString() ?? '';
            _caloriesController.text = activity.caloriesBurned.toString();
            _notesController.text = activity.notes ?? '';
            _selectedDate = DateTime(
              activity.activityDate.year,
              activity.activityDate.month,
              activity.activityDate.day,
            );
            _selectedTime = TimeOfDay.fromDateTime(activity.activityDate);
          });
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error al cargar actividad: $e')),
          );
        }
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _selectTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  void _saveActivity(BuildContext context) {
    if (_formKey.currentState!.validate()) {
      final userId = SupabaseHelper.currentUser?.id;
      if (userId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Error: No estás autenticado. Por favor inicia sesión.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final activityDate = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
        _selectedTime.hour,
        _selectedTime.minute,
      );

      // Validar que solo se puede editar actividades del día actual
      if (_isEditing) {
        final today = DateTime.now();
        final activityDay = DateTime(
          activityDate.year,
          activityDate.month,
          activityDate.day,
        );
        final todayDay = DateTime(today.year, today.month, today.day);
        
        if (!activityDay.isAtSameMomentAs(todayDay)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Solo puedes editar actividades del día actual'),
            ),
          );
          return;
        }
      }

      // Para nuevas actividades, no necesitamos pasar ID (Supabase lo genera)
      // Para editar, necesitamos el ID de la actividad existente
      final activity = Activity(
        id: widget.activityId ?? '', // Se ignorará al crear nueva actividad
        userId: userId,
        activityType: _selectedActivityType!,
        durationMinutes: int.parse(_durationController.text),
        distanceKm: _distanceController.text.isNotEmpty
            ? double.tryParse(_distanceController.text)
            : null,
        caloriesBurned: int.parse(_caloriesController.text),
        activityDate: activityDate,
        notes: _notesController.text.isNotEmpty ? _notesController.text : null,
        createdAt: DateTime.now(),
      );

      setState(() {
        _isSaving = true;
      });
      
      final cubit = context.read<ActivityCubit>();
      if (_isEditing) {
        cubit.editActivity(activity);
      } else {
        cubit.addActivity(activity);
      }
      // NO cerrar aquí - el listener se encargará de cerrar cuando se guarde exitosamente
    }
  }

  @override
  void dispose() {
    _durationController.dispose();
    _distanceController.dispose();
    _caloriesController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) {
        final repository = ActivityRepositoryImpl();
        return ActivityCubit(
          getActivities: GetActivities(repository),
          createActivity: CreateActivity(repository),
          updateActivity: UpdateActivity(repository),
          deleteActivity: DeleteActivity(repository),
          getActivitiesByType: GetActivitiesByType(repository),
          getDailyMinutes: GetDailyMinutes(repository),
          getCurrentStreak: GetCurrentStreak(repository),
          activityRepository: repository,
        );
      },
      child: Builder(
        builder: (context) {
          // Cargar actividad después de que el BlocProvider esté disponible
          if (_isEditing && widget.activityId != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && context.mounted) {
                _loadActivity(context);
              }
            });
          }
          
          return BlocListener<ActivityCubit, ActivityState>(
            listener: (context, state) {
              if (state is ActivityError) {
                if (_isSaving) {
                  _isSaving = false;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error: ${state.message}'),
                      backgroundColor: Colors.red,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              } else if (state is ActivityLoaded) {
                if (_isSaving) {
                  // Actividad guardada exitosamente
                  _isSaving = false;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(_isEditing ? 'Actividad actualizada exitosamente' : 'Actividad guardada exitosamente'),
                      backgroundColor: Colors.green,
                      duration: const Duration(seconds: 2),
                    ),
                  );
                  // Esperar un momento antes de cerrar para que el usuario vea el mensaje
                  Future.delayed(const Duration(milliseconds: 500), () {
                    if (mounted) {
                      context.pop();
                    }
                  });
                }
              }
            },
            child: Scaffold(
              appBar: AppBar(
                title: Text(_isEditing ? 'Editar Actividad' : 'Nueva Actividad'),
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
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedActivityType,
                        decoration: const InputDecoration(
                          labelText: 'Tipo de Actividad',
                          prefixIcon: Icon(Icons.fitness_center, color: Color(0xFF6366F1)),
                          border: OutlineInputBorder(),
                        ),
                        dropdownColor: Colors.white,
                        style: const TextStyle(color: Color(0xFF1E293B)),
                        items: AppConstants.activityTypes.map((type) {
                          return DropdownMenuItem(
                            value: type,
                            child: Text(type),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedActivityType = value;
                          });
                        },
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Selecciona un tipo de actividad';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _durationController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Duración (minutos)',
                          prefixIcon: Icon(Icons.timer, color: Color(0xFF6366F1)),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingresa la duración';
                          }
                          final minutes = int.tryParse(value);
                          if (minutes == null ||
                              minutes < AppConstants.minDurationMinutes ||
                              minutes > AppConstants.maxDurationMinutes) {
                            return 'Duración debe estar entre ${AppConstants.minDurationMinutes} y ${AppConstants.maxDurationMinutes} minutos';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _distanceController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Distancia (km) - Opcional',
                          prefixIcon: Icon(Icons.straighten, color: Color(0xFF6366F1)),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value != null && value.isNotEmpty) {
                            final distance = double.tryParse(value);
                            if (distance == null ||
                                distance < AppConstants.minDistanceKm ||
                                distance > AppConstants.maxDistanceKm) {
                              return 'Distancia debe estar entre ${AppConstants.minDistanceKm} y ${AppConstants.maxDistanceKm} km';
                            }
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _caloriesController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Calorías Quemadas',
                          prefixIcon: Icon(Icons.local_fire_department, color: Color(0xFFF59E0B)),
                          border: OutlineInputBorder(),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Ingresa las calorías quemadas';
                          }
                          final calories = int.tryParse(value);
                          if (calories == null || calories < 0) {
                            return 'Calorías debe ser un número positivo';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: _selectDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Fecha',
                            prefixIcon: Icon(Icons.calendar_today),
                            border: OutlineInputBorder(),
                          ),
                          child: Text(DateFormat('dd/MM/yyyy').format(_selectedDate)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      InkWell(
                        onTap: _selectTime,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Hora',
                            prefixIcon: Icon(Icons.access_time),
                            border: OutlineInputBorder(),
                          ),
                          child: Text(_selectedTime.format(context)),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Notas (Opcional)',
                          prefixIcon: Icon(Icons.note),
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 32),
                      Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
                          ),
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : () => _saveActivity(context),
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            disabledBackgroundColor: Colors.transparent,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.save, color: Colors.white),
                                    const SizedBox(width: 8),
                                    Text(
                                      _isEditing ? 'Actualizar' : 'Guardar',
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}


