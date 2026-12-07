# =====================================================================
# ElectraVia | Equipe DevsDo13 | Fase 4 - Item c
# Analise de dados das sessoes de recarga (dataset publico tratado)
#
# Como rodar (RStudio): abra este arquivo, va em
#   Session > Set Working Directory > To Source File Location
# e clique em "Source". Usa apenas o R base (nao precisa instalar pacotes).
#
# Perguntas de negocio da Sprint 3 respondidas aqui:
#   P1. Quais estacoes tem maior volume de utilizacao?
#   P2. Quais sao os horarios de pico e de ociosidade?
#   P3. Qual o perfil de consumo medio por sessao (kWh, valor, duracao)?
# =====================================================================

arquivo_csv  <- "../dados/recargas_tratado.csv"
pasta_saida  <- "graficos"
dir.create(pasta_saida, showWarnings = FALSE)

# Paleta da equipe (azul = dado normal, laranja = destaque)
cor_base     <- "#2a78b8"
cor_destaque <- "#e8742c"

# ---------------------------------------------------------------------
# 1. LEITURA E CONFERENCIA
# ---------------------------------------------------------------------
recargas <- read.csv(arquivo_csv, stringsAsFactors = FALSE, na.strings = c("", "NA"))

recargas$data_inicio  <- as.POSIXct(recargas$data_inicio,  format = "%Y-%m-%d %H:%M:%S", tz = "UTC")
recargas$data_termino <- as.POSIXct(recargas$data_termino, format = "%Y-%m-%d %H:%M:%S", tz = "UTC")
recargas$dia_semana   <- factor(recargas$dia_semana,
                                levels = c("Seg", "Ter", "Qua", "Qui", "Sex", "Sab", "Dom"))

cat("Linhas:", nrow(recargas), "| Colunas:", ncol(recargas), "\n")
cat("Periodo:", format(min(recargas$data_inicio), "%d/%m/%Y"), "a",
    format(max(recargas$data_inicio), "%d/%m/%Y"), "\n")
cat("Estacoes:", length(unique(recargas$id_estacao)),
    "| Locais:", length(unique(recargas$id_local)),
    "| Motoristas:", length(unique(recargas$id_usuario)), "\n\n")
str(recargas)

# ---------------------------------------------------------------------
# 2. RESUMO ESTATISTICO DAS PRINCIPAIS VARIAVEIS
# ---------------------------------------------------------------------
variaveis <- c("energia_kwh", "duracao_horas", "valor_usd")

resumo <- t(sapply(recargas[, variaveis], function(x) {
  c(media         = mean(x, na.rm = TRUE),
    mediana       = median(x, na.rm = TRUE),
    desvio_padrao = sd(x, na.rm = TRUE),
    minimo        = min(x, na.rm = TRUE),
    q1            = unname(quantile(x, 0.25, na.rm = TRUE)),
    q3            = unname(quantile(x, 0.75, na.rm = TRUE)),
    maximo        = max(x, na.rm = TRUE),
    coef_variacao = sd(x, na.rm = TRUE) / mean(x, na.rm = TRUE))
}))
cat("\n=== RESUMO ESTATISTICO ===\n")
print(round(resumo, 2))
write.csv(round(resumo, 3), file.path(pasta_saida, "resumo_estatistico.csv"))

cat("\n=== summary() do R ===\n")
print(summary(recargas[, variaveis]))

cat("\n=== Sessoes gratuitas (valor = 0) ===\n")
cat(sum(recargas$valor_usd == 0), "sessoes (",
    round(100 * mean(recargas$valor_usd == 0), 1), "% )\n")

cat("\n=== Sessoes por dia da semana ===\n")
print(table(recargas$dia_semana))

cat("\n=== Energia media (kWh) por tipo de instalacao ===\n")
print(round(tapply(recargas$energia_kwh, recargas$tipo_instalacao, mean), 2))

# Correlacao: sessoes mais longas consomem mais energia?
cat("\nCorrelacao duracao x energia:",
    round(cor(recargas$duracao_horas, recargas$energia_kwh), 2), "\n")

# ---------------------------------------------------------------------
# 3. GRAFICO 1 (P2) - Ocupacao da rede por hora do dia
#    Conta, para cada hora, quantas sessoes estavam ativas
#    (mesma regra da matriz de ocupacao do Java).
# ---------------------------------------------------------------------
ocupacao_hora <- rep(0, 24)
for (k in 1:nrow(recargas)) {
  ini <- recargas$hora_inicio[k]
  fim <- recargas$hora_termino[k]
  if (ini <= fim) {
    horas <- ini:fim                 # ex.: 17h ate 19h -> 17, 18, 19
  } else {
    horas <- c(ini:23, 0:fim)        # sessao que passa da meia-noite
  }
  ocupacao_hora[horas + 1] <- ocupacao_hora[horas + 1] + 1   # +1 porque no R o vetor comeca em 1
}
names(ocupacao_hora) <- sprintf("%02d", 0:23)

hora_pico   <- which.max(ocupacao_hora) - 1
hora_ociosa <- which.min(ocupacao_hora) - 1
cat(sprintf("\nPico de ocupacao: %02dh (%d sessoes ativas) | Mais ocioso: %02dh (%d)\n",
            hora_pico, max(ocupacao_hora), hora_ociosa, min(ocupacao_hora)))

png(file.path(pasta_saida, "grafico1_ocupacao_por_hora.png"), width = 1000, height = 560, res = 120)
par(mar = c(4.5, 4.5, 3.5, 1))
cores <- ifelse(seq_along(ocupacao_hora) - 1 == hora_pico, cor_destaque, cor_base)
barplot(ocupacao_hora, col = cores, border = NA, las = 1,
        xlab = "Hora do dia", ylab = "Sessoes ativas",
        main = "Ocupacao da rede ao longo do dia")
mtext(sprintf("Pico as %02dh: %d sessoes ativas no periodo analisado", hora_pico, max(ocupacao_hora)),
      side = 3, line = 0.3, cex = 0.85, col = "gray30")
dev.off()

# ---------------------------------------------------------------------
# 4. GRAFICO 2 (P1) - As 10 estacoes mais utilizadas
# ---------------------------------------------------------------------
sessoes_estacao <- sort(table(recargas$id_estacao), decreasing = TRUE)
top10 <- head(sessoes_estacao, 10)
participacao_top10 <- sum(top10) / nrow(recargas)
cat(sprintf("\nTop 10 estacoes concentram %.1f%% das sessoes (de %d estacoes)\n",
            100 * participacao_top10, length(sessoes_estacao)))

png(file.path(pasta_saida, "grafico2_top10_estacoes.png"), width = 1000, height = 560, res = 120)
par(mar = c(4.5, 8, 3.5, 2))
barplot(rev(as.numeric(top10)), names.arg = paste("Estacao", rev(names(top10))),
        horiz = TRUE, las = 1, col = c(rep(cor_base, 9), cor_destaque), border = NA,
        xlab = "Numero de sessoes", main = "As 10 estacoes mais utilizadas", cex.names = 0.8)
mtext(sprintf("Juntas concentram %.0f%% de todas as recargas", 100 * participacao_top10),
      side = 3, line = 0.3, cex = 0.85, col = "gray30")
dev.off()

# ---------------------------------------------------------------------
# 5. GRAFICO 3 (P3) - Distribuicao da energia por sessao
# ---------------------------------------------------------------------
media_kwh   <- mean(recargas$energia_kwh)
mediana_kwh <- median(recargas$energia_kwh)

png(file.path(pasta_saida, "grafico3_energia_por_sessao.png"), width = 1000, height = 560, res = 120)
par(mar = c(4.5, 4.5, 3.5, 1))
hist(recargas$energia_kwh, breaks = 30, col = cor_base, border = "white", las = 1,
     xlab = "Energia entregue na sessao (kWh)", ylab = "Numero de sessoes",
     main = "Quanta energia cada recarga consome")
abline(v = media_kwh, col = cor_destaque, lwd = 3)
abline(v = mediana_kwh, col = "gray20", lwd = 2, lty = 2)
legend("topright", bty = "n",
       legend = c(sprintf("Media: %.1f kWh", media_kwh), sprintf("Mediana: %.1f kWh", mediana_kwh)),
       col = c(cor_destaque, "gray20"), lwd = c(3, 2), lty = c(1, 2))
dev.off()

cat("\nGraficos salvos na pasta:", normalizePath(pasta_saida), "\n")
