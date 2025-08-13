'use strict';

const express = require('express');
const { Pool } = require('pg');
const fs = require('fs');
const yaml = require('js-yaml');
const swaggerUi = require('swagger-ui-express');
require('dotenv').config();

const app = express();
app.use(express.json({ limit: '1mb' }));

const port = process.env.PORT || 3000;
const databaseUrl = process.env.DATABASE_URL || 'postgres://app:app_password@localhost:5432/finance_db';

const pool = new Pool({ connectionString: databaseUrl, max: 10 });

let openapiDoc = null;
try {
  const doc = fs.readFileSync('./openapi.yaml', 'utf8');
  openapiDoc = yaml.load(doc);
} catch (err) {
  console.warn('No se pudo cargar openapi.yaml aún:', err.message);
}

// Endpoint 1: esquema completo de la BD
app.get('/api/schema', async (req, res) => {
  try {
    const client = await pool.connect();
    try {
      const tablesResult = await client.query(`
        SELECT table_schema, table_name
        FROM information_schema.tables
        WHERE table_schema NOT IN ('pg_catalog','information_schema')
        ORDER BY table_schema, table_name;
      `);

      const columnsResult = await client.query(`
        SELECT table_schema, table_name, column_name, data_type, is_nullable
        FROM information_schema.columns
        WHERE table_schema NOT IN ('pg_catalog','information_schema')
        ORDER BY table_schema, table_name, ordinal_position;
      `);

      const constraintsResult = await client.query(`
        SELECT
          tc.table_schema,
          tc.table_name,
          tc.constraint_name,
          tc.constraint_type,
          kcu.column_name,
          ccu.table_schema AS foreign_table_schema,
          ccu.table_name AS foreign_table_name,
          ccu.column_name AS foreign_column_name
        FROM information_schema.table_constraints AS tc
        LEFT JOIN information_schema.key_column_usage AS kcu
          ON tc.constraint_name = kcu.constraint_name
          AND tc.table_schema = kcu.table_schema
        LEFT JOIN information_schema.constraint_column_usage AS ccu
          ON ccu.constraint_name = tc.constraint_name
          AND ccu.table_schema = tc.table_schema
        WHERE tc.table_schema NOT IN ('pg_catalog','information_schema')
        ORDER BY tc.table_schema, tc.table_name, tc.constraint_name;
      `);

      res.json({
        tables: tablesResult.rows,
        columns: columnsResult.rows,
        constraints: constraintsResult.rows,
      });
    } finally {
      client.release();
    }
  } catch (err) {
    console.error(err);
    res.status(500).json({ error: 'Error obteniendo el esquema', detail: err.message });
  }
});

// Endpoint 2: consultas SQL solo lectura
app.post('/api/query', async (req, res) => {
  const { sql, params } = req.body || {};
  if (typeof sql !== 'string' || sql.trim().length === 0) {
    return res.status(400).json({ error: 'Parámetro sql requerido' });
  }

  const sqlLower = sql.trim().toLowerCase();
  const forbidden = ['insert', 'update', 'delete', 'drop', 'alter', 'truncate', 'create', 'grant', 'revoke'];
  if (!sqlLower.startsWith('select') || forbidden.some((kw) => sqlLower.includes(kw))) {
    return res.status(400).json({ error: 'Solo se permiten consultas SELECT de solo lectura' });
  }

  try {
    const result = await pool.query(sql, Array.isArray(params) ? params : []);
    res.json({ rows: result.rows, rowCount: result.rowCount, fields: result.fields.map(f => f.name) });
  } catch (err) {
    console.error(err);
    res.status(400).json({ error: 'Error en la consulta', detail: err.message });
  }
});

// OpenAPI + Swagger UI
if (openapiDoc) {
  app.use('/docs', swaggerUi.serve, swaggerUi.setup(openapiDoc));
}

app.get('/health', (req, res) => res.json({ status: 'ok' }));

app.listen(port, () => {
  console.log(`API escuchando en puerto ${port}`);
});


