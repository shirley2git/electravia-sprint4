package br.com.devsdo13.chargingstation.service;

import java.io.BufferedWriter;
import java.io.FileWriter;
import java.io.IOException;
import java.util.List;

import br.com.devsdo13.chargingstation.model.SessaoRecarga;

// Fase 4: grava o relatorio com o resumo dos resultados em um arquivo .txt
public class RelatorioOcupacao {

    public void gravar(String caminho, List<SessaoRecarga> sessoes, MatrizOcupacao matriz,
                       LeitorCsvSessoes leitor) throws IOException {

        // calcula os totais para o resumo
        double energiaTotal = 0;
        double duracaoTotal = 0;
        for (SessaoRecarga sessao : sessoes) {
            energiaTotal += sessao.getEnergiaKwh();
            duracaoTotal += sessao.getDuracaoHoras();
        }
        int[] totalPorHora = matriz.getTotalPorHora();
        int horaPico = matriz.getHoraPico();
        int estacaoMaisUsada = matriz.getEstacaoMaisUsada();

        try (BufferedWriter escritor = new BufferedWriter(new FileWriter(caminho))) {
            escritor.write("===== ELECTRAVIA - RELATORIO DE OCUPACAO (Fase 4 - DevsDo13) =====\n\n");

            escritor.write("LEITURA DO ARQUIVO\n");
            escritor.write("Sessoes validas: " + sessoes.size() + "\n");
            escritor.write("Linhas duplicadas ignoradas: " + leitor.getLinhasDuplicadas() + "\n");
            escritor.write("Linhas com erro descartadas: " + leitor.getLinhasDescartadas() + "\n\n");

            escritor.write("RESUMO\n");
            escritor.write("Estacoes: " + matriz.getEstacoes().size() + "\n");
            escritor.write(String.format("Energia total: %.1f kWh%n", energiaTotal));
            escritor.write(String.format("Energia media por sessao: %.2f kWh%n", energiaTotal / sessoes.size()));
            escritor.write(String.format("Duracao media por sessao: %.2f horas%n", duracaoTotal / sessoes.size()));
            escritor.write("Estacao mais usada: " + estacaoMaisUsada + " ("
                    + matriz.getSessoesPorEstacao().get(estacaoMaisUsada) + " sessoes)\n");
            escritor.write("HORARIO DE PICO DA REDE: " + horaPico + "h (" + totalPorHora[horaPico]
                    + " sessoes ativas)\n\n");

            escritor.write("SESSOES ATIVAS POR HORA (soma de todas as estacoes)\n");
            for (int hora = 0; hora < 24; hora++) {
                escritor.write(String.format("%02dh: %d%n", hora, totalPorHora[hora]));
            }

            // matriz completa: uma linha por estacao, uma coluna por hora
            escritor.write("\nMATRIZ DE OCUPACAO (estacao x hora)\n");
            escritor.write("estacao");
            for (int hora = 0; hora < 24; hora++) {
                escritor.write(";" + hora + "h");
            }
            escritor.write("\n");
            int[][] m = matriz.getMatriz();
            for (int linha = 0; linha < m.length; linha++) {
                escritor.write(String.valueOf(matriz.getEstacoes().get(linha)));
                for (int hora = 0; hora < 24; hora++) {
                    escritor.write(";" + m[linha][hora]);
                }
                escritor.write("\n");
            }
        }
    }
}
