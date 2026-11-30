# 🎤 Roteiro do Pitch — 3 minutos

**Sistema de Clínica Médica · PostgreSQL** — Lucas Borges Krziminski (RA 022116)

> Dica: deixe aberto o README no GitHub, na seção da Entrega 3, e o arquivo `docs/execucao/05_transacoes.txt` para mostrar se der tempo.

---

## 0:00 – 0:30 · O problema
"Meu projeto é o banco de dados de uma **clínica médica**. O foco é o **agendamento de consultas** e o **prontuário**. Numa clínica, um erro no banco custa caro: o mesmo médico marcado duas vezes no mesmo horário, uma receita gravada pela metade ou dados de saúde vazando. Por isso escolhi o **PostgreSQL**, que garante transações ACID e chaves estrangeiras."

## 0:30 – 1:00 · O modelo
*(mostrar a imagem do modelo lógico)*
"São **7 tabelas normalizadas até a 3FN**. A tabela central é `consultas`, que liga paciente e médico. A receita virou uma tabela associativa, `prescricoes`, com **chave primária composta**, porque guardar vários remédios num campo de texto quebrava a 1FN. Os scripts estão numerados de 01 a 06 e foram executados no PostgreSQL."

## 1:00 – 1:40 · Índices
"Para testar desempenho, gerei **200 mil consultas** e rodei o `EXPLAIN ANALYZE` antes e depois dos índices. O histórico de um paciente caiu de **30 ms para 0,07 ms**: o banco trocou a leitura da tabela inteira (`Seq Scan`) por uma busca no índice. Mas índice tem custo: a tabela de consultas tem **16 MB de dados e 20 MB de índices**. Por isso criei só os índices das consultas mais frequentes."

## 1:40 – 2:20 · Segurança
"Criei **3 usuários** seguindo o **menor privilégio**. O **admin** lê, grava e exclui, mas não pode apagar tabelas. O **analista** só faz `SELECT` e não vê prontuários, porque dado de saúde é sensível pela LGPD. A **aplicação** não pode dar `DELETE`: consulta é cancelada, nunca apagada. Quando o analista tenta apagar uma consulta, o banco responde **`permission denied`**."

## 2:20 – 3:00 · Transações
"A operação crítica é **finalizar um atendimento**: mudar o status, gravar o prontuário e a receita. Ou acontece tudo, ou nada. No teste, coloquei um medicamento que não existe no último passo. O banco deu erro, eu dei **`ROLLBACK`**, e a consulta voltou a ficar 'agendada', sem prontuário. Também testei reagendar para um horário ocupado e finalizar uma consulta cancelada, e nos dois casos o banco desfez tudo. **Integridade garantida pelo próprio banco, não só pela aplicação.** Obrigado!"

---

## ❓ Perguntas prováveis (2 minutos)

| Pergunta | Resposta curta |
|---|---|
| Por que PostgreSQL e não MongoDB? | Os dados são estruturados e muito relacionados (paciente–consulta–médico) e o agendamento exige consistência forte (ACID + FK). MongoDB faria sentido se os dados variassem muito de formato. |
| Por que `consultas.valor` se o médico já tem `valor_consulta`? | É o preço **histórico** daquela consulta. Se o médico reajustar o preço, as consultas antigas não podem mudar. Não é dependência transitiva. |
| Por que o índice composto é `(status, data_hora)` e não o contrário? | A coluna com igualdade (`status = 'faltou'`) vem primeiro e a de intervalo (data) depois. Assim o banco vai direto ao bloco do status e percorre só o período. |
| Por que não indexar todas as colunas? | Cada índice deixa `INSERT`/`UPDATE`/`DELETE` mais lentos e ocupa disco. Na tabela consultas, os índices já são maiores que os dados. |
| Como impedir 2 consultas do mesmo médico no mesmo horário? | Índice único parcial: `UNIQUE (medico_id, data_hora) WHERE status <> 'cancelada'`. Assim um horário cancelado pode ser remarcado. |
| O que acontece se der erro no meio da transação? | O PostgreSQL bloqueia a transação ("current transaction is aborted"). Só sobra o `ROLLBACK`, que desfaz tudo desde o `BEGIN`. |
| Qual a diferença entre o admin e o `postgres`? | O `postgres` é superusuário e pode tudo, inclusive apagar o banco. O `clinica_admin` só mexe nos **dados**: não é dono das tabelas, então não consegue `DROP` nem `TRUNCATE`. |
| As senhas estão no GitHub, isso não é inseguro? | São senhas de ambiente de estudo. Em produção, ficariam num cofre de senhas ou em variáveis de ambiente. |
