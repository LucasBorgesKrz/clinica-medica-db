-- =============================================================
-- 02_dml.sql — DML: dados de teste (executar DEPOIS do 01_ddl.sql)
--   psql -U postgres -d clinica_medica -f database/02_dml.sql
--
-- Cenário: uma semana de atendimentos de uma clínica em São Luís (MA).
-- A ordem dos INSERTs importa: primeiro as tabelas "pai"
-- (sem FK), depois as tabelas "filhas" que apontam para elas.
-- =============================================================

-- Tabelas pai --------------------------------------------------
INSERT INTO especialidades (nome) VALUES
    ('Clínica Geral'),   -- id 1
    ('Cardiologia'),     -- id 2
    ('Pediatria'),       -- id 3
    ('Dermatologia'),    -- id 4
    ('Ortopedia');       -- id 5

INSERT INTO pacientes (nome, cpf, data_nascimento, sexo, telefone, email) VALUES
    ('Carlos Pereira',     '12345678901', '1985-04-12', 'M', '98999990001', 'carlos@email.com'),    -- id 1
    ('Mariana Costa',      '98765432100', '1992-09-30', 'F', '98999990002', 'mariana@email.com'),   -- id 2
    ('João Silva',         '11122233344', '2018-01-05', 'M', '98999990003', NULL),                  -- id 3
    ('Ana Beatriz Rocha',  '22233344455', '1978-11-21', 'F', '98999990004', 'anabeatriz@email.com'),-- id 4
    ('Pedro Almeida',      '33344455566', '1965-02-14', 'M', '98999990005', 'pedro@email.com'),     -- id 5
    ('Fernanda Lima',      '44455566677', '2000-07-08', 'F', '98999990006', 'fernanda@email.com'),  -- id 6
    ('Ricardo Gomes',      '55566677788', '1958-05-30', 'M', '98999990007', 'ricardo@email.com'),   -- id 7
    ('Juliana Martins',    '66677788899', '1995-12-03', 'F', '98999990008', 'juliana@email.com');   -- id 8

INSERT INTO medicamentos (nome, principio_ativo, apresentacao) VALUES
    ('Dipirona',     'Dipirona sódica',      'comprimido 500 mg'),  -- id 1
    ('Amoxicilina',  'Amoxicilina',          'cápsula 500 mg'),     -- id 2
    ('Losartana',    'Losartana potássica',  'comprimido 50 mg'),   -- id 3
    ('Ibuprofeno',   'Ibuprofeno',           'comprimido 600 mg'),  -- id 4
    ('Loratadina',   'Loratadina',           'comprimido 10 mg'),   -- id 5
    ('Omeprazol',    'Omeprazol',            'cápsula 20 mg');      -- id 6

-- Tabelas filhas (usam FK) -------------------------------------
INSERT INTO medicos (nome, crm, especialidade_id, valor_consulta) VALUES
    ('Dra. Ana Souza',     '123456-MA', 1, 200.00),   -- id 1 · Clínica Geral
    ('Dr. Bruno Lima',     '654321-MA', 2, 350.00),   -- id 2 · Cardiologia
    ('Dra. Paula Reis',    '111222-MA', 3, 250.00),   -- id 3 · Pediatria
    ('Dr. Rafael Torres',  '333444-MA', 4, 300.00),   -- id 4 · Dermatologia
    ('Dra. Camila Nunes',  '555666-MA', 5, 280.00),   -- id 5 · Ortopedia
    ('Dr. Diego Martins',  '777888-MA', 1, 200.00);   -- id 6 · Clínica Geral

INSERT INTO consultas (paciente_id, medico_id, data_hora, status, valor) VALUES
    (1, 1, '2026-12-01 09:00', 'realizada',  200.00),  -- id 1
    (1, 2, '2026-12-03 14:00', 'agendada',   350.00),  -- id 2
    (2, 1, '2026-12-01 10:00', 'realizada',  200.00),  -- id 3
    (3, 3, '2026-12-02 08:30', 'confirmada', 250.00),  -- id 4
    (4, 4, '2026-12-02 15:00', 'realizada',  300.00),  -- id 5
    (5, 5, '2026-12-04 11:00', 'realizada',  280.00),  -- id 6
    (7, 2, '2026-12-01 16:00', 'realizada',  350.00),  -- id 7
    (6, 6, '2026-12-05 09:00', 'agendada',   200.00),  -- id 8
    (8, 4, '2026-12-05 10:00', 'cancelada',  300.00),  -- id 9
    (2, 1, '2026-12-05 14:00', 'agendada',   200.00);  -- id 10

INSERT INTO prontuarios (consulta_id, queixa, diagnostico) VALUES
    (1, 'Febre e dor de garganta há 3 dias',    'Amigdalite bacteriana'),          -- id 1
    (3, 'Dor de cabeça frequente',              'Cefaleia tensional'),             -- id 2
    (5, 'Coceira e manchas vermelhas no braço', 'Dermatite alérgica'),             -- id 3
    (6, 'Dor no joelho após corrida',           'Tendinite patelar'),              -- id 4
    (7, 'Pressão alta em medições caseiras',    'Hipertensão arterial estágio 1'); -- id 5

INSERT INTO prescricoes (prontuario_id, medicamento_id, dosagem, posologia, duracao_dias) VALUES
    (1, 2, '1 cápsula',    'de 8 em 8 horas',                  7),   -- Amoxicilina
    (1, 1, '1 comprimido', 'de 6 em 6 horas se houver febre',  3),   -- Dipirona
    (2, 1, '1 comprimido', 'de 6 em 6 horas se houver dor',    2),   -- Dipirona
    (3, 5, '1 comprimido', '1 vez ao dia',                    10),   -- Loratadina
    (4, 4, '1 comprimido', 'de 8 em 8 horas após refeições',   5),   -- Ibuprofeno
    (4, 6, '1 cápsula',    'em jejum, 1 vez ao dia',           5),   -- Omeprazol
    (5, 3, '1 comprimido', '1 vez ao dia pela manhã',         90);   -- Losartana

-- Conferência: quantidade de registros por tabela --------------
SELECT 'especialidades' AS tabela, COUNT(*) AS registros FROM especialidades
UNION ALL SELECT 'pacientes',    COUNT(*) FROM pacientes
UNION ALL SELECT 'medicamentos', COUNT(*) FROM medicamentos
UNION ALL SELECT 'medicos',      COUNT(*) FROM medicos
UNION ALL SELECT 'consultas',    COUNT(*) FROM consultas
UNION ALL SELECT 'prontuarios',  COUNT(*) FROM prontuarios
UNION ALL SELECT 'prescricoes',  COUNT(*) FROM prescricoes;

-- Conferência: JOIN entre as tabelas prova que as FKs ligam os dados
SELECT c.id            AS consulta,
       p.nome          AS paciente,
       m.nome          AS medico,
       e.nome          AS especialidade,
       c.data_hora,
       c.status
FROM consultas c
JOIN pacientes      p ON p.id = c.paciente_id
JOIN medicos        m ON m.id = c.medico_id
JOIN especialidades e ON e.id = m.especialidade_id
ORDER BY c.data_hora;

SELECT pa.nome  AS paciente,
       pr.diagnostico,
       md.nome  AS medicamento,
       ps.posologia,
       ps.duracao_dias
FROM prescricoes  ps
JOIN prontuarios  pr ON pr.id = ps.prontuario_id
JOIN consultas    c  ON c.id  = pr.consulta_id
JOIN pacientes    pa ON pa.id = c.paciente_id
JOIN medicamentos md ON md.id = ps.medicamento_id
ORDER BY pa.nome, md.nome;
