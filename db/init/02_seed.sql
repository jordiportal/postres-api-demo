-- Datos mock para una compañía y P&L

INSERT INTO company (name) VALUES ('Ficticia S.A.') ON CONFLICT DO NOTHING;

-- Periodos 12 meses del año actual
DO $$
DECLARE
  y INT := EXTRACT(YEAR FROM CURRENT_DATE);
  m INT;
  cid INT := (SELECT id FROM company WHERE name = 'Ficticia S.A.');
BEGIN
  FOR m IN 1..12 LOOP
    INSERT INTO fiscal_period (company_id, year, month, start_date, end_date, is_closed)
    VALUES (
      cid,
      y,
      m,
      make_date(y, m, 1),
      (make_date(y, m, 1) + INTERVAL '1 month - 1 day')::date,
      false
    ) ON CONFLICT DO NOTHING;
  END LOOP;
END $$;

-- Plan de cuentas mínimo para P&L
WITH cid AS (SELECT id AS company_id FROM company WHERE name = 'Ficticia S.A.')
INSERT INTO account (company_id, code, name, type, parent_code)
SELECT company_id, '4000', 'Ventas', 'REVENUE', NULL FROM cid UNION ALL
SELECT company_id, '4100', 'Devoluciones', 'REVENUE', '4000' FROM cid UNION ALL
SELECT company_id, '5000', 'Coste de Ventas', 'EXPENSE', NULL FROM cid UNION ALL
SELECT company_id, '6000', 'Gastos Operativos', 'EXPENSE', NULL FROM cid UNION ALL
SELECT company_id, '6100', 'Gastos de Personal', 'EXPENSE', '6000' FROM cid UNION ALL
SELECT company_id, '6200', 'Marketing', 'EXPENSE', '6000' FROM cid UNION ALL
SELECT company_id, '6300', 'Tecnología', 'EXPENSE', '6000' FROM cid UNION ALL
SELECT company_id, '7000', 'Gastos Financieros', 'EXPENSE', NULL FROM cid ON CONFLICT DO NOTHING;

-- Generación de asientos mock por mes
DO $$
DECLARE
  cid INT := (SELECT id FROM company WHERE name = 'Ficticia S.A.');
  y INT := EXTRACT(YEAR FROM CURRENT_DATE);
  p RECORD;
  acc_sales INT := (SELECT id FROM account WHERE company_id = cid AND code='4000');
  acc_returns INT := (SELECT id FROM account WHERE company_id = cid AND code='4100');
  acc_cogs INT := (SELECT id FROM account WHERE company_id = cid AND code='5000');
  acc_opex INT := (SELECT id FROM account WHERE company_id = cid AND code='6000');
  acc_staff INT := (SELECT id FROM account WHERE company_id = cid AND code='6100');
  acc_mkt INT := (SELECT id FROM account WHERE company_id = cid AND code='6200');
  acc_tech INT := (SELECT id FROM account WHERE company_id = cid AND code='6300');
  acc_fin INT := (SELECT id FROM account WHERE company_id = cid AND code='7000');
  d DATE;
  sales NUMERIC(14,2);
  returns NUMERIC(14,2);
  cogs NUMERIC(14,2);
  staff NUMERIC(14,2);
  mkt NUMERIC(14,2);
  tech NUMERIC(14,2);
  fin NUMERIC(14,2);
  je_id INT;
BEGIN
  FOR p IN SELECT * FROM fiscal_period WHERE company_id = cid AND year = y ORDER BY month LOOP
    d := p.start_date + INTERVAL '15 days';
    -- Generar valores semi-aleatorios
    sales := round((80000 + random()*40000)::numeric, 2);
    returns := round((sales * (0.01 + random()*0.02))::numeric, 2);
    cogs := round((sales * (0.35 + random()*0.1))::numeric, 2);
    staff := round((30000 + random()*5000)::numeric, 2);
    mkt := round((8000 + random()*4000)::numeric, 2);
    tech := round((6000 + random()*3000)::numeric, 2);
    fin := round((1000 + random()*1000)::numeric, 2);

    INSERT INTO journal_entry (company_id, period_id, entry_date, reference, description)
    VALUES (cid, p.id, d, concat('VENTAS-', p.month), 'Ventas netas del mes')
    RETURNING id INTO je_id;
    -- Ventas (crédito) vs devoluciones (débito)
    INSERT INTO journal_line (entry_id, account_id, debit, credit) VALUES
      (je_id, acc_returns, returns, 0),
      (je_id, acc_sales, 0, sales);

    INSERT INTO journal_entry (company_id, period_id, entry_date, reference, description)
    VALUES (cid, p.id, d, concat('COGS-', p.month), 'Coste de ventas del mes')
    RETURNING id INTO je_id;
    INSERT INTO journal_line (entry_id, account_id, debit, credit) VALUES
      (je_id, acc_cogs, cogs, 0);

    INSERT INTO journal_entry (company_id, period_id, entry_date, reference, description)
    VALUES (cid, p.id, d, concat('OPEX-', p.month), 'Gastos operativos')
    RETURNING id INTO je_id;
    INSERT INTO journal_line (entry_id, account_id, debit, credit) VALUES
      (je_id, acc_staff, staff, 0),
      (je_id, acc_mkt, mkt, 0),
      (je_id, acc_tech, tech, 0);

    INSERT INTO journal_entry (company_id, period_id, entry_date, reference, description)
    VALUES (cid, p.id, d, concat('FIN-', p.month), 'Gastos financieros')
    RETURNING id INTO je_id;
    INSERT INTO journal_line (entry_id, account_id, debit, credit) VALUES
      (je_id, acc_fin, fin, 0);
  END LOOP;
END $$;


