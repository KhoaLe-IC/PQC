"""Compose one editable poster from the reviewed accelerator and new SoC/FSM layout."""
from pathlib import Path
import runpy,copy,json,re
from xml.etree import ElementTree as ET
SOURCE=Path(__file__).resolve().parent
D=SOURCE.parents[1] / 'design/slh-dsa/diagrams/current'
ns=runpy.run_path(str(SOURCE/'build_diagrams.py'))
Page=ns['Page'];mx=ns['mx'];COL=ns['COL'];reports=ns['reports'];original=ns['pages'][1]
mx.clear();mx.attrib.update(host='app.diagrams.net',agent='PQC diagram generator',version='24.7.17',type='device',compressed='false')
reports.clear()
p=Page('SLH-DSA · SoC + IP + FSM','SLH_DSA_Single_Page',4900,3600)
p.heading('SLH-DSA / DESIGN','SLH-DSA-SHAKE-128f · SoC integration, IP architecture and job FSM','FIPS 205: n=16 B, h=66, d=22, h′=3, a=6, k=33, w=16, WOTS len=35  /  One shared SHAKE256 core')
p.panel('soc-region',60,180,1110,1270,'A / SOC ARCHITECTURE')
p.box('cpu',100,290,300,180,'HOST CPU',('Driver / job submission','Configure IP and DMA','Handle replay and status'))
p.box('rom',470,290,300,180,'PROGRAM MEMORY',('Store firmware and driver code.',))
p.box('sysram',840,290,290,180,'SYSTEM DATA RAM',('Store job inputs and outputs.','Keep replay inputs unchanged.'),'memory')
p.box('sysbus',100,580,1030,65,'AXI4',())
for src,x in [('cpu',250),('rom',620),('sysram',985)]:p.edge(src+'-bus',src,'sysbus',ta=((x-100)/1030,0),both=True)
p.box('dma',100,730,420,200,'DMA ENGINE',('AXI4 control slave','AXI4 memory read/write master','MM2S → RX  /  TX → S2MM','DMA_DONE: transfer committed'))
p.box('soc-ip',720,730,410,200,'SLH-DSA ACCELERATOR IP',('Hardware executes SLH-DSA','AXI4 CSR + AXI4-Stream RX/TX','Separate FORS / XMSS control','One shared SHAKE256'),'green')
p.edge('dma-csr','sysbus','dma',sa=(103/1030,1),ta=(.25,0),kind='control',both=True,label=(215,670,180,'AXI4 / DMA CSR'))
p.edge('dma-master','dma','sysbus',sa=(.8,0),ta=(336/1030,1),both=True,label=(450,670,190,'AXI4 / memory master'))
p.edge('ip-csr','sysbus','soc-ip',sa=(825/1030,1),ta=(.5,0),kind='control',both=True,label=(940,670,180,'AXI4 / IP CSR'))
p.edge('rx','dma','soc-ip',sa=(1,.35),ta=(0,.35),label=(525,745,190,'AXI4-Stream / RX'))
p.edge('tx','soc-ip','dma',sa=(0,.75),ta=(1,.75),label=(525,910,190,'AXI4-Stream / TX'))
p.box('hostcontract',100,985,1030,225,'HOST / ACCELERATOR CONTRACT',('Sign: IP requests message replay; firmware starts the second MM2S pass.','Sign / KeyGen: check IP_DONE and DMA_DONE before consuming output RAM.','Verify: VERIFY_VALID / VERIFY_OK status; no mandatory TX payload.','CPU is the host and driver; it does not execute the full SLH-DSA algorithm.'),'ctrl')
p.box('scope',100,1230,1030,210,'INTEGRATION ITEMS TO SPECIFY',('Widths / CSR map / clock and reset / IRQ versus polling / stream framing','Core interface / RAM capacity / key provisioning / randomness / zeroization','KeyGen / Sign / Verify are shown as the design target; final scope remains open.'),'memory')
# Expand the SoC overview without compressing the accelerator detail.
def soc_xy(x,y):return 60+(x-60)*1.35,180+(y-180)*1.35
for c in p.root.findall('mxCell'):
 g=c.find('mxGeometry')
 if g is None:continue
 if c.get('vertex')=='1' and float(g.get('y','0'))>=180:
  x,y=soc_xy(float(g.get('x','0')),float(g.get('y','0')));g.set('x',str(x));g.set('y',str(y))
  for k in ('width','height'):g.set(k,str(float(g.get(k,'0'))*1.35))
 for pt in g.findall('.//mxPoint'):
  if pt.get('x') is not None:
   x,y=soc_xy(float(pt.get('x')),float(pt.get('y')));pt.set('x',str(x));pt.set('y',str(y))
p.nodes={i:(*soc_xy(x,y),w*1.35,h*1.35) for i,(x,y,w,h) in p.nodes.items()}
p.edges=[(i,a,b,[soc_xy(x,y) for x,y in pts]) for i,a,b,pts in p.edges]
transform='translate(60 180) scale(1.35) translate(-60 -180)'
p.bg=['<g transform="'+transform+'">'+''.join(p.bg)+'</g>']
p.svg_edges=['<g transform="'+transform+'">'+''.join(p.svg_edges)+'</g>']
p.fg=p.fg[:3]+['<g transform="'+transform+'">'+''.join(p.fg[3:])+'</g>']
# Add dedicated routing corridors without stretching block text or datapaths.
def expand_x(x):
 x=float(x)
 if x<=60:return x
 if x<90:return 60+(x-60)*5
 if x<=400:return x+120
 if x<500:return x+120+(x-400)*1.8
 return x+300
for cell in original.root.findall('mxCell'):
 g=cell.find('mxGeometry')
 if g is None:continue
 if cell.get('vertex')=='1':
  x=float(g.get('x','0')); w=float(g.get('width','0'))
  g.set('x',str(expand_x(x)))
  if cell.get('id') in ('ip-boundary','datapath-region','wrapper'):
   g.set('width',str(expand_x(x+w)-expand_x(x)))
 for pt in g.findall('.//mxPoint'):
  if pt.get('x'):pt.set('x',str(expand_x(pt.get('x'))))
original.nodes={k:(expand_x(x),y,expand_x(x+w)-expand_x(x) if k=='wrapper' else w,h) for k,(x,y,w,h) in original.nodes.items()}
original.edges=[(i,a,b,[(expand_x(x),y) for x,y in pts]) for i,a,b,pts in original.edges]
def widen_svg(fragment):
 root=ET.fromstring('<g>'+fragment+'</g>')
 for e in root.iter():
  if e.get('points'):
   e.set('points',' '.join(f'{expand_x(x)},{y}' for x,y in (p.split(',') for p in e.get('points').split())))
  for attr in ('x','cx'):
   if e.get(attr):
    x=float(e.get(attr))
    if attr=='x' and e.get('width') and float(e.get('width'))>1300:
     e.set('width',str(expand_x(x+float(e.get('width')))-expand_x(x)))
    e.set(attr,str(expand_x(x)))
 return ''.join(ET.tostring(e,encoding='unicode') for e in root)
original.bg=[widen_svg(v) for v in original.bg]
original.svg_edges=[widen_svg(v) for v in original.svg_edges]
original.fg=[widen_svg(v) for v in original.fg]
# Copy the complete accelerator as native cells with attached connectors.
skip={'number','heading','subtitle','footer','engine-mem-note'}
for c in original.root.findall('mxCell'):
 id=c.get('id')
 if id in ('0','1') or id in skip:continue
 c=copy.deepcopy(c);c.set('id','ip-'+id)
 for a in ('parent','source','target'):
  if c.get(a) and c.get(a) not in ('0','1'):c.set(a,'ip-'+c.get(a))
 g=c.find('mxGeometry')
 if g is not None:
  if c.get('vertex')=='1':g.set('x',str(float(g.get('x','0'))+2500))
  for point in g.findall('.//mxPoint'):
   if point.get('x'):point.set('x',str(float(point.get('x'))+2500))
 p.root.append(c)
for id,(x,y,w,h) in original.nodes.items():p.nodes['ip-'+id]=(x+2500,y,w,h)
for id,src,dst,pts in original.edges:p.edges.append(('ip-'+id,'ip-'+src,'ip-'+dst,[(x+2500,y) for x,y in pts]))
p.bg.append('<g transform="translate(2500 0)">'+''.join(original.bg)+'</g>')
p.svg_edges.append('<g transform="translate(2500 0)">'+''.join(original.svg_edges)+'</g>')
remove=('02 / ACCELERATOR','SLH-DSA IP · control, datapath and shared memory','Separate FORS / XMSS tree controllers','All engine datapaths access local RAM','Blue: data / request-result')
p.fg.append('<g transform="translate(2500 0)">'+''.join(s for s in original.fg if not any(t in s for t in remove))+'</g>')
p.text('zoom-caption',2358,510,65,'B / IP',13,COL['muted'],True)
# The connector is a view-reference, not a hardware/data connection.
p.edge('zoom-reference','soc-ip','ip-top',sa=(1,.12),ta=(0,.12),via=((1600,991.5),(1600,1300),(2350,1300),(2350,285.2)),kind='control',label=(2358,590,65,'IP detail'))
# Replace reference styling by neutral dotted, arrowless zoom annotation.
c=p.root.find("mxCell[@id='zoom-reference']");c.set('style',c.get('style').replace('dashPattern=6 4','dashPattern=1 4').replace('endArrow=block','endArrow=none').replace('strokeColor='+COL['control'],'strokeColor='+COL['muted']))
p.svg_edges[-1]=p.svg_edges[-1].replace(COL['control'],COL['muted']).replace('marker-end="url(#control-end)"','').replace('stroke-dasharray="7 5"','stroke-dasharray="1 4"')
fsm_existing=set(c.get('id') for c in p.root.findall('mxCell'))
fsm_bg=len(p.bg);fsm_fg=len(p.fg);fsm_svg=len(p.svg_edges)
p.panel('fsm-region',60,1500,4700,1420,'C / JOB FSM + OPERATION WORKFLOWS · functional integration baseline')
for id,x,title,body in [('idle',130,'IDLE',('Wait for START',)),('check',700,'CHECK / LOAD',('Validate job and load required context.',)),('execute',1270,'EXECUTE SELECTED MODE',('Expand into one operation row below.',)),('drain',1840,'FINISH I/O',('Wait for remaining input/output.',)),('done',2410,'DONE',('Latch result; host checks DMA completion.',))]:
 p.box(id,x,1600,400,115,title,body,'green' if id=='done' else 'ctrl')
p.box('error',2900,1600,400,115,'ERROR',('Latch fault and coordinate recovery.',),'ctrl')
for a,b,label in [('idle','check','START'),('check','execute','valid'),('execute','drain','mode done'),('drain','done','I/O complete')]:
 x=p.nodes[a][0]+400;p.edge(a+'-'+b,a,b,sa=(1,.5),ta=(0,.5),kind='blue',label=(x+5,1620,160,label))
p.edge('done-idle','done','idle',sa=(.5,0),ta=(.5,0),via=((2610,1470),(330,1470)),kind='blue',label=(800,1450,300,'acknowledge / clear'))
p.edge('execute-fault','execute','error',sa=(.8,0),ta=(.5,0),via=((1590,1560),(3100,1560)),kind='red',label=(2040,1580,470,'Job / transport / engine fault → ERROR'))
p.box('reading-note',3500,1600,1200,150,'HOW TO READ THIS FIGURE',('Top row: job states owned by Top Controller.','Lower rows: actions executed by modules, not extra hardware blocks.'),'memory')
p.box('overlap-note',3500,1780,1200,140,'I/O OVERLAP IS A SCHEDULING PROPOSAL',('RX can feed hashing as bytes arrive; TX can send ready signature portions if ordering and buffering permit.',),'memory')
p.text('fault-note',250,2780,2800,'CHECK / LOAD and FINISH I/O also report execution faults to ERROR. Recovery / clear returns IDLE; reset enters IDLE after initialization.',16)
rows=[
 ('kg',1930,'KEYGEN',[
 ('PREPARE KEY MATERIAL',('Top Controller: load three 16-byte seeds.','Exit: seed context ready; source TBD.')),
 ('GENERATE TOP ROOT',('XMSS/WOTS + hash service: build top tree.','Exit: PK.root ready (16 B).')),
 ('ASSEMBLE KEYS',('Top/Wrapper: serialize SK (64 B), PK (32 B).','Exit: key bytes retained or accepted.')),
 ('RETURN TO JOB FSM',('Top Controller: report mode completion.','Next: FINISH I/O settles remaining output.'))]),
 ('sign',2250,'SIGN',[
 ('GENERATE R',('Message Processing: PRFmsg over first pass.','Exit: R ready (16 B).')),
 ('REPLAY + COMPUTE DIGEST',('Host replays; Message Processing runs Hmsg.','Exit: md, tree and leaf indices ready.')),
 ('FORS SIGN + PUBLIC KEY',('FORS Engine: build signature and public key.','Exit: FORS key ready; output retained/accepted.')),
 ('HYPERTREE SIGN',('Top → XMSS → WOTS: sign 22 layers.','Exit: all signature elements produced.'))]),
 ('verify',2570,'VERIFY',[
 ('PARSE R + COMPUTE DIGEST',('Wrapper/Message Processing: read R; run Hmsg.','Exit: md, tree and leaf indices ready.')),
 ('RECONSTRUCT FORS KEY',('FORS Engine: use FORS signature and md.','Exit: candidate FORS public key ready.')),
 ('RECONSTRUCT TOP ROOT',('Top → XMSS → WOTS: reconstruct 22 layers.','Exit: candidate top root ready.')),
 ('COMPARE + REPORT RESULT',('Root Comparator: compare root with PK.root.','Exit: valid/ok; mismatch is normal failure.'))])]

xs=[250,1000,1750,2500]
for prefix,y,mode,steps in rows:
 p.text(prefix+'-mode',250,y-52,700,mode+' / OPERATION WORKFLOW',20,COL['control'],True)
 for i,((title,body),x) in enumerate(zip(steps,xs)):
  id=f'{prefix}-{i}';p.box(id,x,y,580,150,title,body,'ctrl' if i<3 else 'green')
  if i:p.edge(f'{prefix}-step-{i}',f'{prefix}-{i-1}',id,sa=(1,.5),ta=(0,.5),kind='blue')
 p.edge(prefix+'-dispatch','execute',prefix+'-0',sa=(.1,1),ta=(0,.5),via=((1310,1870),(180,1870),(180,y+75)),kind='blue')
 p.edge(prefix+'-complete',prefix+'-3','drain',sa=(1,.5),ta=(.5,1),via=((3230,y+75),(3230,1750),(2040,1750)),kind='blue')
 p.text(prefix+'-return',250,y+166,2830,'Each box shows action, owner and exit condition. Arrows show dependencies, not a cycle-level schedule; execution faults use ERROR.',15,COL['muted'])
p.edge('error-recover','error','idle',sa=(1,.5),ta=(0,.5),via=((3340,1657.5),(3340,2870),(90,2870),(90,1657.5)),kind='red',label=(1300,2890,500,'recover / clear → IDLE'))
p.text('fsm-note',140,2810,3100,'Implement and verify SHAKE service, WOTS, FORS and XMSS first; integrate this baseline, measure stalls/latency, then refine scheduling.',16)
c=p.root.find("mxCell[@id='fsm-region-title']");c.find('mxGeometry').set('x','400')
p.fg=[v.replace('x="80"','x="400"') if 'C / TOP CONTROLLER' in v else v for v in p.fg]
# Move the complete FSM below the taller SoC overview.
for c in p.root.findall('mxCell'):
 if c.get('id') in fsm_existing:continue
 g=c.find('mxGeometry')
 if g is None:continue
 if c.get('vertex')=='1':g.set('y',str(float(g.get('y','0'))+500))
 for pt in g.findall('.//mxPoint'):
  if pt.get('y') is not None:pt.set('y',str(float(pt.get('y'))+500))
for seq,start in ((p.bg,fsm_bg),(p.fg,fsm_fg),(p.svg_edges,fsm_svg)):
 seq[start:]=['<g transform="translate(0 500)">'+''.join(seq[start:])+'</g>']
fsm_ids=set(c.get('id') for c in p.root.findall('mxCell'))-fsm_existing
p.nodes={i:(x,y+500 if i in fsm_ids else y,w,h) for i,(x,y,w,h) in p.nodes.items()}
p.edges=[(i,a,b,[(x,y+500) for x,y in pts] if i in fsm_ids else pts) for i,a,b,pts in p.edges]
p.text('bus-note' ,2560,1420,2080,'Engine RAM connections are grouped through the memory service. Boxes show responsibilities, not mandatory separate RTL modules.',14,COL['muted'])
p.footer('Architecture: solid data, dashed control/status, dotted zoom. FSM: solid black normal flow, dashed red error/recovery. Gray: storage. Interfaces and timing remain TBD.')
# Correct Pure framing notation to make the two prefix bytes explicit.
for c in p.root.findall('mxCell'):
 v=c.get('value','')
 if 'Pure framing: 0 || |ctx| || ctx || M' in v:c.set('value',v.replace('Pure framing: 0 || |ctx| || ctx || M','Pure M′: 0x00 || ctx_len || ctx || M'))
p.fg=[s.replace('Pure framing: 0 || |ctx| || ctx || M','Pure M′: 0x00 || ctx_len || ctx || M') for s in p.fg]
# FSM exception: normal transitions are solid black; fault/recovery routes dashed red.
for eid in ('execute-fault','error-recover'):
 c=p.root.find(f"mxCell[@id='{eid}']");c.set('style',c.get('style').replace('strokeColor=#111111','strokeColor=#C62828'))
 label=p.root.find(f"mxCell[@id='{eid}-label']")
 if label is not None:label.set('style',label.get('style').replace('fontColor=#111111','fontColor=#C62828'))
for idx,fragment in enumerate(p.svg_edges):
 def recolor(m):
  v=m.group(0)
  if '1590,1560' in v or '3340,2870' in v:return v.replace('stroke="#111111"','stroke="#C62828"').replace('url(#red-end)','url(#fault-red-end)')
  return v
 p.svg_edges[idx]=re.sub(r'<polyline[^>]+/>',recolor,fragment)
p.bg.append('<defs><marker id="fault-red-end" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse"><path d="M 0 0 L 10 5 L 0 10 z" fill="#C62828"/></marker></defs>')
# Check every connector against every connection-label rectangle (absolute coordinates).
def segment_hits_rect(a,b,r):
 x,y,w,h=r; lo,hi=0.,1.;dx=b[0]-a[0];dy=b[1]-a[1]
 for q,d,mn,mx in ((a[0],dx,x,x+w),(a[1],dy,y,y+h)):
  if abs(d)<1e-9:
   if q<=mn or q>=mx:return False
  else:
   t1,t2=sorted(((mn-q)/d,(mx-q)/d));lo=max(lo,t1);hi=min(hi,t2)
   if lo>=hi:return False
 return True
label_hits=[]
for c in p.root.findall('mxCell'):
 if not c.get('id','').endswith('-label'):continue
 g=c.find('mxGeometry');r=tuple(float(g.get(k,'0')) for k in ('x','y','width','height'))
 for eid,_,_,pts in p.edges:
  if any(segment_hits_rect(a,b,r) for a,b in zip(pts,pts[1:])):label_hits.append((eid,c.get('id')))
(D/'arrow_label_check.json').write_text(json.dumps({'connector_label_intersections':label_hits},indent=2))
assert not label_hits,label_hits
p.save()
# Native parent-child containers preserve editable subsystem grouping.
panels=['soc-region','ip-ip-boundary','ip-datapath-region','fsm-region']
absolute={c.get('id'):tuple(float(c.find('mxGeometry').get(k,'0')) for k in ('x','y','width','height')) for c in p.root.findall('mxCell') if c.get('vertex')=='1'}
for name in panels:
 c=p.root.find(f"mxCell[@id='{name}']")
 c.set('style',c.get('style')+'container=1;pointerEvents=0;collapsible=0;')
for c in p.root.findall('mxCell'):
 id=c.get('id')
 if id not in absolute:continue
 x,y,w,h=absolute[id]
 candidates=[]
 for name in panels:
  if name==id:continue
  px,py,pw,ph=absolute[name]
  if px<=x and py<=y and x+w<=px+pw and y+h<=py+ph:candidates.append((pw*ph,name))
 if candidates:
  parent=min(candidates)[1];px,py,_,_=absolute[parent]
  c.set('parent',parent);g=c.find('mxGeometry');g.set('x',str(x-px));g.set('y',str(y-py))
ET.indent(mx,space='  ')
file=D/'SLH_DSA_Accelerator_SoC_Single_Page.drawio'
ET.ElementTree(mx).write(file,encoding='utf-8',xml_declaration=True)
root=ET.parse(file);assert len(root.findall('diagram'))==1
cells=root.findall('.//mxCell');ids=[c.get('id') for c in cells];assert len(ids)==len(set(ids))
for c in cells:
 for a in ('source','target','parent'):assert not c.get(a) or c.get(a) in ids
# The diagram IDs are native shapes, not embedded images.
assert not any('shape=image' in c.get('style','') for c in cells)
(D/'single_page_validation.json').write_text(json.dumps({'one_page':True,'native_cells':len(cells),'xml_reparsed':True,'all_references_valid':True,'geometry':reports},indent=2))
print(file)
print(json.dumps(reports,indent=2))
