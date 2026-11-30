-- =============================================================
-- 03_indices.sql — Índices para otimizar as consultas frequentes
--   psql -U postgres -d clinica_medica -f database/03_indices.sql
--
-- Com apenas 10 consultas, o PostgreSQL sempre lê a tabela inteira
-- (é mais rápido do que usar índice). Por isso, primeiro geramos uma
-- MASSA DE DADOS realista (20 mil pacientes e 200 mil consultas
-- históricas de 2024/2025) e depois comparamos o plano de execução
-- (EXPLAIN ANALYZE) ANTES e DEPOIS de criar os índices.
-- =============================================================

\timing on

-- 1) Massa de dados para teste de desempenho -------------------
INSERT INTO pacientes (nome, cpf, data_nascimento, sexo, telefone, email)
SELECT 'Paciente Teste ' || g,
       (50000000000 + g)::text,                       -- CPF fictício com 11 dígitos
       DATE '1950-01-01' + (g % 25000),
       (ARRAY['M','F'])[1 + g % 2],
       '9898' || lpad(g::text, 7, '0'),
       'paciente' || g || '@teste.com'
FROM generate_series(1, 20000) AS g;

INSERT INTO consultas (paciente_id, medico_id, data_hora, status, valor)
SELECT 9 + (g % 20000),                                -- pacientes de teste (id 9 em diante)
       1 + (g % 6),                                    -- 6 médicos
       TIMESTAMP '2024-01-01 07:00' + ((g / 6) * INTERVAL '30 minutes'),
       (ARRAY['realizada','realizada','realizada','cancelada','faltou'])[1 + g % 5],
       200.00
FROM generate_series(1, 200000) AS g;

ANALYZE;   -- atualiza as estatísticas usadas pelo otimizador

-- 2) ANTES dos índices -----------------------------------------
\echo '========== ANTES: Q1 - busca de paciente por e-mail (login / cadastro) =========='
EXPLAIN ANALYZE
SELECT id, nome, telefone FROM pacientes WHERE email = 'paciente15000@teste.com';

\echo '========== ANTES: Q2 - relatório de faltas por período (status + data) =========='
EXPLAIN ANALYZE
SELECT medico_id, COUNT(*) AS faltas
FROM consultas
WHERE status = 'faltou'
  AND data_hora >= '2025-03-01' AND data_hora < '2025-04-01'
GROUP BY medico_id;

\echo '========== ANTES: Q3 - histórico de consultas de um paciente =========='
EXPLAIN ANALYZE
SELECT id, medico_id, data_hora, status
FROM consultas
WHERE paciente_id = 15
ORDER BY data_hora DESC;

-- 3) Criação dos índices ---------------------------------------

-- Índice SIMPLES: busca de paciente por e-mail (tela de login/cadastro)
CREATE INDEX ix_pacientes_email ON pacientes (email);

-- Índice COMPOSTO: relatórios por status e período.
-- A coluna de igualdade (status) vem primeiro e a de intervalo (data_hora) depois.
CREATE INDEX ix_consultas_status_data ON consultas (status, data_hora);

-- Índice COMPOSTO: histórico do paciente já ordenado por data
CREATE INDEX ix_consultas_paciente_data ON consultas (paciente_id, data_hora);

-- Índices nas FKs usadas em JOINs (o PostgreSQL não cria sozinho)
CREATE INDEX ix_medicos_especialidade   ON medicos (especialidade_id);
CREATE INDEX ix_prescricoes_medicamento ON prescricoes (medicamento_id);

ANALYZE;

-- 4) DEPOIS dos índices ----------------------------------------
\echo '========== DEPOIS: Q1 - busca de paciente por e-mail =========='
EXPLAIN ANALYZE
SELECT id, nome, telefone FROM pacientes WHERE email = 'paciente15000@teste.com';

\echo '========== DEPOIS: Q2 - relatório de faltas por período =========='
EXPLAIN ANALYZE
SELECT medico_id, COUNT(*) AS faltas
FROM consultas
WHERE status = 'faltou'
  AND data_hora >= '2025-03-01' AND data_hora < '2025-04-01'
GROUP BY medico_id;

\echo '========== DEPOIS: Q3 - histórico de consultas de um paciente =========='
EXPLAIN ANALYZE
SELECT id, medico_id, data_hora, status
FROM consultas
WHERE paciente_id = 15
ORDER BY data_hora DESC;

-- 5) Custo dos índices: espaço em disco ------------------------
\echo '========== Índices criados e espaço ocupado =========='
SELECT t.relname                                   AS tabela,
       i.relname                                   AS indice,
       pg_size_pretty(pg_relation_size(i.oid))     AS tamanho
FROM pg_index x
JOIN pg_class i ON i.oid = x.indexrelid
JOIN pg_class t ON t.oid = x.indrelid
JOIN pg_namespace n ON n.oid = t.relnamespace
WHERE n.nspname = 'public'
ORDER BY t.relname, i.relname;

SELECT pg_size_pretty(pg_table_size('consultas'))   AS dados_consultas,
       pg_size_pretty(pg_indexes_size('consultas')) AS indices_consultas;
