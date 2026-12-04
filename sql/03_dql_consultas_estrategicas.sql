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
