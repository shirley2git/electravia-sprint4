package br.com.devsdo13.chargingstation.model;
public class Status extends Auditoria {

    private String codigo;
    private String descricao;

    public Status(String codigo, String descricao) {
        this.codigo = codigo;
        this.descricao = descricao;
    }

    // Fase 4: o metodo antigo chamava a si mesmo (recursao infinita -> StackOverflowError).
    // Agora delega para a implementacao da superclasse Auditoria.
    @Override
    public Auditoria setInativaStatus() {
        return super.setInativaStatus();
    }

    public String getCodigo() {
        return codigo;
    }

    public String getDescricao() {
        return descricao;
    }
}
