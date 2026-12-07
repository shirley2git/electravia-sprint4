/* =====================================================================
   ElectraVia | Equipe DevsDo13 | Fase 4 - Item a
   Script 02 - Consultas (SELECT) que respondem perguntas da ElectraVia
   SGBD: Microsoft SQL Server | Banco: charging_station
   Pre-requisito: executar antes o 01_ajustes_e_insercoes.sql

   As perguntas Q1, Q2 e Q3 sao as perguntas de negocio levantadas na
   Sprint 3. Q4 a Q7 sao perguntas operacionais complementares.
   ===================================================================== */

USE charging_station;
GO

/* ---------------------------------------------------------------------
   Q1) Quais postos e bombas tem maior volume de utilizacao?
       (pergunta de negocio 1 da Sprint 3 - prioriza manutencao e expansao)
   Recursos: JOIN (4 tabelas), filtro, agrupamento, ordenacao
   --------------------------------------------------------------------- */
SELECT
    p.descricao_posto                       AS posto,
    b.codigo_bomba                          AS bomba,
    b.descricao_bomba                       AS tipo_bomba,
    COUNT(a.id_abastecimento)               AS sessoes_concluidas,
    ROUND(SUM(a.quantidade_abastecida), 1)  AS energia_total_kwh,
    SUM(a.valor_pago)                       AS receita_total_rs
FROM abastecimento a
    INNER JOIN bomba_abastecimento b ON b.id_bomba_abastecimento = a.bomba_abastecimento_id_bomba_abastecimento
    INNER JOIN posto_abastecimento p ON p.numero_identificacao_fiscal = b.posto_abastecimento_numero_identificacao_fiscal
    INNER JOIN status s              ON s.id_status = a.status_id_status
WHERE s.codigo = 'CON'                       -- so sessoes concluidas
GROUP BY p.descricao_posto, b.codigo_bomba, b.descricao_bomba
ORDER BY sessoes_concluidas DESC, energia_total_kwh DESC;
GO

/* ---------------------------------------------------------------------
   Q2) Quais sao os horarios de pico e de ociosidade?
       (pergunta de negocio 2 da Sprint 3 - base para preco dinamico)
   Recursos: funcao de data, agrupamento, ordenacao
   --------------------------------------------------------------------- */
SELECT
    DATEPART(HOUR, a.data_inicio)  AS hora_inicio,
    COUNT(*)                       AS sessoes,
    ROUND(SUM(a.quantidade_abastecida), 1) AS energia_kwh
FROM abastecimento a
GROUP BY DATEPART(HOUR, a.data_inicio)
ORDER BY sessoes DESC, hora_inicio;
GO

/* ---------------------------------------------------------------------
   Q3) Qual o perfil de consumo medio por sessao (kWh, R$ e duracao)?
       Separado por tipo de carregador: rapido (DC) x semirrapido (AC).
       (pergunta de negocio 3 da Sprint 3 - fluxo de caixa e compra de energia)
   Recursos: JOIN, CASE, funcoes de agregacao, filtro, agrupamento
   --------------------------------------------------------------------- */
SELECT
    CASE WHEN b.descricao_bomba LIKE 'DC%' THEN 'DC (rapida)' ELSE 'AC (semirrapida)' END AS tipo_carregador,
    COUNT(*)                                                         AS sessoes,
    ROUND(AVG(a.quantidade_abastecida), 1)                           AS energia_media_kwh,
    CAST(AVG(a.valor_pago) AS DECIMAL(10,2))                         AS ticket_medio_rs,
    AVG(DATEDIFF(MINUTE, a.data_inicio, a.data_termino))             AS duracao_media_min
FROM abastecimento a
    INNER JOIN bomba_abastecimento b ON b.id_bomba_abastecimento = a.bomba_abastecimento_id_bomba_abastecimento
WHERE a.status_id_status = 2                 -- 2 = Concluido
GROUP BY CASE WHEN b.descricao_bomba LIKE 'DC%' THEN 'DC (rapida)' ELSE 'AC (semirrapida)' END
ORDER BY ticket_medio_rs DESC;
GO

/* ---------------------------------------------------------------------
   Q4) Quem sao os motoristas que mais recarregam (clientes para fidelizar)?
       Mostra o plano contratado e o veiculo; so quem fez 2+ recargas.
   Recursos: JOIN (4 tabelas), CASE, agrupamento com HAVING, ordenacao
   --------------------------------------------------------------------- */
SELECT
    u.nome_completo                                   AS motorista,
    CASE c.plano_contratado WHEN 1 THEN 'Basico'
                            WHEN 2 THEN 'Plus'
                            WHEN 3 THEN 'Frota' END   AS plano,
    COUNT(a.id_abastecimento)                         AS recargas,
    ROUND(SUM(a.quantidade_abastecida), 1)            AS energia_kwh,
    SUM(a.valor_pago)                                 AS gasto_total_rs
FROM usuario u
    INNER JOIN cadastro c      ON c.usuario_id_usuario = u.id_usuario
    INNER JOIN abastecimento a ON a.usuario_id_usuario = u.id_usuario
WHERE a.status_id_status = 2
GROUP BY u.nome_completo, c.plano_contratado
HAVING COUNT(a.id_abastecimento) >= 2
ORDER BY gasto_total_rs DESC;
GO

/* ---------------------------------------------------------------------
   Q5) Como a receita de novembro/2026 se divide por forma de pagamento?
   Recursos: filtro por periodo, agrupamento, percentual, ordenacao
   --------------------------------------------------------------------- */
SELECT
    RTRIM(a.forma_pagamento)                          AS forma_pagamento,
    COUNT(*)                                          AS transacoes,
    SUM(a.valor_pago)                                 AS receita_rs,
    CAST(100.0 * SUM(a.valor_pago) / SUM(SUM(a.valor_pago)) OVER () AS DECIMAL(5,1)) AS pct_receita
FROM abastecimento a
WHERE a.data_inicio >= '2026-11-01' AND a.data_inicio < '2026-12-01'
  AND a.valor_pago > 0
GROUP BY RTRIM(a.forma_pagamento)
ORDER BY receita_rs DESC;
GO

/* ---------------------------------------------------------------------
   Q6) Quais bombas estao com manutencao atrasada (mais de 180 dias ou
       nunca feita) e quanto foram usadas? Ajuda a priorizar a equipe tecnica.
   Recursos: LEFT JOIN (bombas sem uso tambem aparecem), filtro, ordenacao
   --------------------------------------------------------------------- */
SELECT
    p.descricao_posto                                            AS posto,
    b.codigo_bomba                                               AS bomba,
    CASE b.status_ativo WHEN 1 THEN 'Ativa' ELSE 'Inativa' END   AS situacao,
    b.data_ultima_manutencao,
    DATEDIFF(DAY, b.data_ultima_manutencao, '2026-12-01')        AS dias_sem_manutencao,
    COUNT(a.id_abastecimento)                                    AS sessoes_no_periodo
FROM bomba_abastecimento b
    INNER JOIN posto_abastecimento p ON p.numero_identificacao_fiscal = b.posto_abastecimento_numero_identificacao_fiscal
    LEFT JOIN abastecimento a        ON a.bomba_abastecimento_id_bomba_abastecimento = b.id_bomba_abastecimento
WHERE b.data_ultima_manutencao IS NULL
   OR DATEDIFF(DAY, b.data_ultima_manutencao, '2026-12-01') > 180
GROUP BY p.descricao_posto, b.codigo_bomba, b.status_ativo, b.data_ultima_manutencao
ORDER BY dias_sem_manutencao DESC;
GO

/* ---------------------------------------------------------------------
   Q7) Quais sessoes nao terminaram normalmente (em andamento, canceladas
       ou com falha)? Lista para o suporte acompanhar.
   Recursos: JOIN (6 tabelas), filtro com <>, ordenacao
   --------------------------------------------------------------------- */
SELECT
    a.id_abastecimento,
    s.descricao                      AS status,
    u.nome_completo                  AS motorista,
    v.marca + ' ' + v.modelo         AS veiculo,
    p.descricao_posto + ' / ' + b.codigo_bomba AS local_bomba,
    a.data_inicio,
    a.data_termino,
    a.quantidade_abastecida          AS kwh
FROM abastecimento a
    INNER JOIN status s              ON s.id_status = a.status_id_status
    INNER JOIN usuario u             ON u.id_usuario = a.usuario_id_usuario
    INNER JOIN veiculo v             ON v.id_veiculo = a.id_veiculo
    INNER JOIN bomba_abastecimento b ON b.id_bomba_abastecimento = a.bomba_abastecimento_id_bomba_abastecimento
    INNER JOIN posto_abastecimento p ON p.numero_identificacao_fiscal = b.posto_abastecimento_numero_identificacao_fiscal
WHERE s.codigo <> 'CON'
ORDER BY a.data_inicio DESC;
GO
