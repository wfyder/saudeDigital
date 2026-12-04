-- ============================================================================
-- PROJETO A3 — TRILHA ORACLE ACADEMY: DATABASE DESIGN & PROGRAMMING WITH SQL
-- Contexto: Sistema de Prontuário Médico Eletrônico (Clínica SaúdeDigital)
-- Script 01: DDL (Data Definition Language) — Esquema Relacional em 3FN
-- ============================================================================

DROP DATABASE IF EXISTS saudedigital_prontuario;
CREATE DATABASE saudedigital_prontuario
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE saudedigital_prontuario;

-- Remoção preventiva das tabelas na ordem inversa das chaves estrangeiras
DROP TABLE IF EXISTS prescricao_item;
DROP TABLE IF EXISTS prontuario;
DROP TABLE IF EXISTS consulta;
DROP TABLE IF EXISTS medico;
DROP TABLE IF EXISTS telefone_paciente;
DROP TABLE IF EXISTS paciente;
DROP TABLE IF EXISTS especialidade;

-- ============================================================================
-- 1. TABELA especialidade (3FN — evita dependência transitiva na tabela medico)
-- ============================================================================
CREATE TABLE especialidade (
    id_especialidade   INT AUTO_INCREMENT,
    nome_especialidade VARCHAR(100) NOT NULL,
    sigla               VARCHAR(10)  NOT NULL,
    ativa              TINYINT(1)   NOT NULL DEFAULT 1,

    CONSTRAINT pk_especialidade PRIMARY KEY (id_especialidade),
    CONSTRAINT uq_especialidade_nome UNIQUE (nome_especialidade),
    CONSTRAINT uq_especialidade_sigla UNIQUE (sigla),
    CONSTRAINT ck_especialidade_ativa CHECK (ativa IN (0, 1))
) ENGINE=InnoDB;

-- ============================================================================
-- 2. TABELA paciente (1FN — endereço composto decomposto em colunas atômicas)
-- ============================================================================
CREATE TABLE paciente (
    id_paciente     INT AUTO_INCREMENT,
    cpf             CHAR(11)     NOT NULL,
    nome_completo   VARCHAR(150) NOT NULL,
    data_nascimento DATE         NOT NULL,
    sexo            CHAR(1)      NOT NULL,
    tipo_sanguineo  VARCHAR(3)   NULL,
    alergias        VARCHAR(255) NULL DEFAULT 'Nenhuma alergia relatada',
    -- Atributo composto Endereço dividido em atributos simples (1FN)
    logradouro      VARCHAR(150) NOT NULL,
    numero          VARCHAR(15)  NOT NULL,
    bairro          VARCHAR(80)  NOT NULL,
    cidade          VARCHAR(80)  NOT NULL,
    uf              CHAR(2)      NOT NULL DEFAULT 'SP',
    cep             CHAR(8)      NOT NULL,
    data_cadastro   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
    ativo           TINYINT(1)   NOT NULL DEFAULT 1,

    CONSTRAINT pk_paciente PRIMARY KEY (id_paciente),
    CONSTRAINT uq_paciente_cpf UNIQUE (cpf),
    CONSTRAINT ck_paciente_cpf CHECK (CHAR_LENGTH(cpf) = 11),
    CONSTRAINT ck_paciente_sexo CHECK (sexo IN ('M', 'F', 'O')),
    CONSTRAINT ck_paciente_sangue CHECK (
        tipo_sanguineo IS NULL OR tipo_sanguineo IN ('A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-')
    ),
    CONSTRAINT ck_paciente_cep CHECK (CHAR_LENGTH(cep) = 8),
    CONSTRAINT ck_paciente_ativo CHECK (ativo IN (0, 1))
) ENGINE=InnoDB;

-- ============================================================================
-- 3. TABELA telefone_paciente (1FN — resolve o atributo multivalorado Telefone)
-- ============================================================================
CREATE TABLE telefone_paciente (
    id_telefone     INT AUTO_INCREMENT,
    id_paciente     INT          NOT NULL,
    numero_telefone VARCHAR(20)  NOT NULL,
    tipo_telefone   VARCHAR(20)  NOT NULL DEFAULT 'CELULAR',

    CONSTRAINT pk_telefone_paciente PRIMARY KEY (id_telefone),
    CONSTRAINT fk_telefone_paciente FOREIGN KEY (id_paciente)
        REFERENCES paciente (id_paciente)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT uq_paciente_telefone UNIQUE (id_paciente, numero_telefone),
    CONSTRAINT ck_tipo_telefone CHECK (tipo_telefone IN ('CELULAR', 'RESIDENCIAL', 'EMERGENCIA'))
) ENGINE=InnoDB;

-- ============================================================================
-- 4. TABELA medico (Entidade forte vinculada à especialidade via FK)
-- ============================================================================
CREATE TABLE medico (
    id_medico        INT AUTO_INCREMENT,
    crm              VARCHAR(15)  NOT NULL,
    uf_crm           CHAR(2)      NOT NULL DEFAULT 'SP',
    nome_completo    VARCHAR(150) NOT NULL,
    email            VARCHAR(120) NOT NULL,
    id_especialidade INT          NOT NULL,
    ativo            TINYINT(1)   NOT NULL DEFAULT 1,

    CONSTRAINT pk_medico PRIMARY KEY (id_medico),
    CONSTRAINT uq_medico_crm UNIQUE (crm, uf_crm),
    CONSTRAINT uq_medico_email UNIQUE (email),
    CONSTRAINT fk_medico_especialidade FOREIGN KEY (id_especialidade)
        REFERENCES especialidade (id_especialidade)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT ck_medico_ativo CHECK (ativo IN (0, 1))
) ENGINE=InnoDB;

-- ============================================================================
-- 5. TABELA consulta (Relaciona Paciente e Médico em um agendamento/atendimento)
-- ============================================================================
CREATE TABLE consulta (
    id_consulta       INT AUTO_INCREMENT,
    id_paciente       INT          NOT NULL,
    id_medico         INT          NOT NULL,
    data_hora         DATETIME     NOT NULL,
    tipo_atendimento  VARCHAR(25)  NOT NULL DEFAULT 'AMBULATORIAL',
    motivo_consulta   VARCHAR(300) NOT NULL,
    status_consulta   VARCHAR(20)  NOT NULL DEFAULT 'AGENDADA',
    ativo             TINYINT(1)   NOT NULL DEFAULT 1,

    CONSTRAINT pk_consulta PRIMARY KEY (id_consulta),
    CONSTRAINT fk_consulta_paciente FOREIGN KEY (id_paciente)
        REFERENCES paciente (id_paciente)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_consulta_medico FOREIGN KEY (id_medico)
        REFERENCES medico (id_medico)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT ck_consulta_tipo CHECK (
        tipo_atendimento IN ('AMBULATORIAL', 'CAMPO_DOMICILIAR', 'RETORNO', 'URGENCIA')
    ),
    CONSTRAINT ck_consulta_status CHECK (
        status_consulta IN ('AGENDADA', 'CONCLUIDA', 'CANCELADA')
    ),
    CONSTRAINT ck_consulta_ativo CHECK (ativo IN (0, 1))
) ENGINE=InnoDB;

-- ============================================================================
-- 6. TABELA prontuario (Entidade central — Relação 1:1 com consulta)
-- ============================================================================
CREATE TABLE prontuario (
    id_prontuario        INT AUTO_INCREMENT,
    id_consulta          INT           NOT NULL,
    pressao_arterial     VARCHAR(10)   NULL,
    temperatura_c        DECIMAL(4, 1) NULL,
    frequencia_cardiaca  INT           NULL,
    anamnese             TEXT          NOT NULL,
    hipotese_diagnostica VARCHAR(255)  NOT NULL,
    cid10                VARCHAR(10)   NOT NULL,
    conduta_medica       TEXT          NOT NULL,
    data_registro        DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_prontuario PRIMARY KEY (id_prontuario),
    CONSTRAINT uq_prontuario_consulta UNIQUE (id_consulta),
    CONSTRAINT fk_prontuario_consulta FOREIGN KEY (id_consulta)
        REFERENCES consulta (id_consulta)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT ck_prontuario_temp CHECK (temperatura_c IS NULL OR (temperatura_c BETWEEN 30.0 AND 45.0)),
    CONSTRAINT ck_prontuario_fc CHECK (frequencia_cardiaca IS NULL OR (frequencia_cardiaca BETWEEN 20 AND 300))
) ENGINE=InnoDB;

-- ============================================================================
-- 7. TABELA prescricao_item (2FN — itens prescritos separados do prontuário)
-- ============================================================================
CREATE TABLE prescricao_item (
    id_prescricao INT AUTO_INCREMENT,
    id_prontuario INT          NOT NULL,
    medicamento   VARCHAR(150) NOT NULL,
    dosagem       VARCHAR(60)  NOT NULL,
    posologia     VARCHAR(200) NOT NULL,

    CONSTRAINT pk_prescricao_item PRIMARY KEY (id_prescricao),
    CONSTRAINT fk_prescricao_prontuario FOREIGN KEY (id_prontuario)
        REFERENCES prontuario (id_prontuario)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ============================================================================
-- 8. EXEMPLO DE ALTER TABLE E ÍNDICES DE BUSCA (EXIGÊNCIA DO ITEM 2.2)
-- ============================================================================
ALTER TABLE paciente
    ADD COLUMN cartao_sus CHAR(15) NULL UNIQUE AFTER cpf;

CREATE INDEX idx_paciente_nome    ON paciente (nome_completo);
CREATE INDEX idx_medico_nome      ON medico (nome_completo);
CREATE INDEX idx_consulta_data    ON consulta (data_hora, status_consulta);
CREATE INDEX idx_prontuario_cid10 ON prontuario (cid10);
