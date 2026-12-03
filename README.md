Markdown
# 🛡️ Detección de Fraude y Riesgo Transaccional en PostgreSQL

## 📌 Contexto del Negocio
En el sector Fintech, las pérdidas por contracargos (*chargebacks*) y ataques automatizados erosionan directamente el margen operativo. Este proyecto implementa un motor de reglas analíticas en **PostgreSQL** para detectar tres tipologías críticas de fraude transaccional: **Viaje Imposible**, **Card Testing** y **Granjas de Dispositivos**.

## 🗂️ Arquitectura de Datos
El modelo relacional consta de tres entidades principales con integridad referencial (`PRIMARY KEY`, `FOREIGN KEY`) y restricciones de dominio (`CHECK`):
* `users`: Perfilamiento demográfico, límite de crédito y *risk score* inicial.
* `transactions`: Registro transaccional con huella de dispositivo (`device_id`), geolocalización por IP (`ip_country`) y estado de autorización.
* `chargebacks`: Confirmaciones bancarias de fraude vinculadas a transacciones aprobadas.

## 🔍 Metodología y Hallazgos Clave

### 1. Detección de Viaje Imposible (*Impossible Travel*)
* **Técnica SQL:** CTEs + `LAG()` particionado por usuario y cálculo de intervalos con `EXTRACT(EPOCH)`.
* **Hallazgo:** Se identificó al usuario **`USR_003`** realizando una compra aprobada en Brasil (`BR`) por **$400.00** apenas **45 minutos** después de operar en Estados Unidos (`US`), descartando falsos positivos de viajes legítimos realizados días después.

### 2. Velocidad Transaccional (*Card Testing*)
* **Técnica SQL:** Ventanas móviles (`ROWS BETWEEN UNBOUNDED PRECEDING AND 1 PRECEDING`) y `LAG(..., 2)`.
* **Hallazgo:** Se detectó al usuario **`USR_002`** ejecutando 3 micro-compras de validación (promedio de **$1.50**) seguidas de un cargo fraudulento de **$1,850.00** (un incremento de **1,233x**) en una ventana menor a 10 minutos.

### 3. Redes de Dispositivos (*Device Farming*)
* **Técnica SQL:** `LEFT JOIN`, conteo de entidades únicas (`COUNT(DISTINCT)`) y filtrado de grupos con `HAVING`.
* **Hallazgo:** El dispositivo **`DEV_Z9`** concentró operaciones de **4 cuentas distintas**, registrando una tasa de contracargos del **75.00%** (3 de 4 transacciones aprobadas resultaron en fraude confirmado).

## ⚡ Optimización de Consultas
Se diseñaron **índices parciales compuestos** (`WHERE status = 'approved'`) sobre `(user_id, tx_timestamp)` y `(device_id, user_id)` para eliminar el escaneo de transacciones declinadas y acelerar las operaciones de ventana en tablas de alto volumen.

## 🚀 Estructura del Repositorio
* `01_schema_and_data.sql`: Definición DDL de tablas, restricciones y carga de datos sintéticos.
* `02_fraud_queries.sql`: Consultas analíticas comentadas para cada regla de negocio.
* `03_optimization.sql`: Creación de índices parciales y análisis de ejecución (`EXPLAIN ANALYZE`).
