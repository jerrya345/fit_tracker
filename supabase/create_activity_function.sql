-- Función SQL para crear actividades sin problemas de ON CONFLICT
-- Ejecuta este script en el SQL Editor de Supabase

-- Eliminar la función si existe (para recrearla limpiamente)
DROP FUNCTION IF EXISTS create_activity(UUID, TEXT, INTEGER, INTEGER, TIMESTAMP WITH TIME ZONE, DECIMAL, TEXT);

-- Crear la función
CREATE FUNCTION create_activity(
  p_user_id UUID,
  p_activity_type TEXT,
  p_duration_minutes INTEGER,
  p_calories_burned INTEGER,
  p_activity_date TIMESTAMP WITH TIME ZONE,
  p_distance_km DECIMAL DEFAULT NULL,
  p_notes TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result JSON;
  v_activity_id UUID;
BEGIN
  -- Verificar que el usuario esté autenticado
  IF auth.uid() IS NULL OR auth.uid() != p_user_id THEN
    RAISE EXCEPTION 'No autorizado';
  END IF;

  -- Insertar la actividad (sin ON CONFLICT)
  INSERT INTO activities (
    user_id,
    activity_type,
    duration_minutes,
    distance_km,
    calories_burned,
    activity_date,
    notes
  ) VALUES (
    p_user_id,
    p_activity_type,
    p_duration_minutes,
    p_distance_km,
    p_calories_burned,
    p_activity_date,
    p_notes
  )
  RETURNING id INTO v_activity_id;

  -- Construir el JSON de respuesta
  SELECT json_build_object(
    'id', id,
    'user_id', user_id,
    'activity_type', activity_type,
    'duration_minutes', duration_minutes,
    'distance_km', distance_km,
    'calories_burned', calories_burned,
    'activity_date', activity_date,
    'notes', notes,
    'created_at', created_at
  ) INTO v_result
  FROM activities
  WHERE id = v_activity_id;

  RETURN v_result;
END;
$$;

-- Dar permisos para que los usuarios autenticados puedan usar la función
GRANT EXECUTE ON FUNCTION create_activity(UUID, TEXT, INTEGER, INTEGER, TIMESTAMP WITH TIME ZONE, DECIMAL, TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION create_activity(UUID, TEXT, INTEGER, INTEGER, TIMESTAMP WITH TIME ZONE, DECIMAL, TEXT) TO anon;

-- Verificar que la función se creó correctamente
SELECT 
  routine_name,
  routine_type,
  data_type as return_type
FROM information_schema.routines
WHERE routine_schema = 'public'
  AND routine_name = 'create_activity';

