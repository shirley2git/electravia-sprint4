package br.com.devsdo13.chargingstation.service;

import java.io.BufferedReader;
import java.io.FileReader;
import java.io.IOException;
import java.time.LocalDateTime;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

import br.com.devsdo13.chargingstation.exception.RegraNegocioException;
import br.com.devsdo13.chargingstation.model.SessaoRecarga;

// Fase 4: le o CSV tratado e transforma cada linha em um objeto SessaoRecarga
public class LeitorCsvSessoes {

    private int linhasDescartadas = 0;
    private int linhasDuplicadas = 0;

    public List<SessaoRecarga> lerArquivo(String caminho) throws IOException {
        // List: guarda as sessoes na ordem em que aparecem no arquivo
        List<SessaoRecarga> sessoes = new ArrayList<>();
        // Set: guarda os ids ja lidos. Um Set nao aceita repetidos, entao serve para achar duplicadas
        Set<Long> idsLidos = new HashSet<>();

        // try-with-resources: fecha o arquivo sozinho no final, mesmo se der erro
        try (BufferedReader leitor = new BufferedReader(new FileReader(caminho))) {
            leitor.readLine(); // pula a primeira linha (cabecalho)

            String linha;
            while ((linha = leitor.readLine()) != null) {
                try {
                    SessaoRecarga sessao = converterLinha(linha);

                    if (idsLidos.contains(sessao.getIdSessao())) {
                        linhasDuplicadas++;
                    } else {
                        idsLidos.add(sessao.getIdSessao());
                        sessoes.add(sessao);
                    }
                } catch (NumberFormatException | DateTimeParseException | ArrayIndexOutOfBoundsException e) {
                    // linha com numero, data ou quantidade de colunas errada
                    linhasDescartadas++;
                } catch (RegraNegocioException e) {
                    // linha que nao respeita as regras de negocio
                    linhasDescartadas++;
                }
            }
        }
        return sessoes;
    }

    // Colunas do CSV: 0=id_sessao, 2=id_estacao, 4=data_inicio, 5=data_termino,
    //                 9=duracao_horas, 10=energia_kwh, 11=valor_usd
    private SessaoRecarga converterLinha(String linha) throws RegraNegocioException {
        String[] colunas = linha.split(",");

        long idSessao = Long.parseLong(colunas[0]);
        int idEstacao = Integer.parseInt(colunas[2]);
        // a data vem como "2015-01-20 13:45:00"; o Java espera um "T" no lugar do espaco
        LocalDateTime inicio = LocalDateTime.parse(colunas[4].replace(" ", "T"));
        LocalDateTime termino = LocalDateTime.parse(colunas[5].replace(" ", "T"));
        double duracao = Double.parseDouble(colunas[9]);
        double energia = Double.parseDouble(colunas[10]);
        double valor = Double.parseDouble(colunas[11]);

        return new SessaoRecarga(idSessao, idEstacao, inicio, termino, duracao, energia, valor);
    }

    public int getLinhasDescartadas() {
        return linhasDescartadas;
    }

    public int getLinhasDuplicadas() {
        return linhasDuplicadas;
    }
}
