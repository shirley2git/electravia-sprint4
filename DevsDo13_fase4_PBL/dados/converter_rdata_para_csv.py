"""
ElectraVia | Equipe DevsDo13 | Fase 4 - Item a (passo 0)
O dataset baixado do Kaggle veio no formato do R (.RData). Este script le o
arquivo sem precisar do R instalado e salva o data.frame original em CSV,
SEM alterar nenhum valor (o tratamento acontece depois, em tratamento_dataset.py).

Como rodar:  python converter_rdata_para_csv.py station_data_dataverse.RData
Saida:       station_data_dataverse.csv
(No R, o equivalente seria: load("station_data_dataverse.RData"); write.csv(x, ..., row.names = FALSE))
"""
import gzip, struct, sys, math
import pandas as pd

class R:
    def __init__(s, b): s.b=b; s.p=0; s.refs=[]
    def i(s):
        v=struct.unpack('>i', s.b[s.p:s.p+4])[0]; s.p+=4; return v
    def d(s, n):
        v=struct.unpack('>%dd'%n, s.b[s.p:s.p+8*n]); s.p+=8*n; return v
    def raw(s,n):
        v=s.b[s.p:s.p+n]; s.p+=n; return v
    def length(s):
        n=s.i()
        if n==-1:
            hi=s.i(); lo=s.i(); n=(hi<<32)+lo
        return n
    def item(s):
        f=s.i(); t=f&0xFF; has_attr=f&(1<<9); has_tag=f&(1<<10)
        if t==254: return None
        if t in (253,252,251,250,242,241): return None
        if t==255:
            idx=f>>8
            if idx==0: idx=s.i()
            return s.refs[idx-1]
        if t==1:  # SYMSXP
            v=s.item(); s.refs.append(('sym',v)); return ('sym',v)
        if t in (2,6,239,240,17,5):  # pairlist-like
            attr=s.item() if has_attr else None
            tag=s.item() if has_tag else None
            car=s.item(); cdr=s.item()
            out=[(tag[1] if tag else None, car)]
            if isinstance(cdr,list): out+=cdr
            return out
        if t==9:
            n=s.i()
            return None if n==-1 else s.raw(n).decode('utf-8','replace')
        if t in (10,13):
            n=s.length(); v=[s.i() for _ in range(n)]
            v=[None if x==-2147483648 else x for x in v]
            res={'type':t,'v':v}
        elif t==14:
            n=s.length(); v=list(s.d(n)); res={'type':t,'v':v}
        elif t==16:
            n=s.length(); res={'type':t,'v':[s.item() for _ in range(n)]}
        elif t==19 or t==20:
            n=s.length(); res={'type':t,'v':[s.item() for _ in range(n)]}
        elif t==238:  # ALTREP
            info=s.item(); state=s.item(); attr=s.item()
            cls=info[0][1][1] if info else ''
            if cls=='compact_intseq':
                n,start,step=state['v']; res={'type':13,'v':[int(start+k*step) for k in range(int(n))]}
            elif cls=='compact_realseq':
                n,start,step=state['v']; res={'type':14,'v':[start+k*step for k in range(int(n))]}
            elif cls in ('deferred_string',):
                res={'type':16,'v':[str(x) for x in state[0][1]['v']]} if isinstance(state,list) else state
            elif cls.startswith('wrap_'):
                res=state[0][1] if isinstance(state,list) else state
            else:
                raise ValueError('ALTREP desconhecido: '+str(cls))
            if attr: res['attr']={k:v for k,v in attr}
            return res
        else:
            raise ValueError('tipo nao suportado %d na posicao %d'%(t,s.p))
        if has_attr:
            a=s.item(); res['attr']={k:v for k,v in a}
        return res

def ler_rdata(caminho):
    b=gzip.open(caminho).read()
    assert b[:5] in (b'RDX2\n',b'RDX3\n'), b[:5]
    r=R(b[5:]); assert r.raw(2)==b'X\n'
    ver=r.i(); r.i(); r.i()
    if ver==3: n=r.i(); r.raw(n)
    top=r.item()
    objs={}
    for nome,obj in top:
        nomes=obj['attr']['names']['v']
        cols={}
        for nm,col in zip(nomes,obj['v']):
            v=col['v']
            if col['type']==14: v=[None if (x is not None and math.isnan(x)) else x for x in v]
            if col.get('attr',{}).get('levels'):
                lv=col['attr']['levels']['v']; v=[None if x is None else lv[x-1] for x in v]
            cols[nm]=v
        objs[nome]=pd.DataFrame(cols)
    return objs

if __name__=='__main__':
    entrada = sys.argv[1] if len(sys.argv) > 1 else 'station_data_dataverse.RData'
    for nome, df in ler_rdata(entrada).items():
        df.to_csv('station_data_dataverse.csv', index=False)
        print(f"Objeto '{nome}' convertido: {df.shape[0]} linhas x {df.shape[1]} colunas -> station_data_dataverse.csv")
