-- SCRIPT PARA AÑADIR COLUMNA DE DIFICULTAD
-- Ejecuta esto en el SQL Editor de Supabase.

ALTER TABLE cultivos ADD COLUMN IF NOT EXISTS dificultad TEXT;

-- ACTUALIZACIÓN DE EJEMPLO
UPDATE cultivos SET dificultad = 'Fácil' WHERE nombre ILIKE 'lechuga' OR nombre ILIKE 'acelga' OR nombre ILIKE 'rábano';
UPDATE cultivos SET dificultad = 'Media' WHERE nombre ILIKE 'tomate' OR nombre ILIKE 'pimiento' OR nombre ILIKE 'pepino';
UPDATE cultivos SET dificultad = 'Difícil' WHERE nombre ILIKE 'coliflor' OR nombre ILIKE 'alcachofa';

-- Verificar
SELECT nombre, dificultad FROM cultivos;
