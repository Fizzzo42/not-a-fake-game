# Builds manifest (hash = sha256(base64+ext)[:32], salted per deploy so content types are re-uploaded), b64 payloads, step1.js
import hashlib,base64,os,json,sys
SALT=sys.argv[1] if len(sys.argv)>1 else ''
root='/workspace/not-a-fake-game/deploy/public'; NAME=open('worker_name.txt').read().strip(); man={}; files={}; types={}
MIME={'html':'text/html','js':'application/javascript','png':'image/png','pck':'application/octet-stream','br':'application/octet-stream','gz':'application/octet-stream','svg':'image/svg+xml','ogg':'audio/ogg','wav':'audio/wav','json':'application/json'}
os.makedirs('b64',exist_ok=True)
for f in sorted(os.path.relpath(os.path.join(dp,n),root) for dp,_,ns in os.walk(root) for n in ns):
    d=open(os.path.join(root,f),'rb').read(); b=base64.b64encode(d); ext=f.rsplit('.',1)[-1]
    h=hashlib.sha256(b+ext.encode()+SALT.encode()).hexdigest()[:32]
    man['/'+f]={'hash':h,'size':len(d)}; files[h]=os.path.join(root,f); types[h]=MIME.get(ext,'application/octet-stream')
    open(f'b64/{h}','wb').write(b)
json.dump(man,open('manifest.json','w')); json.dump(files,open('files.json','w')); json.dump(types,open('types.json','w'))
open('step1.js','w').write(f"""async () => {{
  const manifest = {json.dumps(man)};
  const r = await cloudflare.request({{method:'POST', path:`/accounts/${{accountId}}/workers/scripts/{NAME}/assets-upload-session`, body:{{manifest}}}});
  return r.result;
}}""")
print("ok", len(man))
