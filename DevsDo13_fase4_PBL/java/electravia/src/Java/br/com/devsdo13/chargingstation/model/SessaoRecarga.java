package br.com.devsdo13.chargingstation.model;

import java.time.LocalDateTime;

import br.com.devsdo13.chargingstation.exception.RegraNegocioException;

// Fase 4: representa uma linha do arquivo recargas_tratado.csv
public class SessaoRecarga {

    private long idSessao;
    private int idEstacao;
    private LocalDateTime dataInicio;
    private LocalDateTime dataTermino;
    private int horaInicio;
    private int horaTermino;
    private double duracaoHoras;
    private double energiaKwh;
    private double valorUsd;

    public SessaoRecarga(long idSessao, int idEstacao, LocalDateTime dataInicio, LocalDateTime dataTermino,
                         double duracaoHoras, double energiaKwh, double valorUsd) throws RegraNegocioException {

        // Regras de negocio: nao deixa criar uma sessao com dados errados
        if (dataTermino.isBefore(dataInicio)) {
            throw new RegraNegocioException("Sessao " + idSessao + " termina antes de comecar.");
        }
        if (energiaKwh <= 0) {
            throw new RegraNegocioException("Sessao " + idSessao + " sem energia abastecida.");
        }

        this.idSessao = idSessao;
        this.idEstacao = idEstacao;
        this.dataInicio = dataInicio;
        this.dataTermino = dataTermino;
        this.horaInicio = dataInicio.getHour();
        this.horaTermino = dataTermino.getHour();
        this.duracaoHoras = duracaoHoras;
        this.energiaKwh = energiaKwh;
        this.valorUsd = valorUsd;
    }

    // Diz se a estacao estava ocupada por esta sessao em uma certa hora do dia.
    // Ex.: sessao das 17:40 as 19:10 -> ocupada nas horas 17, 18 e 19.
    public boolean ocupaHora(int hora) {
        if (horaInicio <= horaTermino) {
            return hora >= horaInicio && hora <= horaTermino;
        }
        // sessao que passa da meia-noite (ex.: 22h ate 1h)
        return hora >= horaInicio || hora <= horaTermino;
    }

    public long getIdSessao() {
        return idSessao;
    }

    public int getIdEstacao() {
        return idEstacao;
    }

    public LocalDateTime getDataInicio() {
        return dataInicio;
    }

    public LocalDateTime getDataTermino() {
        return dataTermino;
    }

    public int getHoraInicio() {
        return horaInicio;
    }

    public int getHoraTermino() {
        return horaTermino;
    }

    public double getDuracaoHoras() {
        return duracaoHoras;
    }

    public double getEnergiaKwh() {
        return energiaKwh;
    }

    public double getValorUsd() {
        return valorUsd;
    }
}
