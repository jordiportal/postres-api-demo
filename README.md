# Demo Node.js + PostgreSQL P&L

API en Node.js con PostgreSQL que: (1) crea un esquema financiero con P&L y datos mock, (2) expone endpoints para obtener el esquema de la BD y ejecutar consultas SQL de solo lectura, (3) incluye OpenAPI + Swagger UI.

## Requisitos
- Docker Desktop (o Docker Engine + Docker Compose v2)

## Arranque local

1. Levantar servicios:

```bash
docker compose up -d --build
```

2. Verificar estado:

- API: `http://localhost:3000/health`
- Swagger UI: `http://localhost:3000/docs`
- Endpoint esquema: `GET http://localhost:3000/api/schema`
- Endpoint query (POST): `http://localhost:3000/api/query`

Ejemplo body para `/api/query`:

```json
{
  "sql": "SELECT company_name, year, month, net_income FROM v_pl_monthly_totals ORDER BY year, month",
  "params": []
}
```

## Estructura
- `docker-compose.yml`: orquesta Postgres y API.
- `db/init/*.sql`: scripts de inicialización (esquema, datos mock y vistas P&L).
- `src/server.js`: API Express.
- `openapi.yaml`: especificación OpenAPI 3.

## Variables de entorno
La API usa `DATABASE_URL`. En `docker-compose.yml` ya se pasa la conexión interna al servicio `db`.

## Despliegue remoto (Docker sobre SSH)

Requisitos en el servidor remoto:
- Docker Engine y Docker Compose v2 instalados
- Acceso SSH desde tu máquina

Usa el script de despliegue:

```bash
bash scripts/deploy-remote.sh usuario@servidor /opt/postgres-pl-demo
```

El script:
- Sincroniza este proyecto al directorio remoto indicado (vía `rsync`).
- Ejecuta `docker compose up -d --build` por SSH en el servidor. La primera vez, Postgres ejecutará `db/init/*.sql` para crear el esquema y sembrar datos mock.

## Notas
- El endpoint `/api/query` solo permite `SELECT` y bloquea operaciones DDL/DML peligrosas.
- Los datos mock se generan cada vez que se crea el volumen de datos de Postgres por primera vez.
