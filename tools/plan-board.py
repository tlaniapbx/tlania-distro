# Regenerates the board rows and totals of tlania-debian13.md from the phase files.
import re,sys
idx='tlania-debian13.md'
ph=[('13','phase-13-debian-foundation','Freeze the EL10 line, Debian build/test environments (docker, Proxmox, QEMU v1/v2), ten spikes, CI skeleton','inline + spike workers'),
('14','phase-14-platform-port','Runtime code stops assuming EL: platform layer, apt helpers, web/mail/TLS/log paths','inline + parallel writers'),
('15','phase-15-deb-packaging','`.deb` for the 22 packages, dpkg trigger instead of scriptlets, seam install','inline pilot + 6 writers + verifier'),
('16','phase-16-apt-repo-release','Keyring and release packages, aptly repository, signing workflow, update policy, sources','inline + writer'),
('17','phase-17-installer','ISO from the official netinst + preseed, first boot, netinstall, install test matrix','inline + workers'),
('18','phase-18-migration','`tlania-export` on the RPM system, `tlania-import` on Tlania, rehearsal','inline + verifier'),
('19','phase-19-validation','Switch `main`, rc, whole process from zero in the lab, battery, hardware, soak, verifier','inline + workers + verifier'),
('20','phase-20-publication','Manual, legal, audits, go public, release','inline + doc writers')]
s=open(idx).read()
status={}
for m in re.finditer(r'^\| (\d\d) \| \[phase-.*?\| ([^|]*) \| ([^|]*) \|$',s,re.M): status[m.group(1)]=m.group(2).strip()
rows=[];tt=tb=td=0
for n,f,what,route in ph:
    t=open(f'tlania-debian13/{f}.md').read().split('\n')
    x=sum(1 for l in t if re.match(r'\s*(> )?- \[x\]',l)); b=sum(1 for l in t if re.match(r'\s*(> )?- \[( |x)\]',l)); k=sum(1 for l in t if l.startswith('### T'))
    tt+=k;tb+=b;td+=x
    st=status.get(n) or ('in progress: T13.1 done' if n=='13' else 'pending')
    rows.append(f'| {n} | [{f}.md](tlania-debian13/{f}.md) | {what} | {k} | {b} | {x} | {st} | {route} |')
board='\n'.join(rows); tot=f'Totals: {tt} tasks, {tb} checkboxes, {td} done.'
if '@@BOARD@@' in s: s=s.replace('@@BOARD@@',board).replace('@@TOTALS@@',tot)
else:
    a=s.index('| 13 | [phase-13'); b=s.index('| backlog |'); s=s[:a]+board+'\n'+s[b:]
    s=re.sub(r'^Totals: .*$',tot,s,flags=re.M)
if '@@DROWS@@' in s: s=s.replace('@@DROWS@@',open(sys.argv[1]).read())
open(idx,'w').write(s); print(tot)
