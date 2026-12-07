/* =====================================================================
   ElectraVia | Equipe DevsDo13 | Fase 4 - Item a
   Script 03 - Importacao do dataset publico tratado (recargas_tratado.csv)
   SGBD: Microsoft SQL Server | Banco: charging_station

   Fonte: "Electric Vehicle Charging Dataset" - 3.395 sessoes reais de recarga
   em 105 estacoes de 25 locais de um programa de recarga corporativo (EUA).
   Harvard Dataverse, doi:10.7910/DVN/NFPQLW (tambem no Kaggle). Licenca CC0.
   O tratamento (duplicados, ausentes, formatos) esta em dados/tratamento_dataset.py
   e o registro do que foi feito em dados/tratamento_log.txt.

   Por que uma tabela separada? As estacoes do dataset nao sao eletropostos da
   ElectraVia (nao tem CNPJ, endereco, bomba cadastrada). Misturar esses dados
   nas tabelas operacionais quebraria as chaves estrangeiras. A tabela
   recarga_dataset serve de base historica para analise.
   ===================================================================== */

USE charging_station;
GO

IF OBJECT_ID('recarga_dataset', 'U') IS NOT NULL
    DROP TABLE recarga_dataset;
GO

CREATE TABLE recarga_dataset (
    id_sessao         BIGINT        NOT NULL,
    id_usuario        BIGINT        NOT NULL,
    id_estacao        INTEGER       NOT NULL,
    id_local          INTEGER       NOT NULL,
    data_inicio       DATETIME      NOT NULL,
    data_termino      DATETIME      NOT NULL,
    hora_inicio       TINYINT       NOT NULL,
    hora_termino      TINYINT       NOT NULL,
    dia_semana        CHAR(3)       NOT NULL,
    duracao_horas     DECIMAL(6,3)  NOT NULL,
    energia_kwh       DECIMAL(7,2)  NOT NULL,
    valor_usd         DECIMAL(7,2)  NOT NULL,
    plataforma        VARCHAR(10)   NOT NULL,
    distancia_milhas  DECIMAL(7,2)  NULL,      -- ausente quando o motorista nao informou o CEP
    tipo_instalacao   VARCHAR(30)   NOT NULL,
    CONSTRAINT recarga_dataset_PK PRIMARY KEY (id_sessao),
    CONSTRAINT recarga_dataset_horas_CK CHECK (hora_inicio BETWEEN 0 AND 23 AND hora_termino BETWEEN 0 AND 23),
    CONSTRAINT recarga_dataset_valores_CK CHECK (energia_kwh > 0 AND valor_usd >= 0 AND duracao_horas > 0),
    CONSTRAINT recarga_dataset_datas_CK CHECK (data_termino > data_inicio)
);
GO

/* ---------------------------------------------------------------------
   IMPORTACAO
   Ajuste o caminho abaixo para onde o arquivo esta na sua maquina.
   (Alternativa sem codigo: no SSMS, botao direito no banco >
    Tasks > Import Flat File... e escolha recargas_tratado.csv)
   --------------------------------------------------------------------- */
BULK INSERT recarga_dataset
FROM 'C:\electravia\dados\recargas_tratado.csv'
WITH (
    FORMAT          = 'CSV',
    FIRSTROW        = 2,          -- pula o cabecalho
    FIELDTERMINATOR = ',',
    ROWTERMINATOR   = '0x0a',
    CODEPAGE        = '65001',    -- UTF-8
    KEEPNULLS                     -- campo vazio vira NULL (distancia ausente)
);
GO

-- Conferencia: deve bater com o numero de linhas do CSV tratado
SELECT COUNT(*) AS linhas_importadas,
       MIN(data_inicio) AS primeira_sessao,
       MAX(data_inicio) AS ultima_sessao
FROM recarga_dataset;
GO

/* ---------------------------------------------------------------------
   CONSULTAS SOBRE O DATASET REAL
   --------------------------------------------------------------------- */

-- D1) Horario de pico real: em que hora mais recargas comecam?
SELECT hora_inicio,
       COUNT(*)                          AS sessoes,
       CAST(AVG(energia_kwh) AS DECIMAL(6,2)) AS energia_media_kwh
FROM recarga_dataset
GROUP BY hora_inicio
ORDER BY sessoes DESC;
GO

-- D2) As 10 estacoes mais utilizadas e a energia que entregaram
SELECT TOP 10
       id_estacao,
       id_local,
       COUNT(*)                                  AS sessoes,
       CAST(SUM(energia_kwh) AS DECIMAL(10,1))   AS energia_total_kwh,
       CAST(AVG(duracao_horas) AS DECIMAL(5,2))  AS duracao_media_h
FROM recarga_dataset
GROUP BY id_estacao, id_local
ORDER BY sessoes DESC;
GO

-- D3) Perfil medio da sessao por dia da semana (so dias com 30+ sessoes)
SELECT dia_semana,
       COUNT(*)                                  AS sessoes,
       CAST(AVG(energia_kwh) AS DECIMAL(6,2))    AS energia_media_kwh,
       CAST(AVG(duracao_horas) AS DECIMAL(5,2))  AS duracao_media_h,
       CAST(AVG(valor_usd) AS DECIMAL(6,2))      AS valor_medio_usd
FROM recarga_dataset
GROUP BY dia_semana
HAVING COUNT(*) >= 30
ORDER BY sessoes DESC;
GO

-- D4) Quanto da receita vem de sessoes pagas, por tipo de instalacao
SELECT tipo_instalacao,
       COUNT(*)                                                   AS sessoes,
       SUM(CASE WHEN valor_usd = 0 THEN 1 ELSE 0 END)             AS sessoes_gratuitas,
       CAST(SUM(valor_usd) AS DECIMAL(10,2))                      AS receita_usd
FROM recarga_dataset
GROUP BY tipo_instalacao
ORDER BY receita_usd DESC;
GO
