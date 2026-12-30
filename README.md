# Mega-Sena Data Analytics Pipeline

![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-336791?style=for-the-badge&logo=postgresql&logoColor=white)
![n8n](https://img.shields.io/badge/n8n-ETL_Automation-EA4B71?style=for-the-badge&logo=n8n&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-Star_Schema_%26_DAX-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![Python](https://img.shields.io/badge/Python-Pandas_%7C_SciPy-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?style=for-the-badge&logo=docker&logoColor=white)

Pipeline de dados ponta a ponta (**ETL + Data Warehouse + Business Intelligence**) para coleta, auditoria, modelagem dimensional e análise histórica de todos os concursos da Mega-Sena (1996–2026) a partir das fontes oficiais da Caixa Econômica Federal.

---

## Arquitetura do Pipeline

```mermaid
flowchart LR
    subgraph Fontes["Fontes Oficiais (Caixa)"]
        XLSX["Planilha Histórica<br/>(.xlsx)"]
        API["API Oficial<br/>Loterias Caixa (JSON)"]
    end

    subgraph ETL["Orquestração & ETL (n8n / Docker)"]
        FL["01 · Full Load<br/>Lotes JS (250 registros)"]
        INC["02 · Incremental Diário<br/>Watermark + Catch-up"]
    end

    subgraph DW["Data Warehouse (PostgreSQL 16)"]
        RAW[("Schema: raw<br/>ingestao_concursos<br/>(JSONB + Linhagem)")]
        ANA[("Schema: analytics<br/>fato_concursos<br/>fato_dezenas_sorteadas<br/>dim_dezenas + Views")]
    end

    subgraph BI["Business Intelligence (Power BI)"]
        MODEL["Modelo Estrela (Kimball)<br/>+ dim_calendario & DAX"]
        DASH["Dashboard Full HD<br/>Visão Geral & Dezenas"]
    end

    subgraph PY["Análise Estatística (Python)"]
        NB["Jupyter Notebook<br/>Qui-Quadrado, TCL & Monte Carlo"]
    end

    XLSX --> FL
    API --> INC
    FL -->|Upsert Idempotente| RAW
    FL -->|Upsert Idempotente| ANA
    INC -->|Consulta Watermark| ANA
    INC -->|Upsert Idempotente| RAW
    INC -->|Upsert Idempotente| ANA
    ANA --> MODEL --> DASH
    ANA --> NB
    ANA --> PY
```

---

## Dashboard Interativo (Power BI)

Projetado em resolução **Full HD (`1920 × 1080`)** com tema escuro padronizado, filtros sincronizados (`Tipo de Concurso` e `Ano`), medidas DAX explícitas e escalas dinâmicas de eixos.

### Página 1 — Análise Histórica (Visão Geral)
Consolida os principais KPIs históricos (total de concursos, prêmios distribuídos na Sena, maior prêmio total e taxa de acumulação), o ranking **Top 10 Maiores Prêmios** com rótulos dinâmicos (`Bi`/`Mi`) e a **Evolução Anual** cruzando premiação paga e percentual de acumulação.

![Dashboard Mega-Sena - Visão Geral](docs/images/dashboard_visao_geral.png)

### Página 2 — Inteligência das Dezenas
Explora o comportamento estatístico das 60 dezenas por meio dos rankings **Top 10 Mais e Menos Sorteadas**, um **Mapa de Calor no formato real do volante (6×10)** com *tooltip* customizada por página de relatório, distribuição **Pares × Ímpares** e tabela de **Dezenas Mais Atrasadas** com barras de dados.

![Dashboard Mega-Sena - Inteligência das Dezenas](docs/images/dashboard_dezenas.png)

<details>
  <summary><strong>Ver detalhe da Tooltip customizada (Report Page Tooltip) no Mapa de Calor</strong></summary>
  <br>
  <p>Ao passar o mouse sobre qualquer dezena do volante, uma página auxiliar oculta apresenta frequência, taxa de aparição e atraso atual de forma contextual.</p>
  <img src="docs/images/dashboard_tooltip_dezenas.png" alt="Tooltip customizada no Mapa de Calor das Dezenas">
</details>

---

## Análise Estatística & Simulações (Python)

Além do dashboard em Power BI, o repositório inclui o notebook [`01_analise_estatistica_megasena.ipynb`](notebooks/01_analise_estatistica_megasena.ipynb) conectado diretamente ao schema `analytics` do PostgreSQL via **SQLAlchemy**, aplicando testes de hipóteses, simulações de Monte Carlo e Teoria dos Jogos sobre toda a série histórica (`3.099` concursos / `18.594` dezenas):

* **Auditoria de Uniformidade ($\chi^2$ corrigido para amostragem sem reposição):** detectou desvio estatístico no histórico completo ($p = 0\text{,}0028$, concentrado na era de globo único pós-2009), porém com **tamanho de efeito trivial** (*Cohen's* $w = 0\text{,}0710 < 0\text{,}10$).
* **Teorema Central do Limite & Hipergeométrica:** confirmou aderência plena da soma das 6 dezenas à Curva Normal $N(183; 40\text{,}58^2)$ (teste Kolmogorov-Smirnov $p = 0\text{,}5819$) e da paridade à Distribuição Hipergeométrica ($p = 0\text{,}2192$).
* **Backtest Walk-Forward + Simulação de Monte Carlo (`14.995.000` bilhetes):** avaliando `2.999` sorteios sem vazamento de dados (*data leakage*), nenhuma heurística ("Quentes", "Frias" ou "Atrasadas") superou `5.000` apostadores aleatórios.
* **Teoria dos Jogos (Viés de Calendário):** provou empiricamente em `3.082` concursos regulares que sorteios concentrados em datas de aniversário (`5-6` dezenas $\le 31$) aumentam o rateio na Quina em **`+102,7%`** e derrubam a mediana do prêmio unitário em **`-54,3%`** ($p \approx 10^{-55}$ no teste Mann-Whitney U), fundamentando o gerador de apostas simples anti-rateio.

![Auditoria de Uniformidade - Teste Qui-Quadrado](docs/images/eda_qui_quadrado_dezenas.png)

<details>
  <summary><strong>Ver gráficos adicionais da Análise Estatística (TCL, Monte Carlo e Teoria dos Jogos)</strong></summary>
  <br>
  <h4>Teorema Central do Limite (Soma das Dezenas) e Distribuição Hipergeométrica (Paridade)</h4>
  <img src="docs/images/eda_tcl_normal_paridade.png" alt="Teorema Central do Limite e Paridade">
  <br><br>
  <h4>Backtest Walk-Forward vs. Simulação de Monte Carlo (5.000 Apostadores Aleatórios)</h4>
  <img src="docs/images/eda_monte_carlo_backtest.png" alt="Backtest Walk-Forward e Simulação de Monte Carlo">
  <br><br>
  <h4>Impacto Empírico do Viés de Calendário e Volante Anti-Rateio (6x10)</h4>
  <img src="docs/images/eda_teoria_jogos_anti_rateio.png" alt="Viés de Calendário e Aposta Anti-Rateio">
</details>

---

## Modelagem Dimensional & SQL Analítico

O Data Warehouse no PostgreSQL 16 separa a ingestão bruta (`raw`) da camada analítica pronta para consumo (`analytics`):

* **Camada `raw` (`raw.ingestao_concursos`):** armazena o payload original em `JSONB` com chave composta `(concurso, origem)`, garantindo rastreabilidade entre `xlsx_historico` e `api_caixa`.
* **Camada `analytics`:** modelada em **Star Schema (Kimball)** com grão bem definido entre cabeçalho (`fato_concursos`), detalhe (`fato_dezenas_sorteadas`, 6 linhas por concurso) e dimensão pré-populada (`dim_dezenas`, contendo paridade, faixa, metade e coordenadas `linha_volante` / `coluna_volante`).
* **SQL Analítico:** inclui views dedicadas como `vw_sequencias_acumulo`, construída com o padrão **Gaps and Islands** (*Window Functions*) para calcular recordes históricos de concursos consecutivos acumulados.
* **Governança no Power BI:** organização em cascata (Dimensões → Fatos), chaves estrangeiras ocultadas no lado `*`, `dim_calendario` marcada como tabela de datas e remoção de sumarizações implícitas (`Σ`) em favor da tabela dedicada `_Medidas`.

![Modelo Estrela no Power BI](docs/images/modelo_estrela.png)

---

## Orquestração & ETL (n8n)

A ingestão combina dois workflows versionados em `n8n/workflows/`:

1. **Carga Histórica (`Full Load`):** processa a planilha oficial da Caixa em lotes de 250 concursos via JavaScript, validando tipagens e carregando mais de 3.090 sorteios de forma idempotente.
2. **Carga Incremental Agendada:** consulta diariamente o último concurso gravado no DW (*watermark*), compara com a API oficial da Caixa e executa *catch-up* automático de qualquer concurso pendente (sem duplicação de registros).

![Workflow Incremental no n8n](docs/images/etl_incremental_n8n.png)

---

## Decisões de Engenharia & Problemas Reais Resolvidos

* **Anomalia real de negócio - Mega da Virada 2025 (`#2955`):** durante a auditoria visual no Power BI, identificou-se que o concurso `#2955` (R$ 1,09 Bi) constava como sorteio regular devido ao adiamento inédito da edição de 2025 para **`01/01/2026`**, quebrando a heurística tradicional de `31/12`. A regra foi corrigida diretamente na fonte (DW + ambos os workflows do n8n), respeitando também o marco oficial de criação da Mega da Virada em 2009 (`#1140`) para manter o concurso `#1035` (`31/12/2008`) como regular.
* **Idempotência e rastreabilidade:** todas as cargas utilizam `ON CONFLICT` (`DO UPDATE` na `raw` e `fato_concursos`; `DO NOTHING` em `fato_dezenas_sorteadas`), permitindo reexecuções completas sem duplicidade nem lacunas, auditadas via queries SQL de integridade (`generate_series` + checagem de 6 dezenas por sorteio).
* **Resiliência na ingestão:** sanitização de *null-bytes* (`\u0000`) antes da persistência em `JSONB` e processamento em JavaScript puro no n8n para manter a stack enxuta em Docker sem dependências externas de Python.
* **Refinamento de BI em Full HD:** uso de medidas DAX auxiliares para teto dinâmico de eixos (`MAXX` + `ALLSELECTED`), formatação condicional inteligente (`Bi`/`Mi`) e `UNICHAR(160)` para uniformizar a largura das 10 colunas na Matriz do volante.

---

## Stack Tecnológica

| Camada | Tecnologia | Papel no Projeto |
| :--- | :--- | :--- |
| **Infraestrutura** | Docker & Docker Compose | Isolamento de serviços, volumes persistentes e portabilidade via `.env` |
| **Orquestração & ETL** | n8n (JavaScript + HTTP/SQL) | Carga histórica em lotes e pipeline incremental diário com *catch-up* |
| **Data Warehouse** | PostgreSQL 16 (`pgAdmin 4`) | Camadas `raw` e `analytics`, integridade referencial e views analíticas |
| **Visualização (BI)** | Power BI Desktop | Modelo Estrela (Kimball), DAX avançado e dashboard interativo 1080p |
| **Análise Estatística** | Python (Pandas, SciPy, SQLAlchemy) | Testes de hipóteses, simulações de Monte Carlo e visualização em notebooks |

---

## Estrutura do Repositório

```text
.
├── docs/
│   └── images/                  # Prints Full HD do dashboard, modelo e workflow
├── n8n/
│   └── workflows/               # Workflows JSON versionados (carga histórica e incremental)
├── notebooks/
│   └── 01_analise_estatistica_megasena.ipynb  # EDA estatística conectada ao PostgreSQL
├── powerbi/
│   └── megasena_dashboard.pbix  # Arquivo completo do dashboard Power BI
├── sql/
│   └── ddl/                     # Scripts de criação de schemas, tabelas, seed e views
├── .env.example                 # Template de variáveis de ambiente (sem credenciais)
├── .gitignore                   # Proteção de .env, .venv, volumes locais e arquivos temporários
├── docker-compose.yml           # Orquestração dos containers PostgreSQL e n8n
├── README.md
└── requirements.txt             # Dependências Python para análise estatística
```

---

## Como Executar Localmente

### Pré-requisitos
* Docker e Docker Compose instalados
* Cliente SQL (pgAdmin 4 ou DBeaver)
* Power BI Desktop (para abrir e atualizar o `.pbix`)
* Python 3.10+ (para executar os notebooks de análise estatística)

### Passo a passo
1. **Clone o repositório e configure as variáveis de ambiente:**
   ```bash
   git clone https://github.com/victorleitao/megasena-data-analytics
   cd megasena-data-analytics
   cp .env.example .env
   ```
   Edite o `.env` ajustando credenciais do PostgreSQL e portas locais conforme necessário.

2. **Suba a infraestrutura com Docker Compose:**
   ```bash
   docker compose up -d
   ```

3. **Crie a estrutura do Data Warehouse:**
   Execute os scripts SQL em `sql/ddl/` em ordem numérica no banco configurado (incluindo o seed da `dim_dezenas` e as views analíticas).

4. **Importe e execute os workflows no n8n:**
   * Acesse a interface web do n8n na porta configurada no seu `.env`.
   * Cadastre a credencial do PostgreSQL apontando para o container do banco.
   * Importe os arquivos em `n8n/workflows/` e execute primeiro a carga histórica (`01`), seguida do workflow incremental (`02`).

5. **Abra o dashboard no Power BI Desktop:**
   Abra `powerbi/megasena_dashboard.pbix`, aponte a fonte de dados para o seu PostgreSQL local (caso tenha alterado host/porta) e clique em **Atualizar**.

6. **Execute o notebook de análise estatística (Python):**
   ```bash
   python -m venv .venv
   # Windows (PowerShell): .\.venv\Scripts\Activate.ps1
   # Linux/macOS: source .venv/bin/activate
   pip install -r requirements.txt
   ```
   Abra notebooks/01_analise_estatistica_megasena.ipynb no VS Code selecionando o kernel .venv e execute as células.

---

## Status do Projeto

- [x] **Fase 1:** Infraestrutura isolada em Docker Compose (PostgreSQL + n8n) e schemas iniciais
- [x] **Fase 2:** Modelagem dimensional/analítica em SQL (`raw` e `analytics`) e seed da `dim_dezenas`
- [x] **Fase 3:** ETL de carga histórica (*Full Load*) via planilha oficial da Caixa
- [x] **Fase 4:** ETL incremental agendado via API oficial da Caixa (com *watermark* e *catch-up*)
- [x] **Fase 5:** Camada analítica (SQL Views com *Gaps and Islands*), Modelagem Estrela (Kimball), medidas DAX e Dashboard Power BI Full HD
- [x] **Fase 6:** Empacotamento de portfólio - capturas de tela, diagrama de arquitetura Mermaid e documentação final
- [x] **Fase 7:** Análise estatística avançada em Python (Teste Qui-Quadrado, Teorema Central do Limite, Backtest Walk-Forward com Monte Carlo e Teoria dos Jogos anti-rateio)

---

## Autor

**Victor Leitão** - Análise de Dados & BI  
[![GitHub](https://img.shields.io/badge/GitHub-victorleitao-181717?style=flat-square&logo=github)](https://github.com/victorleitao)
[![LinkedIn](https://img.shields.io/badge/LinkedIn-Conectar-0A66C2?style=flat-square&logo=linkedin)](https://www.linkedin.com/in/victorleitao/)