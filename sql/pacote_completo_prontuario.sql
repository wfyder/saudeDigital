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
-- ============================================================================
-- PROJETO A3 — TRILHA ORACLE ACADEMY: DATABASE DESIGN & PROGRAMMING WITH SQL
-- Contexto: Sistema de Prontuário Médico Eletrônico (Clínica SaúdeDigital)
-- Script 02: DML (Data Manipulation Language) — INSERT, UPDATE e DELETE
-- ============================================================================

USE saudedigital_prontuario;

-- 1. Especialidades Médicas (3FN)
INSERT INTO especialidade (id_especialidade, nome_especialidade, sigla, ativa) VALUES
(1, 'Clínica Geral',                   'CLG', 1),
(2, 'Cardiologia',                     'CAR', 1),
(3, 'Pediatria',                       'PED', 1),
(4, 'Medicina de Família e Comunidade','MFC', 1),
(5, 'Endocrinologia',                  'END', 1);

-- 2. Pacientes (1FN — endereço atômico)
INSERT INTO paciente (
    id_paciente, cpf, cartao_sus, nome_completo, data_nascimento, sexo,
    tipo_sanguineo, alergias, logradouro, numero, bairro, cidade, uf, cep, ativo
) VALUES
(1, '34189210844', '700100234560001', 'Carlos Eduardo Rocha',  '1960-03-14', 'M', 'O+',  'Dipirona',          'Rua Voluntários da Pátria', '1420', 'Santana',      'São Paulo', 'SP', '02010200', 1),
(2, '48920176812', '700200987650002', 'Mariana Alves Oliveira','1988-09-22', 'F', 'A+',  'Penicilina',        'Avenida Celso Garcia',      '3105', 'Tatuapé',      'São Paulo', 'SP', '03063000', 1),
(3, '19283746509', '700300456120003', 'Benedita dos Santos',   '1952-11-05', 'F', 'B+',  'Nenhuma alergia relatada', 'Rua Domingos de Morais', '890', 'Vila Mariana', 'São Paulo', 'SP', '04010100', 1),
(4, '76543218901', '700400789450004', 'Lucas Gabriel Costa',   '2018-06-19', 'M', 'O-',  'Proteína do leite', 'Rua Serra de Botucatu',     '512',  'Tatuapé',      'São Paulo', 'SP', '03317000', 1),
(5, '61524389720', '700500321980005', 'Antônio Marcos Silva',  '1974-01-28', 'M', 'AB+', 'Sulfonamidas',      'Rua Vergueiro',             '1750', 'Paraíso',      'São Paulo', 'SP', '04101000', 1);

-- 3. Telefones dos Pacientes (1FN — atributo multivalorado em tabela própria)
INSERT INTO telefone_paciente (id_telefone, id_paciente, numero_telefone, tipo_telefone) VALUES
(1, 1, '11988112201', 'CELULAR'),
(2, 1, '11991234501', 'EMERGENCIA'),
(3, 2, '11987223302', 'CELULAR'),
(4, 3, '1132114403',  'RESIDENCIAL'),
(5, 4, '11984567804', 'EMERGENCIA'),
(6, 5, '11976543205', 'CELULAR');

-- 4. Médicos
INSERT INTO medico (id_medico, crm, uf_crm, nome_completo, email, id_especialidade, ativo) VALUES
(1, '145820', 'SP', 'Dr. Henrique Vasconcelos', 'henrique@saudedigital.com.br', 1, 1),
(2, '168940', 'SP', 'Dra. Camila Borges',       'camila@saudedigital.com.br',   2, 1),
(3, '154770', 'SP', 'Dra. Juliana Koury',       'juliana@saudedigital.com.br',  3, 1),
(4, '133905', 'SP', 'Dr. Eduardo Arantes',      'eduardo@saudedigital.com.br',  4, 1),
(5, '204115', 'SP', 'Dra. Larissa Vaz',         'larissa@saudedigital.com.br',  5, 1);

-- 5. Consultas / Atendimentos
INSERT INTO consulta (
    id_consulta, id_paciente, id_medico, data_hora,
    tipo_atendimento, motivo_consulta, status_consulta, ativo
) VALUES
(1, 1, 2, '2026-11-10 09:00:00', 'CAMPO_DOMICILIAR', 'Descontrole de pressão arterial e tontura.',         'CONCLUIDA', 1),
(2, 2, 1, '2026-11-11 10:30:00', 'AMBULATORIAL',     'Tosse seca persistente e falta de ar leve.',         'CONCLUIDA', 1),
(3, 3, 4, '2026-11-12 14:00:00', 'CAMPO_DOMICILIAR', 'Acompanhamento domiciliar de insuficiência cardíaca.','CONCLUIDA', 1),
(4, 4, 3, '2026-11-13 11:00:00', 'URGENCIA',         'Febre de 38,4°C e dor de garganta há 2 dias.',       'CONCLUIDA', 1),
(5, 5, 5, '2026-11-14 15:00:00', 'RETORNO',          'Avaliação de curva glicêmica e ajuste de insulina.', 'CONCLUIDA', 1),
(6, 1, 4, '2026-11-18 09:30:00', 'RETORNO',          'Reavaliação da pressão arterial após ajuste.',       'AGENDADA',  1),
(7, 2, 1, '2026-11-19 16:00:00', 'AMBULATORIAL',     'Retorno clínico e resultado de radiografia.',        'AGENDADA',  1);

-- 6. Prontuários Eletrônicos (Relação 1:1 com Consultas Concluídas)
INSERT INTO prontuario (
    id_prontuario, id_consulta, pressao_arterial, temperatura_c, frequencia_cardiaca,
    anamnese, hipotese_diagnostica, cid10, conduta_medica, data_registro
) VALUES
(1, 1, '160/100', 36.5, 86,
 'Paciente hipertenso relata tontura matinal e uso irregular da medicação nos últimos 4 dias.',
 'Hipertensão arterial essencial não controlada', 'I10',
 'Ajustada dose de anti-hipertensivo e orientada aferição diária da pressão.',
 '2026-11-10 09:40:00'),

(2, 2, '120/78', 36.7, 90,
 'Paciente asmática refere tosse seca noturna e chiado após mudança de tempo. Alergia a Penicilina.',
 'Asma alérgica leve em exacerbação', 'J45.0',
 'Realizada inalação broncodilatadora e prescrito corticoide inalatório.',
 '2026-11-11 11:05:00'),

(3, 3, '138/85', 36.3, 82,
 'Idosa avaliada em visita domiciliar, apresenta discreto edema em membros inferiores.',
 'Insuficiência cardíaca congestiva compensada', 'I50.0',
 'Mantido diurético oral, restrição hídrica leve e monitoramento pela equipe de campo.',
 '2026-11-12 14:45:00'),

(4, 4, '95/60', 38.4, 112,
 'Criança de 8 anos com febre há 48h, dor ao engolir e placas em orofaringe.',
 'Amigdalite aguda bacteriana', 'J03.9',
 'Prescrito antibiótico oral por 10 dias e antitérmico para controle de febre.',
 '2026-11-13 11:35:00'),

(5, 5, '130/80', 36.6, 76,
 'Paciente diabético traz controles de glicemia capilar em jejum com média de 165 mg/dL.',
 'Diabetes mellitus tipo 2 em ajuste terapêutico', 'E11',
 'Ajustada posologia de hipoglicemiante oral e reforçada orientação nutricional.',
 '2026-11-14 15:40:00');

-- 7. Itens de Prescrição do Prontuário (2FN)
INSERT INTO prescricao_item (id_prescricao, id_prontuario, medicamento, dosagem, posologia) VALUES
(1, 1, 'Losartana Potássica',        '50 mg',        'Tomar 1 comprimido de 12 em 12 horas.'),
(2, 1, 'Hidroclorotiazida',          '25 mg',        'Tomar 1 comprimido pela manhã.'),
(3, 2, 'Budesonida Spray Inalatório','200 mcg',      'Inalar 1 jato de 12 em 12 horas por 15 dias.'),
(4, 3, 'Furosemida',                 '40 mg',        'Tomar 1 comprimido às 08h diariamente.'),
(5, 4, 'Amoxicilina Suspensão',      '250 mg / 5mL', 'Tomar 7 mL de 8 em 8 horas por 10 dias.'),
(6, 4, 'Paracetamol Gotas',          '200 mg / mL',  'Tomar 25 gotas se febre acima de 37,8°C.'),
(7, 5, 'Metformina XR',              '500 mg',       'Tomar 2 comprimidos após o jantar.');

-- ============================================================================
-- 8. EXEMPLOS DE UPDATE E DELETE CONTROLADO (ITEM 2.2 DO EDITAL)
-- ============================================================================

-- Exemplo de UPDATE: Atualizar o motivo de uma consulta agendada
UPDATE consulta
SET motivo_consulta = 'Reavaliação da pressão arterial e entrega de exames laboratoriais.'
WHERE id_consulta = 6;

-- Exemplo de DELETE: Inserir um agendamento de teste e removê-lo fisicamente
INSERT INTO consulta (id_consulta, id_paciente, id_medico, data_hora, tipo_atendimento, motivo_consulta, status_consulta, ativo)
VALUES (99, 1, 1, '2026-11-25 10:00:00', 'AMBULATORIAL', 'Registro de teste para exclusão.', 'AGENDADA', 1);

DELETE FROM consulta
WHERE id_consulta = 99;
-- ============================================================================
-- PROJETO A3 — TRILHA ORACLE ACADEMY: DATABASE DESIGN & PROGRAMMING WITH SQL
-- Contexto: Sistema de Prontuário Médico Eletrônico (Clínica SaúdeDigital)
-- Script 03: DQL (Data Query Language) — Consultas Estratégicas
-- ============================================================================

USE saudedigital_prontuario;

-- ============================================================================
-- CONSULTA 1: Prontuários Emitidos com Paciente, Médico e Especialidade (INNER JOIN)
-- ============================================================================
SELECT
    pr.id_prontuario,
    DATE_FORMAT(pr.data_registro, '%d/%m/%Y %H:%i') AS data_prontuario,
    p.nome_completo                                 AS paciente,
    p.alergias                                      AS alerta_alergias,
    m.nome_completo                                 AS medico,
    e.nome_especialidade                            AS especialidade,
    pr.pressao_arterial                             AS pa,
    pr.temperatura_c                                AS temp_c,
    pr.cid10                                        AS cid10,
    pr.hipotese_diagnostica                         AS diagnostico
FROM prontuario pr
INNER JOIN consulta c      ON pr.id_consulta     = c.id_consulta
INNER JOIN paciente p      ON c.id_paciente      = p.id_paciente
INNER JOIN medico m        ON c.id_medico        = m.id_medico
INNER JOIN especialidade e ON m.id_especialidade = e.id_especialidade
ORDER BY pr.data_registro DESC;

-- ============================================================================
-- CONSULTA 2: Volume de Atendimentos por Especialidade em Intervalo Temporal
-- (LEFT JOIN + GROUP BY + COUNT + AVG + Filtro Temporal — Exigência Item 2.2)
-- ============================================================================
SELECT
    e.sigla                            AS sigla,
    e.nome_especialidade               AS especialidade,
    COUNT(c.id_consulta)               AS total_consultas,
    COUNT(pr.id_prontuario)            AS total_prontuarios,
    ROUND(AVG(pr.temperatura_c), 1)    AS media_temperatura_c,
    ROUND(AVG(pr.frequencia_cardiaca), 0) AS media_fc_bpm
FROM especialidade e
LEFT JOIN medico m     ON m.id_especialidade = e.id_especialidade
LEFT JOIN consulta c   ON c.id_medico = m.id_medico
                      AND c.ativo = 1
                      AND c.data_hora BETWEEN '2026-11-01 00:00:00' AND '2026-11-30 23:59:59'
LEFT JOIN prontuario pr ON pr.id_consulta = c.id_consulta
GROUP BY e.id_especialidade, e.sigla, e.nome_especialidade
ORDER BY total_consultas DESC;

-- ============================================================================
-- CONSULTA 3: Produtividade Médica e Total de Medicamentos Prescritos
-- (LEFT JOIN + GROUP BY + COUNT)
-- ============================================================================
SELECT
    m.nome_completo                   AS medico,
    CONCAT(m.crm, '/', m.uf_crm)      AS crm,
    e.nome_especialidade              AS especialidade,
    COUNT(DISTINCT c.id_consulta)     AS consultas_realizadas,
    COUNT(DISTINCT pr.id_prontuario)  AS prontuarios_emitidos,
    COUNT(pi.id_prescricao)           AS medicamentos_prescritos
FROM medico m
INNER JOIN especialidade e   ON m.id_especialidade = e.id_especialidade
LEFT JOIN consulta c         ON c.id_medico        = m.id_medico AND c.ativo = 1
LEFT JOIN prontuario pr      ON pr.id_consulta     = c.id_consulta
LEFT JOIN prescricao_item pi ON pi.id_prontuario   = pr.id_prontuario
GROUP BY m.id_medico, m.nome_completo, m.crm, m.uf_crm, e.nome_especialidade
ORDER BY prontuarios_emitidos DESC;

-- ============================================================================
-- CONSULTA 4: Medicamentos Prescritos por Prontuário com Alerta de Alergia (2FN)
-- ============================================================================
SELECT
    pr.id_prontuario,
    p.nome_completo      AS paciente,
    p.alergias           AS alergias_paciente,
    pr.cid10             AS cid10,
    pi.medicamento       AS medicamento_prescrito,
    pi.dosagem           AS dosagem,
    pi.posologia         AS posologia,
    m.nome_completo      AS medico_prescritor
FROM prescricao_item pi
INNER JOIN prontuario pr ON pi.id_prontuario = pr.id_prontuario
INNER JOIN consulta c    ON pr.id_consulta   = c.id_consulta
INNER JOIN paciente p    ON c.id_paciente    = p.id_paciente
INNER JOIN medico m      ON c.id_medico      = m.id_medico
ORDER BY pr.id_prontuario DESC, pi.id_prescricao ASC;
