"""
ElectraVia | Equipe DevsDo13 | Fase 4 - Item a
Tratamento do dataset publico de sessoes de recarga.

Entrada : station_data_dataverse.csv  (Electric Vehicle Charging Dataset,
          Harvard Dataverse doi:10.7910/DVN/NFPQLW / Kaggle, licenca CC0)
Saida   : recargas_tratado.csv  (reutilizado no SQL, no Java e no R)
          tratamento_log.txt    (o que foi corrigido/removido e por que)

Como rodar:  python tratamento_dataset.py station_data_dataverse.csv
Requer: pandas
"""
import re
import sys

import pandas as pd

ENTRADA = sys.argv[1] if len(sys.argv) > 1 else "station_data_dataverse.csv"
SAIDA = "recargas_tratado.csv"
LOG = "tratamento_log.txt"

DIAS = {"Mon": "Seg", "Tue": "Ter", "Wed": "Qua", "Thu": "Qui", "Fri": "Sex", "Sat": "Sab", "Sun": "Dom"}
INSTALACAO = {1: "Industria", 2: "Escritorio", 3: "Pesquisa e Desenvolvimento", 4: "Outros"}
DURACAO_MAXIMA_H = 24  # sessao mais longa que um dia e tratada como registro com erro

log = []


def registrar(msg):
    print(msg)
    log.append(msg)


# 1) Leitura: tudo como texto, para nenhum formato ser "adivinhado" errado
bruto = pd.read_csv(ENTRADA, dtype=str, keep_default_na=False)
registrar(f"Arquivo original: {ENTRADA} | {len(bruto)} linhas x {bruto.shape[1]} colunas")
df = bruto.copy()

# 2) Padroniza textos: tira espacos e trata vazios / 'NA' como ausentes
df = df.apply(lambda col: col.str.strip())
df = df.replace({"": pd.NA, "NA": pd.NA, "NaN": pd.NA, "nan": pd.NA})

ausentes = df.isna().sum()
registrar("Valores ausentes por coluna (antes do tratamento): "
          + (", ".join(f"{c}={n}" for c, n in ausentes.items() if n > 0) or "nenhum"))

# 3) Duplicados: linhas identicas e, depois, o mesmo sessionId repetido
antes = len(df)
df = df.drop_duplicates()
registrar(f"Linhas totalmente duplicadas removidas: {antes - len(df)}")
antes = len(df)
df = df.drop_duplicates(subset="sessionId", keep="first")
registrar(f"Sessoes com sessionId repetido removidas: {antes - len(df)}")

# 4) Formato das datas: o arquivo traz o ano com 4 digitos errados (ex.: 0014-12-18)
padrao_ano = re.compile(r"^00(\d{2})-")
qtd_ano_errado = int(df["created"].str.match(padrao_ano, na=False).sum())
for col in ["created", "ended"]:
    df[col] = df[col].str.replace(padrao_ano, r"20\1-", regex=True)
    df[col] = pd.to_datetime(df[col], format="%Y-%m-%d %H:%M:%S", errors="coerce")
registrar(f"Datas com ano no formato errado (00AA -> 20AA) corrigidas: {qtd_ano_errado} sessoes")

# 5) Converte numeros (virgula decimal, se houver, vira ponto)
numericas = ["sessionId", "kwhTotal", "dollars", "chargeTimeHrs", "distance",
             "userId", "stationId", "locationId", "facilityType"]
for col in numericas:
    df[col] = pd.to_numeric(df[col].str.replace(",", ".", regex=False), errors="coerce")

# 6) Ausentes em campos obrigatorios -> linha removida
obrigatorias = ["sessionId", "userId", "stationId", "locationId", "created", "ended", "kwhTotal", "dollars"]
sem_obrig = df[obrigatorias].isna().any(axis=1)
registrar(f"Linhas sem campo obrigatorio (id, datas, energia ou valor) removidas: {int(sem_obrig.sum())}")
df = df[~sem_obrig].copy()

# distancia ausente e esperada (motorista nao informou endereco): mantida como vazio/NULL
registrar(f"Distancia ausente mantida como vazio (campo opcional): {int(df['distance'].isna().sum())} sessoes")

# 7) Regras de consistencia
df["duracao_calc_h"] = (df["ended"] - df["created"]).dt.total_seconds() / 3600
invalidas = {
    "termino antes ou igual ao inicio": df["duracao_calc_h"] <= 0,
    f"duracao maior que {DURACAO_MAXIMA_H} h": df["duracao_calc_h"] > DURACAO_MAXIMA_H,
    "energia zero ou negativa": df["kwhTotal"] <= 0,
    "valor negativo": df["dollars"] < 0,
}
remover = pd.Series(False, index=df.index)
for motivo, mascara in invalidas.items():
    novas = mascara & ~remover
    registrar(f"Removidas por {motivo}: {int(novas.sum())}")
    remover |= mascara
df = df[~remover].copy()

# diferenca entre a duracao informada e a calculada pelas datas
dif = (df["chargeTimeHrs"] - df["duracao_calc_h"]).abs()
registrar(f"Sessoes em que chargeTimeHrs difere das datas em mais de 6 min: {int((dif > 0.1).sum())} "
          "(usamos a duracao calculada pelas datas)")

# 8) Padroniza categorias para portugues
df["dia_semana"] = df["created"].dt.strftime("%a").map(DIAS)
df["tipo_instalacao"] = df["facilityType"].map(INSTALACAO).fillna("Outros")
df["plataforma"] = df["platform"].str.lower().fillna("desconhecida")

# 9) Monta o arquivo final (nomes em portugues, mesma ordem usada no Java)
saida = pd.DataFrame({
    "id_sessao": df["sessionId"].astype("int64"),
    "id_usuario": df["userId"].astype("int64"),
    "id_estacao": df["stationId"].astype("int64"),
    "id_local": df["locationId"].astype("int64"),
    "data_inicio": df["created"].dt.strftime("%Y-%m-%d %H:%M:%S"),
    "data_termino": df["ended"].dt.strftime("%Y-%m-%d %H:%M:%S"),
    "hora_inicio": df["created"].dt.hour,
    "hora_termino": df["ended"].dt.hour,
    "dia_semana": df["dia_semana"],
    "duracao_horas": df["duracao_calc_h"].round(3),
    "energia_kwh": df["kwhTotal"].round(2),
    "valor_usd": df["dollars"].round(2),
    "plataforma": df["plataforma"],
    "distancia_milhas": df["distance"].round(2),
    "tipo_instalacao": df["tipo_instalacao"],
}).sort_values("data_inicio")

saida.to_csv(SAIDA, index=False, encoding="utf-8", lineterminator="\n")
registrar(f"Arquivo tratado: {SAIDA} | {len(saida)} linhas x {saida.shape[1]} colunas "
          f"({len(bruto) - len(saida)} linhas removidas no total)")

with open(LOG, "w", encoding="utf-8") as f:
    f.write("\n".join(log) + "\n")
