-- Añade soporte de calendario ampliado para cultivos.
-- Ejecutar en el SQL Editor de Supabase.

ALTER TABLE cultivos
ADD COLUMN IF NOT EXISTS meses_semillero INTEGER[];

ALTER TABLE cultivos
ADD COLUMN IF NOT EXISTS meses_cosecha INTEGER[];

-- Ejemplos de carga inicial (ajustar según criterio agronómico real).
-- "Plantar" ya usa la columna existente meses_siembra.
UPDATE cultivos
SET meses_semillero = ARRAY[1, 2],
    meses_cosecha = ARRAY[5, 6, 7]
WHERE nombre ILIKE 'tomate';

UPDATE cultivos
SET meses_semillero = ARRAY[2, 3],
    meses_cosecha = ARRAY[6, 7, 8]
WHERE nombre ILIKE 'pimiento';

UPDATE cultivos
SET meses_semillero = ARRAY[8, 9],
    meses_cosecha = ARRAY[12, 1, 2]
WHERE nombre ILIKE 'col' OR nombre ILIKE '%repollo%';

-- Verificación.
SELECT id, nombre, meses_semillero, meses_siembra, meses_cosecha
FROM cultivos
ORDER BY nombre;
