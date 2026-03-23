-- SCRIPT PARA ACTUALIZAR IMÁGENES DE CULTIVOS
-- Ejecuta este script en el Editor SQL de tu Dashboard de Supabase.

UPDATE cultivos SET imagen_url = 'acelga.png' WHERE nombre ILIKE 'acelga';
UPDATE cultivos SET imagen_url = 'ajo.png' WHERE nombre ILIKE 'ajo';
UPDATE cultivos SET imagen_url = 'alcachofa.png' WHERE nombre ILIKE 'alcachofa';
UPDATE cultivos SET imagen_url = 'apio.png' WHERE nombre ILIKE 'apio';
UPDATE cultivos SET imagen_url = 'berenjena.png' WHERE nombre ILIKE 'berenjena';
UPDATE cultivos SET imagen_url = 'brocoli.png' WHERE nombre ILIKE 'brocoli' OR nombre ILIKE 'brócoli';
UPDATE cultivos SET imagen_url = 'calabacín.png' WHERE nombre ILIKE 'calabacin' OR nombre ILIKE 'calabacín';
UPDATE cultivos SET imagen_url = 'calabaza.png' WHERE nombre ILIKE 'calabaza';
UPDATE cultivos SET imagen_url = 'cebolla.png' WHERE nombre ILIKE 'cebolla';
UPDATE cultivos SET imagen_url = 'chili.png' WHERE nombre ILIKE 'chili' OR nombre ILIKE 'guindilla';
UPDATE cultivos
SET imagen_url = 'col.png'
WHERE nombre ILIKE 'col'
   OR nombre ILIKE 'repollo'
   OR nombre ILIKE '%col%repollo%'
   OR nombre ILIKE '%repollo%col%';
UPDATE cultivos SET imagen_url = 'coliflor.png' WHERE nombre ILIKE 'coliflor';
UPDATE cultivos SET imagen_url = 'espinaca.png' WHERE nombre ILIKE 'espinaca';
UPDATE cultivos SET imagen_url = 'lechuga.png' WHERE nombre ILIKE 'lechuga';
UPDATE cultivos SET imagen_url = 'maiz.png' WHERE nombre ILIKE 'maiz' OR nombre ILIKE 'maíz';
UPDATE cultivos SET imagen_url = 'nabo.png' WHERE nombre ILIKE 'nabo';
UPDATE cultivos SET imagen_url = 'patata.png' WHERE nombre ILIKE 'patata' OR nombre ILIKE 'papa';
UPDATE cultivos SET imagen_url = 'pepino.png' WHERE nombre ILIKE 'pepino';
UPDATE cultivos SET imagen_url = 'pimiento.png' WHERE nombre ILIKE 'pimiento';
UPDATE cultivos SET imagen_url = 'puerro.png' WHERE nombre ILIKE 'puerro';
UPDATE cultivos SET imagen_url = 'remolacha.png' WHERE nombre ILIKE 'remolacha';
UPDATE cultivos SET imagen_url = 'rábano.png' WHERE nombre ILIKE 'rabano' OR nombre ILIKE 'rábano';
UPDATE cultivos SET imagen_url = 'rúcula.png' WHERE nombre ILIKE 'rucula' OR nombre ILIKE 'rúcula';
UPDATE cultivos SET imagen_url = 'tomate.png' WHERE nombre ILIKE 'tomate';
UPDATE cultivos SET imagen_url = 'zanahoria.png' WHERE nombre ILIKE 'zanahoria';

-- Verificar cambios
SELECT id, nombre, imagen_url FROM cultivos;
