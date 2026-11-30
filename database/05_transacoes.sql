-- =============================================================
-- 05_transacoes.sql — Testes de transação (COMMIT e ROLLBACK)
--   psql -U postgres -d clinica_medica -f database/05_transacoes.sql
--
-- Operação crítica da clínica: FINALIZAR UM ATENDIMENTO.
-- São 3 passos que precisam acontecer JUNTOS (atomicidade - ACID):
--   1. mudar o status da consulta para 'realizada'
--   2. registrar o prontuário
--   3. registrar a receita (prescrições)
-- Se qualquer passo falhar, NENHUM pode ficar gravado. Senão teríamos
-- uma consulta "realizada" sem prontuário, ou uma receita pela metade.
-- =============================================================

\set ON_ERROR_STOP off

-- =============================================================
\echo '########## CENÁRIO 1: finalizar atendimento com SUCESSO (COMMIT) ##########'
-- =============================================================
\echo '--- Antes: consulta 4 (João Silva, pediatria)'
SELECT id, status, (SELECT COUNT(*) FROM prontuarios WHERE consulta_id = 4) AS prontuarios
FROM consultas WHERE id = 4;

BEGIN TRANSACTION;

    UPDATE consultas SET status = 'realizada'
    WHERE id = 4 AND status IN ('agendada', 'confirmada');

    INSERT INTO prontuarios (consulta_id, queixa, diagnostico)
    VALUES (4, 'Tosse e coriza há 5 dias', 'Resfriado comum');

    INSERT INTO prescricoes (prontuario_id, medicamento_id, dosagem, posologia, duracao_dias)
    VALUES (currval('prontuarios_id_seq'), 1, '10 gotas', 'de 6 em 6 horas se houver febre', 3);

COMMIT;

\echo '--- Depois do COMMIT: os 3 passos foram gravados'
SELECT c.id, c.status, pr.diagnostico, m.nome AS medicamento
FROM consultas c
JOIN prontuarios  pr ON pr.consulta_id   = c.id
JOIN prescricoes  ps ON ps.prontuario_id = pr.id
JOIN medicamentos m  ON m.id             = ps.medicamento_id
WHERE c.id = 4;

-- =============================================================
\echo ''
\echo '########## CENÁRIO 2: falha no meio da operação -> ROLLBACK ##########'
\echo '(receita com um medicamento que não existe: id 999)'
-- =============================================================
\echo '--- Antes: consulta 8 (Fernanda Lima)'
SELECT id, status, (SELECT COUNT(*) FROM prontuarios WHERE consulta_id = 8) AS prontuarios
FROM consultas WHERE id = 8;

BEGIN TRANSACTION;

    UPDATE consultas SET status = 'realizada'
    WHERE id = 8 AND status IN ('agendada', 'confirmada');               -- passo 1: OK

    INSERT INTO prontuarios (consulta_id, queixa, diagnostico)
    VALUES (8, 'Dor de estômago', 'Gastrite');                           -- passo 2: OK

    INSERT INTO prescricoes (prontuario_id, medicamento_id, dosagem, posologia, duracao_dias)
    VALUES (currval('prontuarios_id_seq'), 999, '1 cápsula', '1 vez ao dia', 30);  -- passo 3: ERRO (FK)

    \echo '--- Depois do erro, o PostgreSQL bloqueia a transação:'
    SELECT 'qualquer comando agora falha';

ROLLBACK;

\echo '--- Depois do ROLLBACK: os passos 1 e 2 também foram desfeitos'
SELECT id, status, (SELECT COUNT(*) FROM prontuarios WHERE consulta_id = 8) AS prontuarios
FROM consultas WHERE id = 8;

-- =============================================================
\echo ''
\echo '########## CENÁRIO 3: regra de negócio violada -> ROLLBACK ##########'
\echo '(equivalente a "debitar sem saldo": finalizar uma consulta CANCELADA)'
-- =============================================================
\echo '--- Antes: consulta 9 (Juliana Martins)'
SELECT id, status, (SELECT COUNT(*) FROM prontuarios WHERE consulta_id = 9) AS prontuarios
FROM consultas WHERE id = 9;

BEGIN TRANSACTION;

    INSERT INTO prontuarios (consulta_id, queixa, diagnostico)
    VALUES (9, 'Acne', 'Acne vulgar');                                   -- passo 1: OK

    DO $$
    DECLARE
        v_status TEXT;
    BEGIN
        SELECT status INTO v_status FROM consultas WHERE id = 9 FOR UPDATE;
        IF v_status NOT IN ('agendada', 'confirmada') THEN
            RAISE EXCEPTION 'Consulta 9 não pode ser finalizada: status atual = %', v_status;
        END IF;
        UPDATE consultas SET status = 'realizada' WHERE id = 9;
    END $$;                                                              -- passo 2: ERRO (regra)

ROLLBACK;

\echo '--- Depois do ROLLBACK: o prontuário do passo 1 NÃO ficou gravado'
SELECT id, status, (SELECT COUNT(*) FROM prontuarios WHERE consulta_id = 9) AS prontuarios
FROM consultas WHERE id = 9;

-- =============================================================
\echo ''
\echo '########## CENÁRIO 4: reagendamento para horário ocupado -> ROLLBACK ##########'
\echo '(cancelar a consulta antiga + marcar a nova: as duas coisas ou nenhuma)'
-- =============================================================
\echo '--- Antes: consulta 2 (Carlos, Dr. Bruno, 03/12 14h)'
SELECT id, medico_id, data_hora, status FROM consultas WHERE id = 2;

BEGIN TRANSACTION;

    UPDATE consultas SET status = 'cancelada' WHERE id = 2;              -- passo 1: OK

    INSERT INTO consultas (paciente_id, medico_id, data_hora, valor)
    VALUES (1, 2, '2026-12-01 16:00', 350.00);                           -- passo 2: ERRO (Dr. Bruno já tem consulta nesse horário)

ROLLBACK;

\echo '--- Depois do ROLLBACK: a consulta antiga continua agendada (o paciente não ficou sem horário)'
SELECT id, medico_id, data_hora, status FROM consultas WHERE id = 2;

-- =============================================================
\echo ''
\echo '########## CENÁRIO 5: ROLLBACK manual após um UPDATE errado ##########'
\echo '(a recepcionista queria cancelar só a agenda do Dr. Diego em 05/12, mas esqueceu o filtro do médico)'
-- =============================================================
\echo '--- Antes: consultas do dia 05/12'
SELECT id, medico_id, status FROM consultas WHERE data_hora::date = '2026-12-05' ORDER BY id;

BEGIN TRANSACTION;

    UPDATE consultas SET status = 'cancelada'
    WHERE data_hora::date = '2026-12-05';          -- faltou: AND medico_id = 6

    \echo '--- Dentro da transação: TODAS foram canceladas (erro percebido!)'
    SELECT id, medico_id, status FROM consultas WHERE data_hora::date = '2026-12-05' ORDER BY id;

ROLLBACK;

\echo '--- Depois do ROLLBACK: dados voltaram ao estado original'
SELECT id, medico_id, status FROM consultas WHERE data_hora::date = '2026-12-05' ORDER BY id;
