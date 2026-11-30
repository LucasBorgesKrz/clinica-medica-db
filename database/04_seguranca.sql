-- =============================================================
-- 04_seguranca.sql — Usuários, papéis e permissões
--   psql -U postgres -d clinica_medica -f database/04_seguranca.sql
--
-- Princípio do menor privilégio: cada usuário recebe SOMENTE o que
-- precisa para o seu trabalho. Nenhum deles é superusuário nem dono
-- das tabelas (não podem apagar/alterar a estrutura do banco).
--
-- ATENÇÃO: as senhas abaixo são apenas para ambiente de estudo.
-- Em produção, use senhas fortes guardadas fora do código (cofre de
-- senhas / variáveis de ambiente).
-- =============================================================

\set ON_ERROR_STOP off

-- 0) Permite rodar o script mais de uma vez --------------------
DO $$
DECLARE r TEXT;
BEGIN
    FOREACH r IN ARRAY ARRAY['clinica_admin', 'clinica_analista', 'clinica_app'] LOOP
        IF EXISTS (SELECT 1 FROM pg_roles WHERE rolname = r) THEN
            EXECUTE format('DROP OWNED BY %I', r);   -- remove permissões antigas
            EXECUTE format('DROP ROLE %I', r);
        END IF;
    END LOOP;
END $$;

-- 1) Criação dos usuários --------------------------------------
CREATE ROLE clinica_admin    LOGIN PASSWORD 'Admin@Clinica2026';     -- gestor do sistema
CREATE ROLE clinica_analista LOGIN PASSWORD 'Analista@Clinica2026';  -- relatórios / BI
CREATE ROLE clinica_app      LOGIN PASSWORD 'App@Clinica2026';       -- usado pela aplicação

-- 2) Ninguém entra no banco por padrão (PUBLIC = todos os usuários)
REVOKE ALL ON DATABASE clinica_medica FROM PUBLIC;
REVOKE ALL ON SCHEMA public FROM PUBLIC;

GRANT CONNECT ON DATABASE clinica_medica TO clinica_admin, clinica_analista, clinica_app;
GRANT USAGE   ON SCHEMA public           TO clinica_admin, clinica_analista, clinica_app;

-- 3) ADMIN: leitura, escrita e exclusão em todas as tabelas ----
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES    IN SCHEMA public TO clinica_admin;
GRANT USAGE, SELECT                  ON ALL SEQUENCES IN SCHEMA public TO clinica_admin;

-- 4) ANALISTA: somente leitura (SELECT) ------------------------
-- Prontuários e prescrições são dados de saúde (dado sensível pela LGPD),
-- então o analista NÃO tem acesso a eles.
GRANT SELECT ON especialidades, medicos, pacientes, consultas, medicamentos TO clinica_analista;

-- 5) APLICAÇÃO: lê, insere e atualiza, mas NÃO exclui ----------
-- Consultas nunca são apagadas: são canceladas (status = 'cancelada').
GRANT SELECT, INSERT, UPDATE ON ALL TABLES    IN SCHEMA public TO clinica_app;
GRANT USAGE, SELECT          ON ALL SEQUENCES IN SCHEMA public TO clinica_app;

-- 6) Resumo das permissões -------------------------------------
\echo '========== Permissões concedidas por usuário =========='
SELECT grantee                                         AS usuario,
       table_name                                      AS tabela,
       string_agg(privilege_type, ', ' ORDER BY privilege_type) AS permissoes
FROM information_schema.role_table_grants
WHERE grantee IN ('clinica_admin', 'clinica_analista', 'clinica_app')
GROUP BY grantee, table_name
ORDER BY grantee, table_name;

-- =============================================================
-- 7) DEMONSTRAÇÃO
-- SET ROLE faz a sessão agir com as permissões de outro usuário
-- (equivale a conectar com: psql -U clinica_analista -d clinica_medica)
-- =============================================================

\echo ''
\echo '########## USUÁRIO ANALISTA (somente leitura) ##########'
SET ROLE clinica_analista;
SELECT current_user AS conectado_como;

\echo '--- Analista LÊ dados: permitido'
SELECT status, COUNT(*) AS total FROM consultas GROUP BY status ORDER BY status;

\echo '--- Analista tenta APAGAR uma consulta: deve dar ERRO de permissão'
DELETE FROM consultas WHERE id = 9;

\echo '--- Analista tenta ALTERAR o valor de um médico: deve dar ERRO'
UPDATE medicos SET valor_consulta = 0 WHERE id = 1;

\echo '--- Analista tenta INSERIR um paciente: deve dar ERRO'
INSERT INTO pacientes (nome, cpf, data_nascimento, telefone)
VALUES ('Invasor', '00000000000', '1990-01-01', '000');

\echo '--- Analista tenta LER prontuários (dado sensível): deve dar ERRO'
SELECT * FROM prontuarios LIMIT 1;

RESET ROLE;

\echo ''
\echo '########## USUÁRIO DA APLICAÇÃO (sem DELETE) ##########'
SET ROLE clinica_app;
SELECT current_user AS conectado_como;

\echo '--- App cancela uma consulta (UPDATE): permitido'
UPDATE consultas SET status = 'cancelada' WHERE id = 10;

\echo '--- App tenta APAGAR a consulta: deve dar ERRO'
DELETE FROM consultas WHERE id = 10;

RESET ROLE;
UPDATE consultas SET status = 'agendada' WHERE id = 10;   -- desfaz o teste (como postgres)

\echo ''
\echo '########## USUÁRIO ADMIN (leitura, escrita e exclusão) ##########'
SET ROLE clinica_admin;
SELECT current_user AS conectado_como;

\echo '--- Admin insere, altera e exclui um medicamento: permitido'
INSERT INTO medicamentos (nome, principio_ativo, apresentacao)
VALUES ('Paracetamol', 'Paracetamol', 'comprimido 750 mg');
UPDATE medicamentos SET apresentacao = 'comprimido 500 mg' WHERE nome = 'Paracetamol';
DELETE FROM medicamentos WHERE nome = 'Paracetamol';

\echo '--- Admin tenta APAGAR A TABELA inteira: deve dar ERRO (não é dono)'
DROP TABLE consultas;

\echo '--- Admin tenta TRUNCATE (esvaziar a tabela): deve dar ERRO'
TRUNCATE TABLE pacientes;

RESET ROLE;
SELECT current_user AS de_volta_como;
