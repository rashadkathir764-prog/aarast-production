import { execSync } from 'node:child_process';
const sha='05b3ca83c';
const files=execSync(`git ls-tree -r --name-only ${sha} backend/src`,{encoding:'utf8',maxBuffer:1e8}).split('\n').filter(f=>f.endsWith('.ts')&&!f.includes('/infrastructure/')&&!f.startsWith('backend/src/platform/'));
const re=/(\(|,)\s*this\.prisma\s*(\)|,)|^\s*this\.prisma,\s*$|^\s*this\.prisma\s*$/gm;
const cls={};const ex={};let total=0;
for(const f of files){
  const t=execSync(`git show ${sha}:${f}`,{encoding:'utf8',maxBuffer:1e8});
  let m;
  while((m=re.exec(t))){
    total++;
    const pos=m.index+m[0].indexOf('this.prisma');
    // walk back to unmatched '('
    let d=0,i=pos-1;
    for(;i>=0;i--){const c=t[i];if(c===')')d++;else if(c==='('){if(d===0)break;d--;}}
    const head=t.slice(Math.max(0,i-80),i).split('\n').pop().trim();
    const callee=(head.match(/([A-Za-z_$][\w$]*(?:\??\.[A-Za-z_$][\w$]*)*)\s*$/)||[,'?'])[1];
    let k;
    if(/^runSerializableTransaction$|^runRetryableTransaction$|\$transaction$/.test(callee)) k='transaction-wrapper';
    else if(/^this\.[A-Za-z_]+\.[A-Za-z_$]+$|^this\.[A-Za-z_]+\.[A-Za-z_]+\.[A-Za-z_$]+$/.test(callee)) k='method-on-injected-member';
    else if(/^this\.[A-Za-z_]+$/.test(callee)) k='own-method';
    else k='other';
    cls[k]=(cls[k]||0)+1;(ex[k]=ex[k]||[]).push(f.replace('backend/src/','')+' '+callee);
  }
}
console.log('total',total,cls);
console.log(Object.entries(ex.other.reduce((a,e)=>{const c=e.split(" ")[1];a[c]=(a[c]||0)+1;return a},{})).sort((a,b)=>b[1]-a[1]).slice(0,25).join("; "));
const fs=ex['method-on-injected-member'];const byRecv={};for(const e of fs){const c=e.split(' ')[1];const r=c.split('.').slice(0,-1).join('.');byRecv[r]=(byRecv[r]||0)+1}
console.log(JSON.stringify(Object.entries(byRecv).sort((a,b)=>b[1]-a[1]).slice(0,25)));
