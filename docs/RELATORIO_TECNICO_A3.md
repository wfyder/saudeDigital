# RELATÓRIO TÉCNICO COMPLETO — AVALIAÇÃO PRÁTICA A3: PROJETO INTEGRADOR

**Trilha Oracle Academy:** *Database Design & Programming with SQL*  
**Projeto:** Sistema de Prontuário Médico Eletrônico — Clínica SaúdeDigital  
**SGBD:** MySQL 8.0 / MariaDB 10.11 (Oracle VM VirtualBox)  
**Aplicação CRUD:** Python + Streamlit + Conector SQL (`mysql-connector-python` / `PyMySQL`)

---

## 1. CONTEXTUALIZAÇÃO E JUSTIFICATIVA DO CENÁRIO ESCOLHIDO

### 1.1. Contexto de Aplicabilidade: Gestão de Prontuário Médico Eletrônico
A rede **Clínica SaúdeDigital** está modernizando sua operação, substituindo fichas de papel e planilhas descentralizadas por um **Sistema Gerenciador de Banco de Dados Relacional (SGBDR)** centralizado. Nossa equipe delimitou como contexto específico o **Sistema de Prontuário Médico Eletrônico**, abrangendo atendimentos ambulatoriais e de campo/domiciliares.

### 1.2. Justificativa das Regras de Negócio
1. **Histórico Clínico Estruturado (`prontuario`):** Cada consulta realizada gera um prontuário eletrônico único (`1:1`), registrando sinais vitais validados (pressão arterial, temperatura e frequência cardíaca), anamnese, hipótese diagnóstica, código **CID-10** e conduta médica.
2. **Segurança na Prescrição (`prescricao_item`):** Os medicamentos prescritos são vinculados ao prontuário e exibidos junto ao alerta de **alergias conhecidas** do paciente, evitando erros de medicação.
3. **Integridade e Auditoria:** O esquema utiliza restrições `PRIMARY KEY`, `FOREIGN KEY`, `UNIQUE`, `NOT NULL` e `CHECK`, além de permitir tanto a **inativação lógica** (`UPDATE ativo = 0`) quanto a **exclusão física** (`DELETE`).

---

## 2. LEVANTAMENTO DE REQUISITOS E REGRAS DE NEGÓCIO

### 2.1. Requisitos Funcionais (RF)
- **RF01 — Cadastro de Pacientes e Telefones (1FN):** Cadastrar pacientes com CPF único, tipo sanguíneo, alergias, endereço dividido em campos simples e telefones em tabela separada (`telefone_paciente`).
- **RF02 — Cadastro de Médicos e Especialidades (3FN):** Cadastrar médicos (`CRM + UF` e `email` únicos) vinculados à tabela `especialidade`.
- **RF03 — Agendamento de Consultas:** Registrar consultas relacionando paciente, médico, data/hora, tipo de atendimento e motivo.
- **RF04 — Emissão de Prontuário e Prescrição (2FN):** Registrar o prontuário eletrônico (`prontuario`) vinculado à consulta e seus medicamentos (`prescricao_item`).
- **RF05 — Exclusão e Inativação de Agendamentos:** Permitir cancelar logicamente (`UPDATE`) ou remover fisicamente (`DELETE`) agendamentos.
- **RF06 — Consultas Estratégicas (DQL):** Gerar indicadores clínicos com `INNER JOIN`, `LEFT JOIN`, `GROUP BY`, `COUNT`, `AVG` e filtro por período (`BETWEEN`).

### 2.2. Regras de Negócio (RN)
- **RN01:** CPF e Cartão SUS do paciente são únicos (`UNIQUE`). O par `(crm, uf_crm)` do médico também é único.
- **RN02:** Cada consulta gera no máximo um prontuário (`UNIQUE (id_consulta)` na tabela `prontuario`), caracterizando relação `1:1`.
- **RN03:** Um prontuário pode conter zero, um ou vários medicamentos prescritos (`1:N` entre `prontuario` e `prescricao_item`).
- **RN04:** O SGBD valida via `CHECK` os limites fisiológicos da temperatura ($30{,}0\,^\circ\text{C}$ a $45{,}0\,^\circ\text{C}$) e da frequência cardíaca ($20$ a $300\text{ bpm}$).

---

## 3. MODELAGEM DE DADOS (CONCEITUAL E LÓGICA)

### 3.1. Atributos Chave, Compostos, Multivalorados e Cardinalidades
- **Atributos Chave (PK):** `id_especialidade`, `id_paciente`, `id_telefone`, `id_medico`, `id_consulta`, `id_prontuario`, `id_prescricao`.
- **Atributo Composto (1FN):** `Endereco` em **PACIENTE**, decomposto em `logradouro`, `numero`, `bairro`, `cidade`, `uf` e `cep`.
- **Atributo Multivalorado (1FN):** `Telefone` em **PACIENTE**, convertido na tabela **`TELEFONE_PACIENTE`** ($1:N$).

### 3.2. Diagrama Entidade-Relacionamento (DER)
![Diagrama Conceitual MER](img/der_conceitual_saudedigital.png)

![Esquema Lógico Relacional 3FN](img/der_logico_saudedigital.png)

```mermaid
erDiagram
    ESPECIALIDADE ||--o{ MEDICO : "possui (1:N)"
    PACIENTE ||--o{ TELEFONE_PACIENTE : "possui (1:N)"
    PACIENTE ||--o{ CONSULTA : "agenda (1:N)"
    MEDICO ||--o{ CONSULTA : "atende (1:N)"
    CONSULTA ||--o| PRONTUARIO : "gera (1:1)"
    PRONTUARIO ||--o{ PRESCRICAO_ITEM : "contem (1:N)"
```

---

## 4. MEMORIAL DE NORMALIZAÇÃO (PASSO A PASSO ATÉ A 3FN)

### 4.1. Forma Não Normalizada (0FN — Planilha Original)
> **FICHA_PRONTUARIO_0FN** (  
> `id_consulta`, `data_hora`, `cpf_paciente`, `nome_paciente`, `endereco_completo`, **`{telefones}`**, `alergias`, `crm_medico`, `nome_medico`, `sigla_especialidade`, `nome_especialidade`, `sinais_vitais`, `anamnese`, `cid10`, `hipotese_diagnostica`, `conduta_medica`, **`{medicamento, dosagem, posologia}`**  
> )

### 4.2. 1ª Forma Normal (1FN — Atomicidade e Eliminação de Multivalorados)
- **Regra:** Todos os atributos devem ser atômicos (indivisíveis), sem grupos repetitivos.
- **Aplicação:**
  1. O campo composto `endereco_completo` foi dividido em `logradouro`, `numero`, `bairro`, `cidade`, `uf` e `cep`;
  2. O campo `sinais_vitais` foi dividido em `pressao_arterial`, `temperatura_c` e `frequencia_cardiaca`;
  3. O atributo multivalorado `{telefones}` foi isolado na tabela **`TELEFONE_PACIENTE`** (`id_telefone` PK, `id_paciente` FK, `numero_telefone`, `tipo_telefone`).

### 4.3. 2ª Forma Normal (2FN — Eliminação de Dependências Parciais)
- **Regra:** Estar na 1FN e todo atributo não-chave depender da chave primária inteira (sem dependência parcial em chave composta).
- **Aplicação:** Em uma tabela conjunta de prontuário e medicamentos com chave composta `(id_prontuario, id_item)`, os campos `anamnese`, `cid10` e `conduta_medica` dependem apenas de `id_prontuario`. Por isso, separamos em duas tabelas:
  - **`PRONTUARIO`** (dados clínicos gerais da consulta);
  - **`PRESCRICAO_ITEM`** (itens de medicamentos vinculados via FK `id_prontuario`).

### 4.4. 3ª Forma Normal (3FN — Eliminação de Dependências Transitivas)
- **Regra:** Estar na 2FN e nenhum atributo não-chave depender de outro atributo não-chave ($A \rightarrow B \rightarrow C$).
- **Aplicação:** Na tabela **`MEDICO`**, os campos `nome_especialidade` e `sigla` dependiam de `id_especialidade` ($\text{id\_medico} \rightarrow \text{id\_especialidade} \rightarrow \text{nome\_especialidade}$). Isolamos esses dados na tabela **`ESPECIALIDADE`**, mantendo apenas a chave estrangeira `id_especialidade` em **`MEDICO`**.

---

## 5. DICIONÁRIO DE DADOS (7 TABELAS EM 3FN)

### 5.1. Tabela `especialidade`
| Campo | Tipo | Nulo? | Restrições | Descrição |
| :--- | :--- | :---: | :--- | :--- |
| `id_especialidade` | `INT AUTO_INCREMENT` | Não | `PK` | Identificador da especialidade. |
| `nome_especialidade` | `VARCHAR(100)` | Não | `UNIQUE` | Nome da especialidade médica. |
| `sigla` | `VARCHAR(10)` | Não | `UNIQUE` | Sigla (ex.: `CLG`, `CAR`, `PED`). |
| `ativa` | `TINYINT(1)` | Não | `DEFAULT 1`, `CHECK (0,1)` | Indica se está ativa. |

### 5.2. Tabela `paciente`
| Campo | Tipo | Nulo? | Restrições | Descrição |
| :--- | :--- | :---: | :--- | :--- |
| `id_paciente` | `INT AUTO_INCREMENT` | Não | `PK` | Identificador do paciente. |
| `cpf` | `CHAR(11)` | Não | `UNIQUE`, `CHECK (LEN=11)` | CPF numérico do paciente. |
| `cartao_sus` | `CHAR(15)` | Sim | `UNIQUE` (`ALTER TABLE`) | Cartão Nacional de Saúde. |
| `nome_completo` | `VARCHAR(150)` | Não | `INDEX` | Nome completo do paciente. |
| `data_nascimento` | `DATE` | Não | `NOT NULL` | Data de nascimento. |
| `sexo` | `CHAR(1)` | Não | `CHECK ('M','F','O')` | Sexo do paciente. |
| `tipo_sanguineo` | `VARCHAR(3)` | Sim | `CHECK (A+, O+...)` | Tipo sanguíneo ABO/Rh. |
| `alergias` | `VARCHAR(255)` | Sim | `DEFAULT` | Alergias conhecidas. |
| `logradouro`, `numero`, `bairro`, `cidade` | `VARCHAR` | Não | `NOT NULL` | Endereço decomposto (1FN). |
| `uf` / `cep` | `CHAR(2)` / `CHAR(8)` | Não | `CHECK (LEN=8)` | Estado e CEP (1FN). |
| `ativo` | `TINYINT(1)` | Não | `DEFAULT 1`, `CHECK (0,1)` | Status cadastral. |

### 5.3. Tabela `telefone_paciente`
| Campo | Tipo | Nulo? | Restrições | Descrição |
| :--- | :--- | :---: | :--- | :--- |
| `id_telefone` | `INT AUTO_INCREMENT` | Não | `PK` | Identificador do telefone. |
| `id_paciente` | `INT` | Não | `FK -> paciente(id_paciente)` | Paciente titular. |
| `numero_telefone` | `VARCHAR(20)` | Não | `UNIQUE (id_paciente, numero)` | Número com DDD. |
| `tipo_telefone` | `VARCHAR(20)` | Não | `CHECK (CELULAR, RESIDENCIAL, EMERGENCIA)` | Tipo do contato. |

### 5.4. Tabela `medico`
| Campo | Tipo | Nulo? | Restrições | Descrição |
| :--- | :--- | :---: | :--- | :--- |
| `id_medico` | `INT AUTO_INCREMENT` | Não | `PK` | Identificador do médico. |
| `crm` / `uf_crm` | `VARCHAR(15)` / `CHAR(2)` | Não | `UNIQUE (crm, uf_crm)` | Registro no CRM e UF. |
| `nome_completo` | `VARCHAR(150)` | Não | `INDEX` | Nome completo do médico. |
| `email` | `VARCHAR(120)` | Não | `UNIQUE` | E-mail profissional. |
| `id_especialidade` | `INT` | Não | `FK -> especialidade` | Especialidade médica (3FN). |
| `ativo` | `TINYINT(1)` | Não | `DEFAULT 1`, `CHECK (0,1)` | Status do médico. |

### 5.5. Tabela `consulta`
| Campo | Tipo | Nulo? | Restrições | Descrição |
| :--- | :--- | :---: | :--- | :--- |
| `id_consulta` | `INT AUTO_INCREMENT` | Não | `PK` | Identificador da consulta. |
| `id_paciente` | `INT` | Não | `FK -> paciente(id_paciente)` | Paciente atendido. |
| `id_medico` | `INT` | Não | `FK -> medico(id_medico)` | Médico responsável. |
| `data_hora` | `DATETIME` | Não | `INDEX` | Data e hora da consulta. |
| `tipo_atendimento` | `VARCHAR(25)` | Não | `CHECK (AMBULATORIAL, CAMPO_DOMICILIAR...)` | Modalidade do atendimento. |
| `motivo_consulta` | `VARCHAR(300)` | Não | `NOT NULL` | Queixa principal / motivo. |
| `status_consulta` | `VARCHAR(20)` | Não | `CHECK (AGENDADA, CONCLUIDA, CANCELADA)` | Situação da consulta. |
| `ativo` | `TINYINT(1)` | Não | `DEFAULT 1`, `CHECK (0,1)` | Flag de inativação lógica. |

### 5.6. Tabela `prontuario`
| Campo | Tipo | Nulo? | Restrições | Descrição |
| :--- | :--- | :---: | :--- | :--- |
| `id_prontuario` | `INT AUTO_INCREMENT` | Não | `PK` | Identificador do prontuário. |
| `id_consulta` | `INT` | Não | `FK -> consulta`, `UNIQUE` | Vínculo `1:1` com a consulta. |
| `pressao_arterial` | `VARCHAR(10)` | Sim | — | Pressão arterial (ex.: `120/80`). |
| `temperatura_c` | `DECIMAL(4,1)` | Sim | `CHECK (30.0..45.0)` | Temperatura em °C. |
| `frequencia_cardiaca` | `INT` | Sim | `CHECK (20..300)` | Frequência cardíaca (bpm). |
| `anamnese` | `TEXT` | Não | `NOT NULL` | Evolução clínica e exame físico. |
| `hipotese_diagnostica` | `VARCHAR(255)` | Não | `NOT NULL` | Diagnóstico clínico. |
| `cid10` | `VARCHAR(10)` | Não | `INDEX` | Código CID-10 (ex.: `I10`, `J45.0`). |
| `conduta_medica` | `TEXT` | Não | `NOT NULL` | Conduta e orientações médicas. |
| `data_registro` | `DATETIME` | Não | `DEFAULT CURRENT_TIMESTAMP` | Data/hora de emissão. |

### 5.7. Tabela `prescricao_item`
| Campo | Tipo | Nulo? | Restrições | Descrição |
| :--- | :--- | :---: | :--- | :--- |
| `id_prescricao` | `INT AUTO_INCREMENT` | Não | `PK` | Identificador da prescrição (2FN). |
| `id_prontuario` | `INT` | Não | `FK -> prontuario(id_prontuario)` | Prontuário vinculado. |
| `medicamento` | `VARCHAR(150)` | Não | `NOT NULL` | Nome do medicamento prescrito. |
| `dosagem` | `VARCHAR(60)` | Não | `NOT NULL` | Concentração (ex.: `50 mg`). |
| `posologia` | `VARCHAR(200)` | Não | `NOT NULL` | Instruções de uso e horários. |

---

## 6. INSTRUÇÕES DE EXECUÇÃO

1. **Banco de Dados (MySQL / MariaDB na VM VirtualBox):**
   - Execute o script unificado `sql/pacote_completo_prontuario.sql` no MySQL Workbench ou DBeaver.
2. **Aplicação CRUD (Python + Streamlit):**
   ```powershell
   pip install -r app/requirements.txt
   streamlit run app/app.py
   ```
