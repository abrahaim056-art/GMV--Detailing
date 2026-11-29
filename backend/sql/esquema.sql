-- =====================================================================
-- GMV Detailing Services - Esquema unificado (MySQL 8.0.16+) - versión 3
-- Reemplaza: esquema.sql, migracion_clientes.sql, migracion_servicios.sql
-- y la estructura que usaba datos_prueba_citas.sql
--
-- Pensado para crear la base DESDE CERO. Si ya tienes la base anterior
-- (con la tabla "usuarios"), descomenta la siguiente línea para recrearla
-- (BORRA todos los datos):
-- DROP DATABASE IF EXISTS gmv_detailing;
-- =====================================================================
CREATE DATABASE IF NOT EXISTS gmv_detailing
  CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE gmv_detailing;

-- ---------------------------------------------------------------------
-- ENCARGADOS: personal que entra al panel web.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS encargados (
  id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre          VARCHAR(100) NOT NULL,
  correo          VARCHAR(100) NOT NULL,
  contrasena_hash VARCHAR(255) NOT NULL,
  activo          BOOLEAN      NOT NULL DEFAULT TRUE,
  creado_en       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_encargados_correo (correo)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- CLIENTES: directorio de clientes.
-- Si contrasena_hash es NULL, el cliente no tiene cuenta en la app móvil
-- (lo registró el encargado por llamada, WhatsApp o en el local).
-- Para tener cuenta en la app se requiere correo y contraseña.
-- Al quitar un cliente se pone activo = FALSE en vez de borrarlo.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS clientes (
  id              INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre          VARCHAR(100) NOT NULL,
  telefono        VARCHAR(30)  NULL,
  correo          VARCHAR(100) NULL,
  contrasena_hash VARCHAR(255) NULL,
  activo          BOOLEAN      NOT NULL DEFAULT TRUE,
  creado_en       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_clientes_correo (correo),
  INDEX idx_clientes_telefono (telefono),
  CONSTRAINT chk_clientes_cuenta
    CHECK (contrasena_hash IS NULL OR correo IS NOT NULL)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- VEHÍCULOS: cada vehículo pertenece a un cliente.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS vehiculos (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  cliente_id  INT UNSIGNED NOT NULL,
  descripcion VARCHAR(100) NOT NULL,
  categoria   VARCHAR(30)  NOT NULL,
  activo      BOOLEAN      NOT NULL DEFAULT TRUE,
  INDEX idx_vehiculos_cliente (cliente_id),
  CONSTRAINT fk_vehiculos_cliente
    FOREIGN KEY (cliente_id) REFERENCES clientes(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- SERVICIOS: catálogo. "tipo" distingue paquetes de servicios sueltos
-- (extras). Al quitar un servicio se pone activo = FALSE para no perder
-- el historial de las citas.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS servicios (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  nombre      VARCHAR(100)  NOT NULL,
  descripcion VARCHAR(255)  NOT NULL DEFAULT '',
  precio      DECIMAL(10,2) NOT NULL,
  minutos     SMALLINT UNSIGNED NOT NULL,
  tipo        ENUM('paquete', 'extra') NOT NULL DEFAULT 'extra',
  activo      BOOLEAN       NOT NULL DEFAULT TRUE,
  UNIQUE KEY uq_servicios_nombre (nombre),
  INDEX idx_servicios_tipo_activo (tipo, activo),
  CONSTRAINT chk_servicios_precio  CHECK (precio >= 0),
  CONSTRAINT chk_servicios_minutos CHECK (minutos > 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- CITAS: agenda. Siempre ligada a un cliente y a un vehículo.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS citas (
  id                      INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  cliente_id              INT UNSIGNED NOT NULL,
  vehiculo_id             INT UNSIGNED NOT NULL,
  fecha                   DATE NOT NULL,
  hora                    TIME NOT NULL,
  estado                  ENUM('Agendado', 'Recibido', 'En proceso', 'Terminado', 'Entregado', 'No se presentó', 'Cancelado')
                          NOT NULL DEFAULT 'Agendado',
  creada_en               TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_citas_fecha_hora (fecha, hora),
  INDEX idx_citas_estado (estado),
  INDEX idx_citas_cliente (cliente_id),
  INDEX idx_citas_vehiculo (vehiculo_id),
  CONSTRAINT fk_citas_cliente
    FOREIGN KEY (cliente_id) REFERENCES clientes(id) ON DELETE RESTRICT,
  CONSTRAINT fk_citas_vehiculo
    FOREIGN KEY (vehiculo_id) REFERENCES vehiculos(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- CITA_SERVICIOS: servicios de cada cita con el precio de ese día.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS cita_servicios (
  cita_id         INT UNSIGNED  NOT NULL,
  servicio_id     INT UNSIGNED  NOT NULL,
  precio_aplicado DECIMAL(10,2) NOT NULL,
  PRIMARY KEY (cita_id, servicio_id),
  INDEX idx_cita_servicios_servicio (servicio_id),
  CONSTRAINT fk_cs_cita
    FOREIGN KEY (cita_id) REFERENCES citas(id) ON DELETE CASCADE,
  CONSTRAINT fk_cs_servicio
    FOREIGN KEY (servicio_id) REFERENCES servicios(id) ON DELETE RESTRICT,
  CONSTRAINT chk_cs_precio CHECK (precio_aplicado >= 0)
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- HISTORIAL_ESTADOS: cada cambio de estado de una cita.
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS historial_estados (
  id                INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  cita_id           INT UNSIGNED NOT NULL,
  estado            ENUM('Agendado', 'Recibido', 'En proceso', 'Terminado', 'Entregado', 'No se presentó', 'Cancelado') NOT NULL,
  cambiado_en       TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_historial_cita (cita_id, cambiado_en),
  CONSTRAINT fk_hist_cita
    FOREIGN KEY (cita_id) REFERENCES citas(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- NOTIFICACIONES: avisos para el cliente (confirmación, estado, fin).
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS notificaciones (
  id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  cliente_id INT UNSIGNED NOT NULL,
  cita_id    INT UNSIGNED NULL,
  mensaje    VARCHAR(255) NOT NULL,
  leida      BOOLEAN NOT NULL DEFAULT FALSE,
  creada_en  TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_notif_cliente (cliente_id, leida),
  CONSTRAINT fk_notif_cliente
    FOREIGN KEY (cliente_id) REFERENCES clientes(id) ON DELETE CASCADE,
  CONSTRAINT fk_notif_cita
    FOREIGN KEY (cita_id) REFERENCES citas(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ---------------------------------------------------------------------
-- VISTA: total cobrado y duración de cada cita.
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW v_citas_resumen AS
SELECT c.id,
       c.fecha,
       c.hora,
       c.estado,
       cl.id            AS cliente_id,
       cl.nombre        AS cliente,
       cl.telefono,
       v.descripcion    AS vehiculo,
       v.categoria,
       COALESCE(SUM(cs.precio_aplicado), 0) AS total,
       COALESCE(SUM(s.minutos), 0)          AS minutos_totales
FROM citas c
JOIN clientes cl ON cl.id = c.cliente_id
JOIN vehiculos v ON v.id = c.vehiculo_id
LEFT JOIN cita_servicios cs ON cs.cita_id = c.id
LEFT JOIN servicios s ON s.id = cs.servicio_id
GROUP BY c.id, c.fecha, c.hora, c.estado, cl.id, cl.nombre, cl.telefono,
         v.descripcion, v.categoria;

-- ---------------------------------------------------------------------
-- DATOS INICIALES: 3 paquetes y 5 servicios sueltos.
-- (Se pueden correr varias veces: el nombre es único.)
-- ---------------------------------------------------------------------
INSERT IGNORE INTO servicios (nombre, descripcion, precio, minutos, tipo) VALUES
  ('Servicio Básico',                'Lavado exterior, secado a mano y llantas',            120,  30, 'paquete'),
  ('Servicio Premium',               'Lavado completo, aspirado, vidrios y aromatizante',   220,  60, 'paquete'),
  ('Servicio Ejecutivo (Detallado)', 'Detallado interior, encerado y pulido de pintura',    800, 120, 'paquete'),
  ('Limpieza de motor',              '',                                                    150,  30, 'extra'),
  ('Aromatizante premium',           '',                                                     60,   5, 'extra'),
  ('Protección de llantas',          '',                                                     90,  15, 'extra'),
  ('Limpieza de vidrios',            '',                                                     60,  10, 'extra'),
  ('Aspirado interior',              '',                                                    100,  20, 'extra');

-- Pendiente para después: horario del negocio, días no laborables y bahías.

-- =====================================================================
-- DATOS DE PRUEBA (OPCIONAL)
-- Quita el comentario de este bloque para ver la agenda con datos de HOY.
-- Si lo corres dos veces se duplican las citas de ejemplo.
-- =====================================================================

-- Cliente 1: Premium + Limpieza de motor (Agendado)
INSERT INTO clientes (nombre, telefono, correo) VALUES ('Carlos Ramírez', '998 111 2233', 'carlos@correo.com');
SET @cliente = LAST_INSERT_ID();
INSERT INTO vehiculos (cliente_id, descripcion, categoria) VALUES (@cliente, 'Toyota Hilux 2019', 'Toyota');
SET @vehiculo = LAST_INSERT_ID();
INSERT INTO citas (cliente_id, vehiculo_id, fecha, hora, estado) VALUES (@cliente, @vehiculo, CURDATE(), '09:00:00', 'Agendado');
SET @cita = LAST_INSERT_ID();
INSERT INTO cita_servicios (cita_id, servicio_id, precio_aplicado)
  SELECT @cita, id, precio FROM servicios WHERE nombre IN ('Servicio Premium', 'Limpieza de motor');
INSERT INTO historial_estados (cita_id, estado) VALUES (@cita, 'Agendado');

-- Cliente 2: Ejecutivo (En proceso)
INSERT INTO clientes (nombre, telefono) VALUES ('Mariana López', '998 222 3344');
SET @cliente = LAST_INSERT_ID();
INSERT INTO vehiculos (cliente_id, descripcion, categoria) VALUES (@cliente, 'Honda CR-V 2022', 'Honda');
SET @vehiculo = LAST_INSERT_ID();
INSERT INTO citas (cliente_id, vehiculo_id, fecha, hora, estado) VALUES (@cliente, @vehiculo, CURDATE(), '10:00:00', 'En proceso');
SET @cita = LAST_INSERT_ID();
INSERT INTO cita_servicios (cita_id, servicio_id, precio_aplicado)
  SELECT @cita, id, precio FROM servicios WHERE nombre = 'Servicio Ejecutivo (Detallado)';
INSERT INTO historial_estados (cita_id, estado) VALUES (@cita, 'En proceso');

-- Cliente 3: Básico (Recibido)
INSERT INTO clientes (nombre, telefono, correo) VALUES ('Jorge Herrera', '998 333 4455', 'jorge@correo.com');
SET @cliente = LAST_INSERT_ID();
INSERT INTO vehiculos (cliente_id, descripcion, categoria) VALUES (@cliente, 'Ford Ranger 2020', 'Ford');
SET @vehiculo = LAST_INSERT_ID();
INSERT INTO citas (cliente_id, vehiculo_id, fecha, hora, estado) VALUES (@cliente, @vehiculo, CURDATE(), '11:00:00', 'Recibido');
SET @cita = LAST_INSERT_ID();
INSERT INTO cita_servicios (cita_id, servicio_id, precio_aplicado)
  SELECT @cita, id, precio FROM servicios WHERE nombre = 'Servicio Básico';
INSERT INTO historial_estados (cita_id, estado) VALUES (@cita, 'Recibido');

-- Cliente 4: solo servicios sueltos (Terminado)
INSERT INTO clientes (nombre, telefono, correo) VALUES ('Pedro Sánchez', '998 666 7788', 'pedro@correo.com');
SET @cliente = LAST_INSERT_ID();
INSERT INTO vehiculos (cliente_id, descripcion, categoria) VALUES (@cliente, 'Volkswagen Golf 2021', 'Volkswagen');
SET @vehiculo = LAST_INSERT_ID();
INSERT INTO citas (cliente_id, vehiculo_id, fecha, hora, estado) VALUES (@cliente, @vehiculo, CURDATE(), '16:00:00', 'Terminado');
SET @cita = LAST_INSERT_ID();
INSERT INTO cita_servicios (cita_id, servicio_id, precio_aplicado)
  SELECT @cita, id, precio FROM servicios WHERE nombre IN ('Aspirado interior', 'Limpieza de vidrios');
INSERT INTO historial_estados (cita_id, estado) VALUES (@cita, 'Terminado');

-- Comprobación: 4 citas con su total.
SELECT id, cliente, hora, estado, total FROM v_citas_resumen WHERE fecha = CURDATE() ORDER BY hora;

