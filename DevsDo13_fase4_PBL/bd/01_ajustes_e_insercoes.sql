/* =====================================================================
   ElectraVia | Equipe DevsDo13 | Fase 4 - Item a
   Script 01 - Ajustes no DDL da Sprint 3 + carga de dados de exemplo
   SGBD: Microsoft SQL Server (mesmo banco charging_station da Sprint 3)
   Ordem de execucao:
     1) electravia_ddl_sprint3.sql   (Sprint 3, cria o banco e as tabelas)
     2) 01_ajustes_e_insercoes.sql    (este arquivo)
     3) 02_consultas.sql
     4) 03_importacao_dataset.sql
   ===================================================================== */

USE charging_station;
GO

/* ---------------------------------------------------------------------
   AJUSTES NO DDL (descobertos ao popular o banco)
   --------------------------------------------------------------------- */

-- 1) O indice unico abastecimento__IDX (gerado pelo Data Modeler) permitia
--    apenas UM abastecimento por bomba em toda a historia do sistema.
--    Uma bomba precisa registrar varias sessoes, entao trocamos o indice
--    unico por um indice comum (continua acelerando buscas por bomba).
DROP INDEX abastecimento__IDX ON abastecimento;
GO
CREATE NONCLUSTERED INDEX abastecimento_bomba_IDX
    ON abastecimento (bomba_abastecimento_id_bomba_abastecimento);
GO

-- 2) Telefones com DDD tem 11 digitos (ex.: 11987654321) e nao cabem em
--    INTEGER (limite 2.147.483.647). Ampliamos a coluna para BIGINT.
ALTER TABLE cadastro ALTER COLUMN telefone BIGINT NOT NULL;
GO

-- 3) A coluna id_veiculo de abastecimento passa a referenciar veiculo,
--    garantindo que so se abasteca um veiculo que existe.
ALTER TABLE abastecimento
    ADD CONSTRAINT abastecimento_veiculo_FK FOREIGN KEY (id_veiculo)
    REFERENCES veiculo (id_veiculo);
GO

-- 4) Regras de negocio como restricoes CHECK: nao existe recarga com
--    energia ou valor negativo, e o termino nao pode ser antes do inicio.
ALTER TABLE abastecimento ADD CONSTRAINT abastecimento_valores_CK
    CHECK (quantidade_abastecida >= 0 AND valor_kw > 0 AND valor_pago >= 0);
ALTER TABLE abastecimento ADD CONSTRAINT abastecimento_datas_CK
    CHECK (data_termino IS NULL OR data_termino >= data_inicio);
ALTER TABLE bomba_abastecimento ADD CONSTRAINT bomba_capacidade_CK
    CHECK (capacidade > 0);
GO

/* ---------------------------------------------------------------------
   CARGA DE DADOS DE EXEMPLO
   A ordem respeita as chaves estrangeiras: primeiro as tabelas
   "independentes" (status, endereco, veiculo), depois as que dependem delas.
   --------------------------------------------------------------------- */

-- STATUS de uma sessao de recarga
INSERT INTO status (id_status, usuario_criacao, status_ativo, codigo, descricao) VALUES
(1, 'sistema', 1, 'AND', 'Em andamento'),
(2, 'sistema', 1, 'CON', 'Concluido'),
(3, 'sistema', 1, 'CAN', 'Cancelado pelo usuario'),
(4, 'sistema', 1, 'FAL', 'Interrompido por falha');
GO

-- ENDERECOS: 1 a 4 sao dos postos, 5 a 12 sao dos motoristas
INSERT INTO endereco (id_endereco, codigo_postal, usuario_criacao, status_ativo, numero_endereco, complemento_endereco, tipo_local, pais, estado) VALUES
(1,  '01310-100', 'sistema', 1, 1578, NULL,      'COMERCIAL',   'Brasil', 'SP'),
(2,  '05422-001', 'sistema', 1, 2232, 'Loja 3',  'COMERCIAL',   'Brasil', 'SP'),
(3,  '13010-111', 'sistema', 1,  455, NULL,      'COMERCIAL',   'Brasil', 'SP'),
(4,  '11060-001', 'sistema', 1,  120, 'Box 2',   'COMERCIAL',   'Brasil', 'SP'),
(5,  '04538-132', 'sistema', 1,  310, 'Ap 82',   'RESIDENCIAL', 'Brasil', 'SP'),
(6,  '05015-010', 'sistema', 1,   97, NULL,      'RESIDENCIAL', 'Brasil', 'SP'),
(7,  '13025-320', 'sistema', 1, 1200, 'Ap 14',   'RESIDENCIAL', 'Brasil', 'SP'),
(8,  '04101-300', 'sistema', 1,   45, NULL,      'RESIDENCIAL', 'Brasil', 'SP'),
(9,  '11045-500', 'sistema', 1,  880, 'Ap 301',  'RESIDENCIAL', 'Brasil', 'SP'),
(10, '02012-000', 'sistema', 1,   12, NULL,      'RESIDENCIAL', 'Brasil', 'SP'),
(11, '06454-000', 'sistema', 1, 2000, 'Sala 5',  'COMERCIAL',   'Brasil', 'SP'),
(12, '01452-002', 'sistema', 1,  640, 'Ap 11',   'RESIDENCIAL', 'Brasil', 'SP');
GO

-- POSTOS (eletropostos) da rede ElectraVia - PK e o CNPJ numerico
INSERT INTO posto_abastecimento (numero_identificacao_fiscal, endereco_id_endereco, usuario_criacao, status_ativo, codigo_posto, descricao_posto) VALUES
(12345678000101, 1, 'sistema', 1, 'EV-SP-PAU', 'ElectraVia Paulista'),
(12345678000202, 2, 'sistema', 1, 'EV-SP-PIN', 'ElectraVia Pinheiros'),
(12345678000303, 3, 'sistema', 1, 'EV-CPS-CEN', 'ElectraVia Campinas Centro'),
(12345678000404, 4, 'sistema', 1, 'EV-STS-ORL', 'ElectraVia Santos Orla');
GO

-- BOMBAS (carregadores). Capacidade em kW. DC = rapida, AC = semirrapida.
-- A bomba 10 esta inativa (em manutencao) para testar as consultas.
INSERT INTO bomba_abastecimento (id_bomba_abastecimento, posto_abastecimento_numero_identificacao_fiscal, codigo_bomba, usuario_criacao, status_ativo, descricao_bomba, capacidade, data_ultima_manutencao) VALUES
(1,  12345678000101, 'PAU-01', 'sistema', 1, 'DC rapida CCS2 150 kW',   150.0, '2026-08-10'),
(2,  12345678000101, 'PAU-02', 'sistema', 1, 'DC rapida CCS2 150 kW',   150.0, '2026-10-02'),
(3,  12345678000101, 'PAU-03', 'sistema', 1, 'AC Tipo 2 22 kW',          22.0, '2026-03-15'),
(4,  12345678000202, 'PIN-01', 'sistema', 1, 'DC rapida CCS2 60 kW',     60.0, '2026-09-20'),
(5,  12345678000202, 'PIN-02', 'sistema', 1, 'AC Tipo 2 22 kW',          22.0, '2026-01-30'),
(6,  12345678000202, 'PIN-03', 'sistema', 1, 'AC Tipo 2 22 kW',          22.0, '2026-07-18'),
(7,  12345678000303, 'CPS-01', 'sistema', 1, 'DC rapida CCS2 120 kW',   120.0, '2026-06-05'),
(8,  12345678000303, 'CPS-02', 'sistema', 1, 'AC Tipo 2 22 kW',          22.0, '2026-02-11'),
(9,  12345678000404, 'STS-01', 'sistema', 1, 'DC rapida CCS2 60 kW',     60.0, '2026-10-25'),
(10, 12345678000404, 'STS-02', 'sistema', 0, 'AC Tipo 2 7,4 kW',          7.4, NULL);
GO

-- USUARIOS (motoristas) - dados ficticios
INSERT INTO usuario (id_usuario, endereco_id_endereco, usuario_criacao, status_ativo, nome_completo) VALUES
(1, 5,  'sistema', 1, 'Ana Beatriz Moura'),
(2, 6,  'sistema', 1, 'Carlos Eduardo Lima'),
(3, 7,  'sistema', 1, 'Fernanda Rocha Prado'),
(4, 8,  'sistema', 1, 'Rafael Nogueira Dias'),
(5, 9,  'sistema', 1, 'Juliana Costa Mendes'),
(6, 10, 'sistema', 1, 'Thiago Alves Ribeiro'),
(7, 12, 'sistema', 1, 'Patricia Gomes Teixeira'),
(8, 11, 'sistema', 1, 'Frota Verde Logistica Ltda');
GO

-- CADASTRO (conta na plataforma). plano_contratado: 1=Basico, 2=Plus, 3=Frota
INSERT INTO cadastro (id_cadastro, usuario_id_usuario, usuario_criacao, status_ativo, email, telefone, plano_contratado) VALUES
(1, 1, 'sistema', 1, 'ana.moura@email.com',        11987650001, 1),
(2, 2, 'sistema', 1, 'carlos.lima@email.com',      11987650002, 2),
(3, 3, 'sistema', 1, 'fernanda.prado@email.com',   19987650003, 1),
(4, 4, 'sistema', 1, 'rafael.dias@email.com',      11987650004, 2),
(5, 5, 'sistema', 1, 'juliana.mendes@email.com',   13987650005, 1),
(6, 6, 'sistema', 1, 'thiago.ribeiro@email.com',   11987650006, 1),
(7, 7, 'sistema', 1, 'patricia.teixeira@email.com',11987650007, 2),
(8, 8, 'sistema', 1, 'frota@frotaverde.com.br',    11333350008, 3);
GO

-- DOCUMENTOS de identificacao (CPF/CNPJ ficticios)
INSERT INTO documento_identificacao (id_documento, usuario_id_usuario, usuario_criacao, status_ativo, codigo, descricao, tipo_documento, pais_origem, estado_origem) VALUES
(1, 1, 'sistema', 1, '111.222.333-01',     'CPF do titular',  'CPF',  'Brasil', 'SP'),
(2, 2, 'sistema', 1, '111.222.333-02',     'CPF do titular',  'CPF',  'Brasil', 'SP'),
(3, 3, 'sistema', 1, '111.222.333-03',     'CPF do titular',  'CPF',  'Brasil', 'SP'),
(4, 4, 'sistema', 1, '111.222.333-04',     'CPF do titular',  'CPF',  'Brasil', 'SP'),
(5, 5, 'sistema', 1, '111.222.333-05',     'CPF do titular',  'CPF',  'Brasil', 'SP'),
(6, 6, 'sistema', 1, '111.222.333-06',     'CPF do titular',  'CPF',  'Brasil', 'SP'),
(7, 7, 'sistema', 1, '111.222.333-07',     'CPF do titular',  'CPF',  'Brasil', 'SP'),
(8, 8, 'sistema', 1, '98.765.432/0001-08', 'CNPJ da empresa', 'CNPJ', 'Brasil', 'SP');
GO

-- VEICULOS. tipo: BEV (100% eletrico) ou PHEV (hibrido plug-in)
INSERT INTO veiculo (id_veiculo, usuario_criacao, status_ativo, marca, modelo, ano_fabricacao, tipo, documento, codigo_identificador) VALUES
(1, 'sistema', 1, 'BYD',       'Dolphin Mini', '2025-01-01', 'BEV',  '01234567801', 'FBR1A23'),
(2, 'sistema', 1, 'BYD',       'Seal',         '2024-01-01', 'BEV',  '01234567802', 'GHT4B56'),
(3, 'sistema', 1, 'Renault',   'Kwid E-Tech',  '2024-01-01', 'BEV',  '01234567803', 'CPS7C89'),
(4, 'sistema', 1, 'Volvo',     'EX30',         '2025-01-01', 'BEV',  '01234567804', 'RFD2D34'),
(5, 'sistema', 1, 'BYD',       'Song Plus',    '2024-01-01', 'PHEV', '01234567805', 'STS5E67'),
(6, 'sistema', 1, 'GWM',       'Ora 03',       '2025-01-01', 'BEV',  '01234567806', 'TAR8F90'),
(7, 'sistema', 1, 'Peugeot',   'e-2008',       '2023-01-01', 'BEV',  '01234567807', 'PGT3G12'),
(8, 'sistema', 1, 'BYD',       'eT3 (furgao)', '2025-01-01', 'BEV',  '01234567808', 'FVL6H45'),
(9, 'sistema', 1, 'JAC',       'iEV1200T',     '2024-01-01', 'BEV',  '01234567809', 'FVL9J78');
GO

-- POSSUIR (entidade associativa usuario x veiculo). A frota tem 2 veiculos.
INSERT INTO possuir (usuario_id_usuario, veiculo_id_veiculo) VALUES
(1, 1), (2, 2), (3, 3), (4, 4), (5, 5), (6, 6), (7, 7), (8, 8), (8, 9);
GO

-- ABASTECIMENTOS (sessoes de recarga) de novembro/2026.
-- quantidade_abastecida em kWh | valor_kw = preco do kWh (R$) | valor_pago = kWh x preco
-- Ha uma sessao em andamento (sem termino), uma cancelada e uma com falha.
INSERT INTO abastecimento (id_abastecimento, usuario_id_usuario, id_veiculo, bomba_abastecimento_id_bomba_abastecimento, status_id_status, usuario_criacao, data_inicio, data_termino, quantidade_abastecida, valor_kw, valor_pago, forma_pagamento) VALUES
(1, 5, 5, 6, 2, 'sistema', '2026-11-01 19:10', '2026-11-01 22:10', 26.4, 1.49, 39.34, 'PIX'),
(2, 2, 2, 8, 2, 'sistema', '2026-11-02 09:05', '2026-11-02 10:30', 14.8, 1.39, 20.57, 'CARTEIRA_APP'),
(3, 6, 6, 7, 2, 'sistema', '2026-11-02 09:45', '2026-11-02 10:13', 26.5, 2.19, 58.03, 'CARTAO_DEBITO'),
(4, 7, 7, 7, 2, 'sistema', '2026-11-02 10:55', '2026-11-02 11:40', 41.5, 2.19, 90.88, 'CARTAO_DEBITO'),
(5, 2, 2, 2, 2, 'sistema', '2026-11-02 19:40', '2026-11-02 20:37', 45.6, 2.29, 104.42, 'CARTAO_CREDITO'),
(6, 8, 8, 7, 2, 'sistema', '2026-11-04 19:10', '2026-11-04 19:44', 29.2, 2.19, 63.95, 'CARTEIRA_APP'),
(7, 2, 2, 3, 2, 'sistema', '2026-11-05 10:35', '2026-11-05 12:56', 20.1, 1.49, 29.95, 'CARTAO_CREDITO'),
(8, 2, 2, 1, 2, 'sistema', '2026-11-08 17:40', '2026-11-08 18:21', 47.9, 2.29, 109.69, 'CARTAO_CREDITO'),
(9, 4, 4, 4, 2, 'sistema', '2026-11-10 13:10', '2026-11-10 13:56', 39.2, 1.99, 78.01, 'CARTEIRA_APP'),
(10, 8, 8, 1, 2, 'sistema', '2026-11-11 12:35', '2026-11-11 13:15', 40.5, 2.29, 92.75, 'CARTEIRA_APP'),
(11, 2, 2, 3, 2, 'sistema', '2026-11-11 19:35', '2026-11-11 20:40', 9.9, 1.49, 14.75, 'PIX'),
(12, 3, 3, 1, 4, 'sistema', '2026-11-12 20:35', '2026-11-12 20:43', 8.3, 2.29, 19.01, 'CARTEIRA_APP'),
(13, 4, 4, 7, 2, 'sistema', '2026-11-15 18:00', '2026-11-15 18:39', 39.4, 2.19, 86.29, 'CARTAO_DEBITO'),
(14, 7, 7, 1, 2, 'sistema', '2026-11-16 22:30', '2026-11-16 23:09', 33.0, 2.29, 75.57, 'CARTEIRA_APP'),
(15, 5, 5, 1, 2, 'sistema', '2026-11-18 18:20', '2026-11-18 18:56', 24.9, 2.29, 57.02, 'PIX'),
(16, 4, 4, 3, 2, 'sistema', '2026-11-18 20:15', '2026-11-18 22:56', 24.9, 1.49, 37.10, 'CARTAO_CREDITO'),
(17, 2, 2, 8, 2, 'sistema', '2026-11-19 15:55', '2026-11-19 17:09', 9.7, 1.39, 13.48, 'CARTAO_DEBITO'),
(18, 2, 2, 2, 2, 'sistema', '2026-11-19 17:25', '2026-11-19 18:09', 47.5, 2.29, 108.78, 'CARTEIRA_APP'),
(19, 6, 6, 2, 2, 'sistema', '2026-11-20 18:55', '2026-11-20 19:30', 36.8, 2.29, 84.27, 'CARTAO_CREDITO'),
(20, 7, 7, 1, 2, 'sistema', '2026-11-21 20:30', '2026-11-21 20:55', 22.1, 2.29, 50.61, 'PIX'),
(21, 8, 8, 8, 2, 'sistema', '2026-11-22 12:05', '2026-11-22 14:31', 18.5, 1.39, 25.71, 'CARTAO_DEBITO'),
(22, 2, 2, 5, 2, 'sistema', '2026-11-22 12:15', '2026-11-22 15:31', 22.1, 1.49, 32.93, 'PIX'),
(23, 2, 2, 1, 2, 'sistema', '2026-11-22 22:05', '2026-11-22 23:09', 51.7, 2.29, 118.39, 'CARTEIRA_APP'),
(24, 2, 2, 1, 2, 'sistema', '2026-11-23 18:05', '2026-11-23 18:50', 55.0, 2.29, 125.95, 'CARTEIRA_APP'),
(25, 3, 3, 3, 2, 'sistema', '2026-11-25 22:45', '2026-11-26 01:59', 29.6, 1.49, 44.10, 'CARTEIRA_APP'),
(26, 1, 1, 1, 2, 'sistema', '2026-11-26 08:25', '2026-11-26 08:49', 27.5, 2.29, 62.98, 'CARTAO_CREDITO'),
(27, 8, 8, 1, 2, 'sistema', '2026-11-26 18:35', '2026-11-26 19:11', 46.6, 2.29, 106.71, 'CARTAO_DEBITO'),
(28, 7, 7, 9, 2, 'sistema', '2026-11-27 18:50', '2026-11-27 19:28', 25.1, 1.99, 49.95, 'CARTAO_DEBITO'),
(29, 2, 2, 7, 3, 'sistema', '2026-11-27 20:50', '2026-11-27 20:53', 0.0, 2.19, 0.00, 'CARTAO_DEBITO'),
(30, 3, 3, 9, 2, 'sistema', '2026-11-28 19:30', '2026-11-28 19:54', 27.2, 1.99, 54.13, 'CARTEIRA_APP'),
(31, 8, 9, 1, 2, 'sistema', '2026-11-28 19:40', '2026-11-28 20:38', 45.6, 2.29, 104.42, 'CARTAO_CREDITO'),
(32, 1, 1, 3, 1, 'sistema', '2026-11-30 19:40', NULL, 0.0, 1.49, 0.00, 'CARTAO_DEBITO');
GO

-- ABASTECIMENTO_VEICULO (entidade associativa abastecimento x veiculo)
INSERT INTO abastecimento_veiculo (id_abastecimento_veiculo, veiculo_id_veiculo, abastecimento_id_abastecimento, usuario_criacao, status_ativo) VALUES
(1, 5, 1, 'sistema', 1),
(2, 2, 2, 'sistema', 1),
(3, 6, 3, 'sistema', 1),
(4, 7, 4, 'sistema', 1),
(5, 2, 5, 'sistema', 1),
(6, 8, 6, 'sistema', 1),
(7, 2, 7, 'sistema', 1),
(8, 2, 8, 'sistema', 1),
(9, 4, 9, 'sistema', 1),
(10, 8, 10, 'sistema', 1),
(11, 2, 11, 'sistema', 1),
(12, 3, 12, 'sistema', 1),
(13, 4, 13, 'sistema', 1),
(14, 7, 14, 'sistema', 1),
(15, 5, 15, 'sistema', 1),
(16, 4, 16, 'sistema', 1),
(17, 2, 17, 'sistema', 1),
(18, 2, 18, 'sistema', 1),
(19, 6, 19, 'sistema', 1),
(20, 7, 20, 'sistema', 1),
(21, 8, 21, 'sistema', 1),
(22, 2, 22, 'sistema', 1),
(23, 2, 23, 'sistema', 1),
(24, 2, 24, 'sistema', 1),
(25, 3, 25, 'sistema', 1),
(26, 1, 26, 'sistema', 1),
(27, 8, 27, 'sistema', 1),
(28, 7, 28, 'sistema', 1),
(29, 2, 29, 'sistema', 1),
(30, 3, 30, 'sistema', 1),
(31, 9, 31, 'sistema', 1),
(32, 1, 32, 'sistema', 1);
GO

-- Conferencia rapida: quantas linhas cada tabela recebeu
SELECT 'status' AS tabela, COUNT(*) AS linhas FROM status
UNION ALL SELECT 'endereco', COUNT(*) FROM endereco
UNION ALL SELECT 'posto_abastecimento', COUNT(*) FROM posto_abastecimento
UNION ALL SELECT 'bomba_abastecimento', COUNT(*) FROM bomba_abastecimento
UNION ALL SELECT 'usuario', COUNT(*) FROM usuario
UNION ALL SELECT 'cadastro', COUNT(*) FROM cadastro
UNION ALL SELECT 'documento_identificacao', COUNT(*) FROM documento_identificacao
UNION ALL SELECT 'veiculo', COUNT(*) FROM veiculo
UNION ALL SELECT 'possuir', COUNT(*) FROM possuir
UNION ALL SELECT 'abastecimento', COUNT(*) FROM abastecimento
UNION ALL SELECT 'abastecimento_veiculo', COUNT(*) FROM abastecimento_veiculo;
GO
