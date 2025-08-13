-- Vistas de agregados P&L

CREATE OR REPLACE VIEW v_pl_monthly AS
SELECT
  c.name AS company_name,
  fp.year,
  fp.month,
  -- Ingresos netos = ventas - devoluciones
  COALESCE((
    SELECT SUM(jl.credit - jl.debit)
    FROM journal_entry je
    JOIN journal_line jl ON jl.entry_id = je.id
    JOIN account a ON a.id = jl.account_id
    WHERE je.period_id = fp.id AND a.code IN ('4000','4100')
  ), 0) AS net_revenue,
  -- COGS (debit)
  COALESCE((
    SELECT SUM(jl.debit - jl.credit)
    FROM journal_entry je
    JOIN journal_line jl ON jl.entry_id = je.id
    JOIN account a ON a.id = jl.account_id
    WHERE je.period_id = fp.id AND a.code IN ('5000')
  ), 0) AS cogs,
  -- OPEX (debit)
  COALESCE((
    SELECT SUM(jl.debit - jl.credit)
    FROM journal_entry je
    JOIN journal_line jl ON jl.entry_id = je.id
    JOIN account a ON a.id = jl.account_id
    WHERE je.period_id = fp.id AND a.code IN ('6000','6100','6200','6300')
  ), 0) AS opex,
  -- Gastos financieros (debit)
  COALESCE((
    SELECT SUM(jl.debit - jl.credit)
    FROM journal_entry je
    JOIN journal_line jl ON jl.entry_id = je.id
    JOIN account a ON a.id = jl.account_id
    WHERE je.period_id = fp.id AND a.code IN ('7000')
  ), 0) AS financial_expense
FROM fiscal_period fp
JOIN company c ON c.id = fp.company_id;

CREATE OR REPLACE VIEW v_pl_monthly_totals AS
SELECT
  company_name,
  year,
  month,
  net_revenue,
  cogs,
  (net_revenue - cogs) AS gross_margin,
  opex,
  (net_revenue - cogs - opex) AS operating_income,
  financial_expense,
  (net_revenue - cogs - opex - financial_expense) AS net_income
FROM v_pl_monthly;


