-- Índices para acelerar el Panel inteligente (/api/dashboard).
-- Se puede ejecutar varias veces y en cualquier orden respecto a
-- modulo_alertas_busqueda_reportes.sql: cada índice se crea solo si todavía no existe.
-- Son índices adicionales: no modifican ni borran datos.

USE hospitalizacion_db;

DROP PROCEDURE IF EXISTS crear_indice_si_no_existe;
DELIMITER //
CREATE PROCEDURE crear_indice_si_no_existe(IN p_indice VARCHAR(64), IN p_columnas VARCHAR(255))
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.statistics
                 WHERE table_schema = DATABASE() AND table_name = 'hospitalizacion'
                   AND index_name = p_indice) THEN
    SET @sql_indice = CONCAT('CREATE INDEX ', p_indice, ' ON hospitalizacion (', p_columnas, ')');
    PREPARE stmt FROM @sql_indice; EXECUTE stmt; DEALLOCATE PREPARE stmt;
  END IF;
END //
DELIMITER ;

-- Filtro por año + agrupación por EPS y municipio (KPIs, filtros)
CALL crear_indice_si_no_existe('idx_hosp_anio_eps', 'anio, id_eps');
CALL crear_indice_si_no_existe('idx_hosp_anio_municipio', 'anio, id_municipio');

-- Ranking de diagnósticos (egreso e ingreso)
CALL crear_indice_si_no_existe('idx_hosp_dx_egreso', 'id_dx_egreso');
CALL crear_indice_si_no_existe('idx_hosp_dx_ingreso', 'id_dx_ingreso');

-- Vía de ingreso
CALL crear_indice_si_no_existe('idx_hosp_via', 'via_ingreso');

-- Serie mensual (año + fecha de ingreso)
CALL crear_indice_si_no_existe('idx_hosp_anio_fecha', 'anio, fecha_ingreso');

-- Índices de cobertura: permiten resolver el GROUP BY por año sin leer cada fila
-- (en la prueba, la vía de ingreso y los diagnósticos tardaban 7 s y 2,5 s por lectura aleatoria)
CALL crear_indice_si_no_existe('idx_hosp_anio_via', 'anio, via_ingreso');
-- Incluyen dias_estancia para que el promedio de estancia también salga solo del índice
CALL crear_indice_si_no_existe('idx_hosp_anio_dx_egreso', 'anio, id_dx_egreso, dias_estancia');
CALL crear_indice_si_no_existe('idx_hosp_anio_dx_ingreso', 'anio, id_dx_ingreso, dias_estancia');

-- Módulo de alertas: picos por diagnóstico y mes, y estancias prolongadas ordenadas por días
CALL crear_indice_si_no_existe('idx_hosp_dx_fecha', 'id_dx_egreso, fecha_ingreso');
CALL crear_indice_si_no_existe('idx_hosp_dias_estancia', 'dias_estancia');

-- Diagnósticos de "Todos los años" (sin filtro de año): cubren diagnóstico + estancia
CALL crear_indice_si_no_existe('idx_hosp_dx_egreso_estancia', 'id_dx_egreso, dias_estancia');
CALL crear_indice_si_no_existe('idx_hosp_dx_ingreso_estancia', 'id_dx_ingreso, dias_estancia');

DROP PROCEDURE crear_indice_si_no_existe;

ANALYZE TABLE hospitalizacion;
