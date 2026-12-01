-- ============================================================================
-- 01_create_tables.sql
-- Criação da estrutura física das camadas RAW e ANALYTICS (Mega-Sena DW)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. CAMADA RAW: Trilha de auditoria dos dados exatamente como chegam da fonte
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS raw.ingestao_concursos (
    concurso    INTEGER     NOT NULL,
    origem      VARCHAR(30) NOT NULL CHECK (origem IN ('xlsx_historico', 'api_caixa')),
    payload     JSONB       NOT NULL,
    ingested_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT pk_raw_ingestao PRIMARY KEY (concurso, origem)
);

COMMENT ON TABLE raw.ingestao_concursos IS
    'Armazena o payload bruto de cada concurso para rastreabilidade e reprocessamento.';

-- ----------------------------------------------------------------------------
-- 2. CAMADA ANALYTICS: Dimensão das 60 dezenas do volante
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS analytics.dim_dezenas (
    dezena           SMALLINT    PRIMARY KEY CHECK (dezena BETWEEN 1 AND 60),
    dezena_formatada CHAR(2)     NOT NULL UNIQUE,
    paridade         VARCHAR(5)  NOT NULL CHECK (paridade IN ('Par', 'Ímpar')),
    metade           VARCHAR(15) NOT NULL CHECK (metade IN ('Baixa (01-30)', 'Alta (31-60)')),
    faixa            CHAR(5)     NOT NULL,
    linha_volante    SMALLINT    NOT NULL CHECK (linha_volante BETWEEN 1 AND 6),
    coluna_volante   SMALLINT    NOT NULL CHECK (coluna_volante BETWEEN 1 AND 10)
);

COMMENT ON TABLE analytics.dim_dezenas IS
    'Dimensão estática dos 60 números possíveis da Mega-Sena com atributos estatísticos e espaciais.';

-- ----------------------------------------------------------------------------
-- 3. CAMADA ANALYTICS: Fato principal dos concursos
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS analytics.fato_concursos (
    concurso                  INTEGER        PRIMARY KEY CHECK (concurso > 0),
    data_sorteio              DATE           NOT NULL,
    acumulado                 BOOLEAN        NOT NULL DEFAULT FALSE,
    concurso_especial         BOOLEAN        NOT NULL DEFAULT FALSE,
    ganhadores_sena           INTEGER        NOT NULL DEFAULT 0 CHECK (ganhadores_sena >= 0),
    premio_sena_unitario      NUMERIC(15, 2) NOT NULL DEFAULT 0.00 CHECK (premio_sena_unitario >= 0),
    premio_sena_total         NUMERIC(15, 2) GENERATED ALWAYS AS (ganhadores_sena * premio_sena_unitario) STORED,
    ganhadores_quina          INTEGER        NOT NULL DEFAULT 0 CHECK (ganhadores_quina >= 0),
    premio_quina_unitario     NUMERIC(15, 2) NOT NULL DEFAULT 0.00 CHECK (premio_quina_unitario >= 0),
    ganhadores_quadra         INTEGER        NOT NULL DEFAULT 0 CHECK (ganhadores_quadra >= 0),
    premio_quadra_unitario    NUMERIC(15, 2) NOT NULL DEFAULT 0.00 CHECK (premio_quadra_unitario >= 0),
    arrecadacao_total         NUMERIC(15, 2), -- Pode ser NULL em concursos antigos da década de 90
    valor_acumulado_proximo   NUMERIC(15, 2) NOT NULL DEFAULT 0.00,
    valor_acumulado_virada    NUMERIC(15, 2) NOT NULL DEFAULT 0.00,
    estimativa_proximo_premio NUMERIC(15, 2) NOT NULL DEFAULT 0.00,
    cidades_uf_ganhadores     TEXT,
    observacao                TEXT,
    updated_at                TIMESTAMPTZ    NOT NULL DEFAULT NOW()
);

COMMENT ON TABLE analytics.fato_concursos IS
    'Tabela fato com 1 linha por concurso: datas, faixas de premiação, arrecadação e status de acumulação.';

-- Índice para acelerar filtros por data/ano no Power BI e consultas temporais
CREATE INDEX IF NOT EXISTS idx_fato_concursos_data
    ON analytics.fato_concursos (data_sorteio);

-- ----------------------------------------------------------------------------
-- 4. CAMADA ANALYTICS: Fato normalizada das dezenas sorteadas (6 linhas/sorteio)
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS analytics.fato_dezenas_sorteadas (
    concurso      INTEGER  NOT NULL REFERENCES analytics.fato_concursos(concurso) ON DELETE CASCADE,
    ordem_sorteio SMALLINT NOT NULL CHECK (ordem_sorteio BETWEEN 1 AND 6),
    dezena        SMALLINT NOT NULL REFERENCES analytics.dim_dezenas(dezena),
    CONSTRAINT pk_fato_dezenas PRIMARY KEY (concurso, dezena),
    CONSTRAINT uq_concurso_ordem UNIQUE (concurso, ordem_sorteio)
);

COMMENT ON TABLE analytics.fato_dezenas_sorteadas IS
    'Relação N:N entre concursos e dezenas (formato unpivoted). Cada concurso possui exatamente 6 registros.';

-- Índice para acelerar agregações de frequência e atraso por dezena
CREATE INDEX IF NOT EXISTS idx_fato_dezenas_dezena
    ON analytics.fato_dezenas_sorteadas (dezena);