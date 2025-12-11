-- Script para verificar constraints y triggers en la tabla activities
-- Ejecuta esto en el SQL Editor de Supabase para diagnosticar el problema

-- Verificar todos los constraints en la tabla activities
SELECT 
  conname AS constraint_name,
  contype AS constraint_type,
  pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conrelid = 'activities'::regclass
ORDER BY conname;

-- Verificar si hay constraints únicos
SELECT 
  conname AS unique_constraint_name,
  pg_get_constraintdef(oid) AS constraint_definition
FROM pg_constraint
WHERE conrelid = 'activities'::regclass
  AND contype = 'u';

-- Verificar triggers en la tabla activities
SELECT 
  trigger_name,
  event_manipulation,
  action_statement,
  action_timing
FROM information_schema.triggers
WHERE event_object_table = 'activities';

-- Verificar índices únicos
SELECT 
  indexname,
  indexdef
FROM pg_indexes
WHERE tablename = 'activities'
  AND indexdef LIKE '%UNIQUE%';

