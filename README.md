# Projeto Integrador A3 — Sistema de Prontuário Médico (SaúdeDigital)

**Trilha Oracle Academy:** *Database Design & Programming with SQL*  
**Contexto:** Gestão de Prontuário Médico Eletrônico (3FN)  
**SGBD:** MySQL 8.0 / MariaDB 10.11 (Oracle VM VirtualBox)  
**Aplicação CRUD:** Python + Streamlit + Conector SQL (`mysql-connector-python` / `PyMySQL`)

---

## Estrutura de Arquivos

1. **Scripts SQL (`sql/`):**
   - [`sql/01_ddl_esquema.sql`](sql/01_ddl_esquema.sql) — Criação do banco `saudedigital_prontuario` e das 7 tabelas em 3FN (`especialidade`, `paciente`, `telefone_paciente`, `medico`, `consulta`, `prontuario`, `prescricao_item`).
   - [`sql/02_dml_dados_e_operacoes.sql`](sql/02_dml_dados_e_operacoes.sql) — Massa de testes (`INSERT`), atualização (`UPDATE`) e exclusão (`DELETE`).
   - [`sql/03_dql_consultas_estrategicas.sql`](sql/03_dql_consultas_estrategicas.sql) — Consultas estratégicas com `INNER JOIN`, `LEFT JOIN`, `GROUP BY`, `COUNT`, `AVG` e filtro temporal.
   - [`sql/pacote_completo_prontuario.sql`](sql/pacote_completo_prontuario.sql) — Script único contendo DDL + DML + DQL.

2. **Aplicação CRUD (`app/`):**
   - [`app/database.py`](app/database.py) — Funções de acesso ao banco via SQL parametrizado.
   - [`app/app.py`](app/app.py) — Interface web em Streamlit utilizando ícones Material/SVG (sem emojis).
   - [`app/requirements.txt`](app/requirements.txt) — Dependências Python.

3. **Documentação e Relatório (`docs/`):**
   - [`docs/RELATORIO_TECNICO_A3.pdf`](docs/RELATORIO_TECNICO_A3.pdf) — Relatório Técnico em PDF.
   - [`docs/RELATORIO_TECNICO_A3.md`](docs/RELATORIO_TECNICO_A3.md) — Relatório Técnico em Markdown.
   - [`docs/GUIA_VIRTUALBOX_E_WORKBENCH.md`](docs/GUIA_VIRTUALBOX_E_WORKBENCH.md) — Passo a passo da VM VirtualBox e Workbench.
   - [`docs/GUIA_DEFESA_BANCA_A3.md`](docs/GUIA_DEFESA_BANCA_A3.md) — Roteiro de apresentação e perguntas da banca.

---

## Como Executar

```powershell
pip install -r app/requirements.txt
streamlit run app/app.py
```
