#!/usr/bin/env python3
"""Read-only checks of repository navigation, artifacts and publication hazards."""
from pathlib import Path
import json,os,re,subprocess,sys
from urllib.parse import unquote
ROOT=Path(__file__).resolve().parents[1]
SKIP={'.git','WOTS_Engine','sphincsplus-dev','__pycache__','.pytest_cache'}
missing=[];upstream_missing=[];large=[];suspect=set();files=[];links=0
patterns=[re.compile(r'-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----'),re.compile(r'\b(?:ghp_|github_pat_)[A-Za-z0-9_]{20,}'),re.compile(r'\bAKIA[0-9A-Z]{16}\b')]
for base,dirs,names in os.walk(ROOT):
 dirs[:]=[d for d in dirs if d not in SKIP]
 for name in names:
  p=Path(base)/name;rel=p.relative_to(ROOT).as_posix();files.append(rel)
  if p.stat().st_size>=100*1024*1024:large.append(rel)
  if p.suffix.lower() in ('.md','.py','.json','.txt','.h','.c','.sv','.v','.tcl','.sh'):
   try:s=p.read_text()
   except UnicodeError:continue
   if any(rx.search(s) for rx in patterns):suspect.add(rel)
   if p.suffix.lower()=='.md':
    # Skip fenced examples so placeholders aren't treated as real navigation.
    s=re.sub(r'```.*?```','',s,flags=re.S)
    for m in re.finditer(r'\]\(([^\n]*?)\)',s):
     raw=m.group(1).strip();t=raw[1:-1] if raw.startswith('<') and raw.endswith('>') else raw
     if re.match(r'^[a-zA-Z][\w+.-]*:',t) or t.startswith('#'):continue
     dest=unquote(t.split('#',1)[0]);links+=1
     if not (p.parent/dest).exists():
      target_list=upstream_missing if rel.startswith(('hardware/legacy/third_party/', 'slh-dsa-shake-rtl/rtl/third_party/')) else missing
      target_list.append({'file':rel,'target':raw})
report={'files_checked':len(files),'local_links_checked':links,'missing_links':missing,'upstream_missing_links':upstream_missing,'files_over_100_MiB':large,'credential_pattern_candidate_paths':sorted(suspect),'nested_repositories_excluded_from_scan':sorted(SKIP & {'WOTS_Engine','sphincsplus-dev'})}
print(json.dumps(report,indent=2))
sys.exit(bool(missing or large or suspect))
