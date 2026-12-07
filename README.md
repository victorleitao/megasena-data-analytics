# Mega-Sena Data Analytics Pipeline

Pipeline de dados ponta a ponta (ETL + Data Warehouse + BI) para coleta, modelagem e análise histórica dos concursos da Mega-Sena a partir das fontes oficiais da Caixa Econômica Federal.

## Arquitetura e Stack
- **Orquestração e ETL:** n8n (Docker)
- **Data Warehouse:** PostgreSQL 16 (camadas `raw` e `analytics`)
- **Visualização:** Power BI Desktop
- **Infraestrutura:** Docker Compose

## Status do Projeto
- [x] **Fase 1:** Infraestrutura isolada em Docker Compose (PostgreSQL + n8n) e schemas iniciais
- [x] **Fase 2:** Modelagem dimensional/analítica em SQL (`raw` e `analytics`) e seed da `dim_dezenas`
- [x] **Fase 3:** ETL de carga histórica (Full Load) via planilha oficial da Caixa
- [x] **Fase 4:** ETL incremental agendado via API oficial da Caixa (com *watermark* e *catch-up*)
- [x] **Fase 5 — Camada Analítica (SQL Views) e Dashboard Power BI:** Views analíticas (*Gaps and Islands*), Modelagem Estrela (Kimball), medidas DAX, páginas *Visão Geral* e *Inteligência das Dezenas* (Full HD) e *tooltip* personalizada.
- [ ] **Fase 6 — Empacotamento de Portfólio:** Capturas de tela, diagrama de arquitetura, documentação final e publicação. *(em andamento)*

## Como executar localmente
1. Copie `.env.example` para `.env` e ajuste as credenciais e portas desejadas.
2. Suba o ambiente com `docker compose up -d`.
3. Execute os scripts em `sql/ddl/` em ordem numérica no banco configurado.