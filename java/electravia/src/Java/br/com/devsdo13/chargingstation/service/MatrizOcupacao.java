package br.com.devsdo13.chargingstation.service;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.TreeMap;

import br.com.devsdo13.chargingstation.model.SessaoRecarga;

// Fase 4: matriz de ocupacao -> linhas = estacoes, colunas = 24 horas do dia
public class MatrizOcupacao {

    // Map: para cada estacao (chave), quantas sessoes ela teve (valor).
    // TreeMap deixa as estacoes em ordem crescente de id.
    private Map<Integer, Integer> sessoesPorEstacao = new TreeMap<>();
    // List com os ids das estacoes: a posicao na lista e a linha na matriz
    private List<Integer> estacoes;
    private int[][] matriz;

    public MatrizOcupacao(List<SessaoRecarga> sessoes) {
        // 1) conta quantas sessoes cada estacao teve
        for (SessaoRecarga sessao : sessoes) {
            int estacao = sessao.getIdEstacao();
            if (sessoesPorEstacao.containsKey(estacao)) {
                sessoesPorEstacao.put(estacao, sessoesPorEstacao.get(estacao) + 1);
            } else {
                sessoesPorEstacao.put(estacao, 1);
            }
        }

        // 2) cria a matriz com uma linha por estacao e 24 colunas
        estacoes = new ArrayList<>(sessoesPorEstacao.keySet());
        matriz = new int[estacoes.size()][24];

        // 3) para cada sessao, soma 1 em todas as horas em que a estacao ficou ocupada
        for (SessaoRecarga sessao : sessoes) {
            int linha = estacoes.indexOf(sessao.getIdEstacao());
            for (int hora = 0; hora < 24; hora++) {
                if (sessao.ocupaHora(hora)) {
                    matriz[linha][hora]++;
                }
            }
        }
    }

    // Soma cada coluna: quantas sessoes ativas a rede inteira teve em cada hora
    public int[] getTotalPorHora() {
        int[] total = new int[24];
        for (int linha = 0; linha < matriz.length; linha++) {
            for (int hora = 0; hora < 24; hora++) {
                total[hora] += matriz[linha][hora];
            }
        }
        return total;
    }

    // Horario de pico = hora com o maior total
    public int getHoraPico() {
        int[] total = getTotalPorHora();
        int horaPico = 0;
        for (int hora = 1; hora < 24; hora++) {
            if (total[hora] > total[horaPico]) {
                horaPico = hora;
            }
        }
        return horaPico;
    }

    // Estacao com mais sessoes
    public int getEstacaoMaisUsada() {
        int maisUsada = estacoes.get(0);
        for (int estacao : estacoes) {
            if (sessoesPorEstacao.get(estacao) > sessoesPorEstacao.get(maisUsada)) {
                maisUsada = estacao;
            }
        }
        return maisUsada;
    }

    public int[][] getMatriz() {
        return matriz;
    }

    public List<Integer> getEstacoes() {
        return estacoes;
    }

    public Map<Integer, Integer> getSessoesPorEstacao() {
        return sessoesPorEstacao;
    }
}
