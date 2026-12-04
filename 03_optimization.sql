-- 1. Índice compuesto para acelerar las Window Functions (Viaje Imposible y Card Testing)
-- Como ambas consultas filtran por status = 'approved', particionan por user_id y ordenan por tx_timestamp,
-- este índice parcial evita leer transacciones declinadas y entrega los datos ya ordenados por usuario y tiempo.
CREATE INDEX idx_tx_approved_user_time 
ON transactions (user_id, tx_timestamp) 
WHERE status = 'approved';

-- 2. Índice para acelerar el análisis de redes de dispositivos (Reto 3)
CREATE INDEX idx_tx_device_approved 
ON transactions (device_id, user_id) 
WHERE status = 'approved';

-- 3. Auditoría de plan de ejecución (Para demostrar que el índice funciona)
EXPLAIN ANALYZE
SELECT 
    device_id,
    COUNT(DISTINCT user_id) AS usuarios_vinculados
FROM transactions
WHERE status = 'approved'
GROUP BY device_id
HAVING COUNT(DISTINCT user_id) > 3;