-- ============================================================================
-- 01_create_views.sql
-- Camada analítica (Views) do Data Warehouse da Mega-Sena
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Frequência, participação, atraso e rankings das 60 dezenas
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW analytics.vw_resumo_dezenas AS
WITH contexto_geral AS (
    SELECT
        COUNT(*)      AS total_concursos,
        MAX(concurso) AS ultimo_concurso_geral
    FROM analytics.fato_concursos
),
contagem AS (
    SELECT
        d.dezena,
        d.dezena_formatada,
        d.paridade,
        d.metade,
        d.faixa,
        d.linha_volante,
        d.coluna_volante,
        COUNT(f.concurso) AS vezes_sorteada,
        MAX(f.concurso)   AS ultimo_concurso_sorteado
    FROM analytics.dim_dezenas d
    LEFT JOIN analytics.fato_dezenas_sorteadas f
        ON f.dezena = d.dezena
    GROUP BY
        d.dezena, d.dezena_formatada, d.paridade, d.metade,
        d.faixa, d.linha_volante, d.coluna_volante
)
SELECT
    c.dezena,
    c.dezena_formatada,
    c.paridade,
    c.metade,
    c.faixa,
    c.linha_volante,
    c.coluna_volante,
    c.vezes_sorteada,
    ROUND((c.vezes_sorteada::NUMERIC / NULLIF(g.total_concursos, 0)) * 100, 2) AS pct_presenca,
    c.ultimo_concurso_sorteado,
    (g.ultimo_concurso_geral - COALESCE(c.ultimo_concurso_sorteado, 0))        AS concursos_em_atraso,
    DENSE_RANK() OVER (ORDER BY c.vezes_sorteada DESC)                         AS rank_mais_sorteadas,
    DENSE_RANK() OVER (ORDER BY c.vezes_sorteada ASC)                          AS rank_menos_sorteadas
FROM contagem c
CROSS JOIN contexto_geral g;

COMMENT ON VIEW analytics.vw_resumo_dezenas IS
    'Estatísticas consolidadas das 60 dezenas: frequência, taxa de aparição, atraso atual e rankings.';

-- ----------------------------------------------------------------------------
-- 2. Ranking dos maiores prêmios da Sena (total distribuído vs. prêmio unitário)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW analytics.vw_maiores_premios AS
SELECT
    concurso,
    data_sorteio,
    EXTRACT(YEAR FROM data_sorteio)::INTEGER AS ano,
    concurso_especial,
    CASE
        WHEN concurso_especial THEN 'Mega da Virada'
        ELSE 'Regular'
    END AS tipo_concurso,
    ganhadores_sena,
    premio_sena_unitario,
    premio_sena_total,
    arrecadacao_total,
    cidades_uf_ganhadores,
    RANK() OVER (ORDER BY premio_sena_total DESC)    AS rank_premio_total,
    RANK() OVER (ORDER BY premio_sena_unitario DESC) AS rank_premio_unitario
FROM analytics.fato_concursos
WHERE ganhadores_sena > 0;

COMMENT ON VIEW analytics.vw_maiores_premios IS
    'Concursos com ganhadores na Sena ranqueados por bolo total distribuído e maior prêmio por aposta.';

-- ----------------------------------------------------------------------------
-- 3. Evolução anual de concursos, acumulação, premiação e arrecadação
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW analytics.vw_evolucao_anual AS
SELECT
    EXTRACT(YEAR FROM data_sorteio)::INTEGER AS ano,
    COUNT(*)                                 AS qtd_concursos,
    COUNT(*) FILTER (WHERE acumulado)        AS qtd_acumulados,
    ROUND(
        (COUNT(*) FILTER (WHERE acumulado)::NUMERIC / NULLIF(COUNT(*), 0)) * 100,
        2
    )                                        AS taxa_acumulacao_pct,
    SUM(ganhadores_sena)                     AS total_ganhadores_sena,
    SUM(premio_sena_total)                   AS total_premio_sena_pago,
    MAX(premio_sena_total)                   AS maior_premio_total_ano,
    SUM(arrecadacao_total)                   AS arrecadacao_anual
FROM analytics.fato_concursos
GROUP BY EXTRACT(YEAR FROM data_sorteio)::INTEGER
ORDER BY ano;

COMMENT ON VIEW analytics.vw_evolucao_anual IS
    'Série histórica anual consolidada de sorteios, taxa de acumulação, prêmios pagos e arrecadação.';

-- ----------------------------------------------------------------------------
-- 4. Maiores sequências consecutivas de acumulação (Padrão Gaps and Islands)
-- ----------------------------------------------------------------------------
CREATE OR REPLACE VIEW analytics.vw_sequencias_acumulo AS
WITH grupos AS (
    SELECT
        concurso,
        data_sorteio,
        acumulado,
        ROW_NUMBER() OVER (ORDER BY concurso)
        - ROW_NUMBER() OVER (PARTITION BY acumulado ORDER BY concurso) AS ilha_id
    FROM analytics.fato_concursos
)
SELECT
    MIN(concurso)     AS concurso_inicio,
    MAX(concurso)     AS concurso_fim,
    MIN(data_sorteio) AS data_inicio,
    MAX(data_sorteio) AS data_fim,
    COUNT(*)          AS concursos_consecutivos_acumulados
FROM grupos
WHERE acumulado = TRUE
GROUP BY ilha_id
ORDER BY concursos_consecutivos_acumulados DESC, concurso_fim DESC;

COMMENT ON VIEW analytics.vw_sequencias_acumulo IS
    'Identifica sequências ininterruptas de concursos acumulados usando o padrão SQL Gaps and Islands.';