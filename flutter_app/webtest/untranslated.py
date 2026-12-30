"""Lists every English string in the app that has no Hindi. Reads t('..') calls, list data and (if given) the test's own list."""
import re,glob,json,sys,os
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','lib')
un=lambda s:s.replace("\\'","'").replace('\\n','\n').replace("\\$","$")
S=r"'((?:[^'\\]|\\.)*)'"
keys=set()
for f in ['hi','hi_more','hi_client']:
    for m in re.finditer(r"^\s*"+S+r"\s*:",open(f'{root}/data/{f}.dart',encoding='utf-8').read(),re.M): keys.add(un(m[1]))
use=set()
for f in glob.glob(root+'/**/*.dart',recursive=True):
    if os.path.basename(f) in('hi.dart','hi_more.dart','hi_client.dart'): continue
    s=open(f,encoding='utf-8').read()
    for m in re.finditer(r"(?<![A-Za-z_])t\("+S,s): use.add(un(m[1]))
    for m in re.finditer(r"\? "+S+r" : "+S+r"\)",s): pass
if len(sys.argv)>1: use|=set(json.load(open(sys.argv[1],encoding='utf-8')))
out=sorted(x for x in use if x not in keys and '$' not in x and re.search('[A-Za-z]{2}',x))
print(json.dumps(out,ensure_ascii=False,indent=0))
