-- SCRIPT PARA AÑADIR NUEVAS COLUMNAS DE DETALLE
-- Ejecuta esto en el SQL Editor de Supabase para habilitar los nuevos campos.

ALTER TABLE cultivos ADD COLUMN IF NOT EXISTS tipo TEXT;
ALTER TABLE cultivos ADD COLUMN IF NOT EXISTS riego TEXT;

-- EJEMPLO DE ACTUALIZACIÓN CON DATOS REALES
UPDATE cultivos SET tipo = 'Hortaliza de hoja', riego = 'Frecuente' WHERE nombre ILIKE 'lechuga';
UPDATE cultivos SET tipo = 'Hortaliza de fruto', riego = 'Moderado' WHERE nombre ILIKE 'tomate';
UPDATE cultivos SET tipo = 'Raíz', riego = 'Regular' WHERE nombre ILIKE 'zanahoria';
UPDATE cultivos SET tipo = 'Hortaliza de hoja', riego = 'Frecuente' WHERE nombre ILIKE 'acelga';

-- Para ver los cambios
SELECT nombre, tipo, riego FROM cultivos;
