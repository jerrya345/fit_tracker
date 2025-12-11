-- Script para agregar o actualizar el constraint de activity_type
-- Este constraint permite los valores en español que usa la aplicación

-- Primero, eliminar el constraint existente si existe
DO $$ 
BEGIN
  IF EXISTS (
    SELECT 1 FROM pg_constraint 
    WHERE conname = 'activities_activity_type_check'
  ) THEN
    ALTER TABLE activities 
    DROP CONSTRAINT activities_activity_type_check;
  END IF;
END $$;

-- Agregar el constraint con los valores correctos en español
ALTER TABLE activities 
ADD CONSTRAINT activities_activity_type_check 
CHECK (activity_type IN ('Correr', 'Caminar', 'Ciclismo', 'Natación', 'Gimnasio', 'Yoga'));

-- Verificar que el constraint se creó correctamente
SELECT 
  conname AS constraint_name,
  pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conname = 'activities_activity_type_check';

