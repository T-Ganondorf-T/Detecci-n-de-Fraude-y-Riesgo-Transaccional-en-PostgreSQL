-- Limpieza inicial por si necesitas reiniciar el entorno
DROP TABLE IF EXISTS chargebacks;
DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS users;

-- 1. Tabla de Usuarios
CREATE TABLE users (
    user_id VARCHAR(10) PRIMARY KEY,
    signup_date TIMESTAMP NOT NULL,
    country CHAR(2) NOT NULL, -- Código ISO de 2 letras (ej. MX, US, CO)
    credit_limit DECIMAL(10, 2) NOT NULL,
    risk_score INT CHECK (risk_score BETWEEN 0 AND 100)
);

-- 2. Tabla de Transacciones
CREATE TABLE transactions (
    tx_id VARCHAR(12) PRIMARY KEY,
    user_id VARCHAR(10) NOT NULL,
    merchant_id VARCHAR(10) NOT NULL,
    amount DECIMAL(10, 2) NOT NULL,
    currency CHAR(3) DEFAULT 'USD',
    tx_timestamp TIMESTAMP NOT NULL,
    status VARCHAR(15) CHECK (status IN ('approved', 'declined', 'pending')),
    device_id VARCHAR(15) NOT NULL,
    ip_country CHAR(2) NOT NULL,
    FOREIGN KEY (user_id) REFERENCES users(user_id)
);

-- 3. Tabla de Contracargos (Fraude confirmado por el cliente/banco)
CREATE TABLE chargebacks (
    cb_id VARCHAR(12) PRIMARY KEY,
    tx_id VARCHAR(12) UNIQUE NOT NULL,
    reason_code VARCHAR(20) NOT NULL,
    cb_date TIMESTAMP NOT NULL,
    FOREIGN KEY (tx_id) REFERENCES transactions(tx_id)
);
-- Insertar Usuarios
INSERT INTO users (user_id, signup_date, country, credit_limit, risk_score) VALUES
('USR_001', '2026-01-15 10:00:00', 'MX', 5000.00, 15), -- Usuario normal
('USR_002', '2026-02-10 14:30:00', 'MX', 3000.00, 45), -- Víctima de Card Testing
('USR_003', '2026-03-05 09:15:00', 'US', 8000.00, 20), -- Víctima de Viaje Imposible
('USR_004', '2026-04-20 18:00:00', 'CO', 2000.00, 80), -- Cuenta mula (dispositivo compartido)
('USR_005', '2026-04-21 11:20:00', 'CO', 2500.00, 75), -- Cuenta mula (dispositivo compartido)
('USR_006', '2026-04-22 16:45:00', 'CO', 1500.00, 85), -- Cuenta mula (dispositivo compartido)
('USR_007', '2026-04-23 08:10:00', 'CO', 1800.00, 90); -- Cuenta mula (dispositivo compartido)

-- Insertar Transacciones
INSERT INTO transactions (tx_id, user_id, merchant_id, amount, currency, tx_timestamp, status, device_id, ip_country) VALUES
-- USR_001: Comportamiento legítimo espaciado en el tiempo
('TX_1001', 'USR_001', 'MER_10', 45.00, 'USD', '2026-05-01 12:00:00', 'approved', 'DEV_A1', 'MX'),
('TX_1002', 'USR_001', 'MER_12', 120.50, 'USD', '2026-05-03 19:30:00', 'approved', 'DEV_A1', 'MX'),
('TX_1003', 'USR_001', 'MER_15', 30.00, 'USD', '2026-05-10 08:15:00', 'declined', 'DEV_A1', 'MX'),

-- USR_002: Patrón de CARD TESTING (3 compras pequeñas + 1 enorme en menos de 10 minutos)
('TX_2001', 'USR_002', 'MER_99', 1.00, 'USD', '2026-05-05 03:01:00', 'approved', 'DEV_B2', 'MX'),
('TX_2002', 'USR_002', 'MER_99', 1.50, 'USD', '2026-05-05 03:03:00', 'approved', 'DEV_B2', 'MX'),
('TX_2003', 'USR_002', 'MER_99', 2.00, 'USD', '2026-05-05 03:05:00', 'approved', 'DEV_B2', 'MX'),
('TX_2004', 'USR_002', 'MER_50', 1850.00, 'USD', '2026-05-05 03:08:00', 'approved', 'DEV_B2', 'MX'), -- Golpe final (> 5x promedio)

-- USR_003: Patrón de VIAJE IMPOSIBLE (US a BR en 45 minutos)
('TX_3001', 'USR_003', 'MER_20', 250.00, 'USD', '2026-05-06 14:00:00', 'approved', 'DEV_C3', 'US'),
('TX_3002', 'USR_003', 'MER_20', 400.00, 'USD', '2026-05-06 14:45:00', 'approved', 'DEV_C4', 'BR'), -- Alerta
('TX_3003', 'USR_003', 'MER_20', 150.00, 'USD', '2026-05-08 10:00:00', 'approved', 'DEV_C3', 'US'), -- Viaje normal (2 días después)

-- USR_004 a USR_007: Granja de bots / Dispositivo compartido (DEV_Z9 usado por 4 usuarios)
('TX_4001', 'USR_004', 'MER_30', 500.00, 'USD', '2026-05-07 10:00:00', 'approved', 'DEV_Z9', 'CO'),
('TX_4002', 'USR_005', 'MER_30', 600.00, 'USD', '2026-05-07 10:05:00', 'approved', 'DEV_Z9', 'CO'),
('TX_4003', 'USR_006', 'MER_30', 450.00, 'USD', '2026-05-07 10:10:00', 'approved', 'DEV_Z9', 'CO'),
('TX_4004', 'USR_007', 'MER_30', 700.00, 'USD', '2026-05-07 10:15:00', 'approved', 'DEV_Z9', 'CO'),
('TX_4005', 'USR_004', 'MER_31', 100.00, 'USD', '2026-05-07 11:00:00', 'declined', 'DEV_Z9', 'CO');

-- Insertar Contracargos (Chargebacks)
INSERT INTO chargebacks (cb_id, tx_id, reason_code, cb_date) VALUES
('CB_01', 'TX_2004', 'FRAUD_CARD_NOT_PRESENT', '2026-05-12 09:00:00'),
('CB_02', 'TX_3002', 'FRAUD_ACCOUNT_TAKEOVER', '2026-05-14 11:30:00'),
('CB_03', 'TX_4001', 'FRAUD_COLLUSION', '2026-05-15 16:00:00'),
('CB_04', 'TX_4002', 'FRAUD_COLLUSION', '2026-05-15 16:05:00'),
('CB_05', 'TX_4004', 'FRAUD_COLLUSION', '2026-05-15 16:10:00');