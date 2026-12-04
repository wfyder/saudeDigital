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
