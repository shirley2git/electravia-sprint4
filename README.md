# 🚀 Sprint 4 - ElectraVia

**Equipe:** Devs do Treze (Jorge, Leo, Shirley, Vitor, Mike)
**Projeto:** Sistema de Gestão Inteligente para Redes de Recarga de Veículos Elétricos (ElectraVia)

Nesta sprint, a plataforma passa a trabalhar com **dados de verdade**: o banco da Sprint 3 foi populado e consultado, uma base pública de recargas foi tratada e importada, o Java passou a ler esses dados de arquivo e a análise foi feita em R.

---

## 🎯 1. Resumo das Entregas (Sprint 4)

* **[x] a) Banco de dados (SQL e dados reais):** INSERTs em todas as 11 tabelas, 7 consultas comentadas (com JOIN, filtros, agrupamento e ordenação), tratamento e importação de um dataset público de recargas.
* **[x] b) Java (coleções e arquivos):** leitura do CSV tratado com `List`, `Set` e `Map`, matriz de ocupação (estações × 24 horas), horário de pico e relatório gravado em `.txt` com tratamento de exceções.
* **[x] c) Análise de dados com R:** resumo estatístico, 3 gráficos que respondem às perguntas de negócio da Sprint 3 e conclusão para a PO Helena.
* **[x] d) Ritmo ágil:** Sprint Review em vídeo e Retrospectiva (no PDF em `docs/`).

---

## 📊 2. Dataset utilizado

**Electric Vehicle Charging Dataset** (Kaggle / Harvard Dataverse, doi:10.7910/DVN/NFPQLW, licença CC0): 3.395 sessões reais de recarga em 105 estações de 25 locais de um programa de recarga corporativo nos EUA (2014-2015).

Não encontramos base brasileira aberta com sessões individuais de recarga (horário e energia), que são necessárias para a matriz de ocupação. Por isso usamos esta base como referência.

**Tratamento realizado:** correção do ano das datas (gravado como "0014"/"0015"), verificação de duplicados (nenhum encontrado), distância ausente mantida como vazio, remoção de 55 sessões com 0 kWh e de 1 sessão de 55 horas. Resultado: **3.339 sessões** em `dados/recargas_tratado.csv`.

---

## 🔎 3. Principais Resultados

* **Horário de pico da rede:** 13h (1.411 sessões ativas no período), com um segundo pico às 18h.
* **Estação mais usada:** 369001, com 332 sessões. As 10 estações mais usadas concentram 39% das recargas.
* **Energia média por sessão:** 5,9 kWh, com duração média de 2,9 horas.
* **Comparação com a Sprint 3:** o pico de 18h às 21h previsto na fase anterior continua válido para postos públicos. Nesta base, de recarga no trabalho, o pico fica no meio do dia.

---

## 🔧 4. Correções em relação à Sprint 3

* Índice único em `abastecimento` que permitia só uma recarga por bomba → trocado por índice comum.
* `cadastro.telefone` como `INTEGER` não comportava celular com DDD → alterado para `BIGINT`.
* `Status.setInativaStatus()` chamava a si mesmo (recursão infinita) → passou a usar `super`.

---

## 📁 5. Estrutura da Pasta

* `bd/` — scripts SQL Server (rodar depois do DDL da Sprint 3, nesta ordem):
  * `01_ajustes_e_insercoes.sql` — correções no DDL e dados de exemplo
  * `02_consultas.sql` — 7 consultas comentadas
  * `03_importacao_dataset.sql` — tabela do dataset, importação e 4 consultas
* `dados/` — dataset original, scripts de conversão e tratamento, log do tratamento e o **CSV tratado**.
* `java/electravia/` — projeto Java (IntelliJ, JDK 21). Executar a `Main` e escolher a **opção 6**. O relatório gerado fica em `relatorio/relatorio_ocupacao_fase4.txt`.
* `r/` — `analise_recargas_fase4.R` (gera os gráficos em `r/graficos/`).
* `docs/` — PDF com a análise, os gráficos, a Sprint Review e a Retrospectiva.
