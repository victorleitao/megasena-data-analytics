-- Criação das camadas lógicas do Data Warehouse da Mega-Sena
CREATE SCHEMA IF NOT EXISTS raw;
CREATE SCHEMA IF NOT EXISTS analytics;

COMMENT ON SCHEMA raw IS 'Dados brutos ingeridos diretamente das fontes oficiais da Caixa.';
COMMENT ON SCHEMA analytics IS 'Tabelas modeladas, normalizadas e views prontas para consumo no Power BI.';