import re
def load(p):
    """{ctxt:(msgid,msgstr)} com escapes crus, igual ao arquivo"""
    out={};ctx=None;f={};cur=None
    def flush():
        if 'msgctxt' in f: out[f['msgctxt']]=(f.get('msgid',''),f.get('msgstr',''))
    for l in open(p,encoding='utf-8-sig',errors='replace'):
        l=l.rstrip('\r\n')
        m=re.match(r'(msgctxt|msgid|msgstr)\s*"(.*)"\s*$',l)
        if m:
            if m[1]=='msgctxt': flush();f={}
            cur=m[1];f[cur]=m[2]
        elif l.startswith('"') and cur and l.endswith('"'): f[cur]=f.get(cur,'')+l[1:-1]
        else: cur=None
    flush();return out
