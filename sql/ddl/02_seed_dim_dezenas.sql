-- ============================================================================
-- 02_seed_dim_dezenas.sql
-- Popula a dimensão estática com os 60 números possíveis da Mega-Sena
-- ============================================================================

INSERT INTO analytics.dim_dezenas (
    dezena,
    dezena_formatada,
    paridade,
    metade,
    faixa,
    linha_volante,
    coluna_volante
)
SELECT
    n::SMALLINT AS dezena,
    LPAD(n::TEXT, 2, '0') AS dezena_formatada,
    CASE WHEN n % 2 = 0 THEN 'Par' ELSE 'Ímpar' END AS paridade,
    CASE WHEN n <= 30 THEN 'Baixa (01-30)' ELSE 'Alta (31-60)' END AS metade,
    LPAD((((n - 1) / 10) * 10 + 1)::TEXT, 2, '0')
        || '-' ||
    LPAD((((n - 1) / 10 + 1) * 10)::TEXT, 2, '0') AS faixa,
    CEIL(n / 10.0)::SMALLINT AS linha_volante,
    CASE WHEN n % 10 = 0 THEN 10 ELSE n % 10 END::SMALLINT AS coluna_volante
FROM generate_series(1, 60) AS n
ON CONFLICT (dezena) DO NOTHING;