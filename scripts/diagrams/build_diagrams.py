"""Generate native draw.io cells and matching SVG previews. No bitmap nodes."""
from pathlib import Path
from xml.etree import ElementTree as ET
from html import escape
import json, subprocess
from concise_labels import BODIES, TITLES

OUT = Path(__file__).resolve().parents[2] / 'design/slh-dsa/diagrams/current'
COL = {k:'#111111' for k in ('ink','muted','line','blue','control','teal','red')}
COL.update(data='#FFFFFF',ctrl='#FFFFFF',memory='#F2F2F2',green='#FFFFFF',white='#FFFFFF',bg='#FFFFFF')
mx=ET.Element('mxfile',host='app.diagrams.net',agent='PQC diagram generator',version='24.7.17',type='device',compressed='false')
reports=[]
pages=[]

class Page:
 def __init__(self,name,slug,w,h):
  self.name,self.slug,self.w,self.h=name,slug,w,h
  pages.append(self)
  d=ET.SubElement(mx,'diagram',id=slug,name=name)
  model=ET.SubElement(d,'mxGraphModel',dx=str(w),dy=str(h),grid='1',gridSize='10',guides='1',tooltips='1',connect='1',arrows='1',fold='1',page='1',pageScale='1',pageWidth=str(w),pageHeight=str(h),math='0',shadow='0',background=COL['bg'])
  self.root=ET.SubElement(model,'root');ET.SubElement(self.root,'mxCell',id='0');ET.SubElement(self.root,'mxCell',id='1',parent='0')
  self.nodes={};self.edges=[];self.serial=0;self.bg=[];self.svg_edges=[];self.fg=[]
 def cell(self,id,value,style,x,y,w,h,parent='1'):
  c=ET.SubElement(self.root,'mxCell',id=id,value=value,style=style,vertex='1',parent=parent)
  ET.SubElement(c,'mxGeometry',x=str(x),y=str(y),width=str(w),height=str(h),attrib={'as':'geometry'})
  return c
 def text(self,id,x,y,w,text,size=16,color=None,bold=False,h=30):
  color=color or COL['ink']
  self.cell(id,escape(text),f'text;html=1;align=left;verticalAlign=middle;whiteSpace=wrap;overflow=hidden;spacing=0;fontFamily=Helvetica;fontSize={size};fontColor={color};fontStyle={1 if bold else 0};',x,y,w,h)
  self.fg.append(f'<text x="{x}" y="{y+h/2+size*.34}" fill="{color}" font-size="{size}" font-weight="{700 if bold else 400}">{escape(text)}</text>')
 def panel(self,id,x,y,w,h,title):
  self.cell(id, '',f'rounded=0;fillColor=#FFFFFF;strokeColor={COL["line"]};strokeWidth=1.5;connectable=0;',x,y,w,h)
  self.bg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="0" fill="white" stroke="{COL["line"]}" stroke-width="1.5"/>')
  self.text(id+'-title',x+20,y+12,min(w-40,len(title)*10),title,16,COL['muted'],True)
 def box(self,id,x,y,w,h,title,body=(),kind='data',ellipse=False):
  title=TITLES.get(id,title)
  body=BODIES.get(id,tuple(body[:2]))
  body=tuple(line if line.endswith('.') else line+'.' for line in body)
  note=id in ('hostcontract','scope')
  align='left' if note else 'center'
  valign='top' if note else 'middle'
  fill=COL[kind];stroke='#111111'
  bus=id in ('sysbus','apb-bus','fabric')
  shape='shape=doubleArrow;arrowWidth=0.6;arrowSize=0.08' if bus else ('ellipse' if ellipse else 'rounded=0')
  value='<div style="font-size:18px;font-weight:bold;margin-bottom:'+('8' if body else '0')+'px">'+escape(title)+'</div>'+('<div style="font-size:18px;line-height:1.35">'+'<br>'.join(escape(l) for l in body)+'</div>' if body else '')
  self.cell(id,value,f'{shape};whiteSpace=wrap;html=1;fillColor={fill};strokeColor={stroke};strokeWidth=1.5;fontColor={COL["ink"]};fontFamily=Helvetica;align={align};verticalAlign={valign};spacing=0;spacingLeft=18;spacingRight=18;spacingTop=12;spacingBottom=8;overflow=hidden;',x,y,w,h)
  self.nodes[id]=(x,y,w,h)
  if bus:
   tip=min(30,h*.45); inset=h*.2
   points=[(x,y+h/2),(x+tip,y),(x+tip,y+inset),(x+w-tip,y+inset),(x+w-tip,y),(x+w,y+h/2),(x+w-tip,y+h),(x+w-tip,y+h-inset),(x+tip,y+h-inset),(x+tip,y+h)]
   self.bg.append('<polygon points="'+' '.join(f'{px},{py}' for px,py in points)+f'" fill="{fill}" stroke="{stroke}" stroke-width="1.5"/>')
  elif ellipse:self.bg.append(f'<ellipse cx="{x+w/2}" cy="{y+h/2}" rx="{w/2}" ry="{h/2}" fill="{fill}" stroke="{stroke}" stroke-width="1.5"/>')
  else:self.bg.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="0" fill="{fill}" stroke="{stroke}" stroke-width="1.5"/>')
  from PIL import ImageFont
  font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',18)
  lines=[]
  for sentence in body:
   line=''
   for word in sentence.split():
    candidate=(line+' '+word).strip()
    if line and font.getlength(candidate)>w-36:lines.append(line);line=word
    else:line=candidate
   if line:lines.append(line)
  tx=x+18 if note else x+w/2
  anchor='start' if note else 'middle'
  ty=y+33 if note else y+h/2-(len(lines)*25+29)/2+18
  self.fg.append(f'<text x="{tx}" y="{ty}" text-anchor="{anchor}" font-size="18" font-weight="700" fill="{COL["ink"]}">{escape(title)}</text>')
  for i,l in enumerate(lines):self.fg.append(f'<text x="{tx}" y="{ty+31+i*25}" text-anchor="{anchor}" font-size="18" fill="{COL["ink"]}">{escape(l)}</text>')
 def edge(self,id,src,dst,sa=(.5,1),ta=(.5,0),via=(),kind='blue',both=False,label=None):
  color=COL[kind];dash=kind in ('control','red')
  buses=('sysbus','apb-bus','fabric')
  if src in buses and sa[1] in (0,1) and 0<sa[0]<1:sa=(sa[0],.2 if sa[1]==0 else .8)
  if dst in buses and ta[1] in (0,1) and 0<ta[0]<1:ta=(ta[0],.2 if ta[1]==0 else .8)
  style=f'edgeStyle=none;rounded=0;orthogonalLoop=1;jettySize=auto;html=1;endArrow=block;endFill=1;endSize=12;strokeColor={color};strokeWidth=2;exitX={sa[0]};exitY={sa[1]};exitDx=0;exitDy=0;entryX={ta[0]};entryY={ta[1]};entryDx=0;entryDy=0;'
  if src in buses:style+='exitPerimeter=0;'
  if dst in buses:style+='entryPerimeter=0;'
  if both:style+='startArrow=block;startFill=1;startSize=12;'
  if dash:style+='dashed=1;dashPattern=6 4;'
  c=ET.SubElement(self.root,'mxCell',id=id,style=style,edge='1',parent='1',source=src,target=dst)
  g=ET.SubElement(c,'mxGeometry',relative='1',attrib={'as':'geometry'})
  if via:
   arr=ET.SubElement(g,'Array',attrib={'as':'points'})
   for x,y in via:ET.SubElement(arr,'mxPoint',x=str(x),y=str(y))
  def anchor(n,a):
   x,y,w,h=self.nodes[n];return x+w*a[0],y+h*a[1]
  pts=[anchor(src,sa),*via,anchor(dst,ta)]
  self.edges.append((id,src,dst,pts))
  attr='stroke-dasharray="7 5"' if dash else ''
  self.svg_edges.append(f'<polyline points="'+ ' '.join(f'{x},{y}' for x,y in pts)+f'" fill="none" stroke="{color}" stroke-width="2" stroke-linejoin="round" marker-end="url(#{kind}-end)" '+(f'marker-start="url(#{kind}-start)" ' if both else '')+attr+'/>')
  if label:
   lx,ly,lw,txt=label
   ly-=12
   from PIL import ImageFont
   font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',18)
   lines=[];line=''
   for word in txt.split():
    candidate=(line+' '+word).strip()
    if line and font.getlength(candidate)>lw-4:lines.append(line);line=word
    else:line=candidate
   if line:lines.append(line)
   lh=max(28,len(lines)*22+6)
   self.cell(id+'-label',escape(txt),f'text;html=1;whiteSpace=wrap;align=center;verticalAlign=middle;fontFamily=Helvetica;fontSize=18;fontStyle=1;fontColor={color};fillColor=#FFFFFF;strokeColor=none;spacing=1;',lx,ly,lw,lh)
   top=ly+lh/2-(len(lines)-1)*11+6
   spans=''.join(f'<tspan x="{lx+lw/2}" y="{top+i*22}">{escape(line)}</tspan>' for i,line in enumerate(lines))
   self.fg.append(f'<rect x="{lx}" y="{ly}" width="{lw}" height="{lh}" rx="0" fill="white"/><text text-anchor="middle" fill="{color}" font-size="18" font-weight="700">{spans}</text>')
 def heading(self,num,title,subtitle):
  self.text('number',60,32,400,num,15,COL['teal'],True)
  self.text('heading',60,66,self.w-120,title,34,bold=True,h=48)
  self.text('subtitle',60,120,self.w-120,subtitle,16,COL['muted'])
 def footer(self,caption):
  self.text('footer',60,self.h-60,self.w-120,caption,13,COL['muted'])
 def save(self):
  defs=[]
  for kind in ['blue','control','teal','red']:
   for dr in ['end','start']:
    defs.append(f'<marker id="{kind}-{dr}" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="8" markerHeight="8" orient="auto-start-reverse"><path d="M 0 0 L 10 5 L 0 10 z" fill="{COL[kind]}"/></marker>')
  svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="{self.w}" height="{self.h}" viewBox="0 0 {self.w} {self.h}"><defs>'+''.join(defs)+f'</defs><rect width="100%" height="100%" fill="{COL["bg"]}"/><g font-family="Arial, Helvetica, sans-serif">'+''.join(self.bg+self.svg_edges+self.fg)+'</g></svg>'
  for label_cell in list(self.root):
   if label_cell.get('id','').endswith('-label'):
    self.root.remove(label_cell);self.root.append(label_cell)
  (OUT/(self.slug+'.svg')).write_text(svg)
  subprocess.run(['rsvg-convert',str(OUT/(self.slug+'.svg')),'-o',str(OUT/(self.slug+'.png'))],check=True)
  intersections=[]
  for id,src,dst,pts in self.edges:
   for (ax,ay),(bx,by) in zip(pts,pts[1:]):
    for n,(x,y,w,h) in self.nodes.items():
     if n in (src,dst):continue
     hit=(abs(ax-bx)<.01 and x+1<ax<x+w-1 and max(min(ay,by),y+1)<min(max(ay,by),y+h-1)) or (abs(ay-by)<.01 and y+1<ay<y+h-1 and max(min(ax,bx),x+1)<min(max(ax,bx),x+w-1))
     if hit:intersections.append([id,n])
  reports.append({'page':self.name,'blocks':len(self.nodes),'connectors':len(self.edges),'unrelated_block_crossings':intersections})

p=Page('01 · SoC integration','01-soc-integration',1700,1050)
p.heading('01 / SYSTEM','SLH-DSA accelerator on SoC','Host-managed DMA • Full-algorithm hardware IP • Functional integration view')
p.box('cpu',90,220,390,180,'HOST CPU',('SLH-DSA driver / job submission','Configure IP CSR and DMA CSR','Handle replay, status and completion'))
p.box('program',640,220,380,180,'PROGRAM MEMORY',('Firmware / driver code','CPU stack and runtime data'))
p.box('systemram',1180,220,430,180,'SYSTEM DATA MEMORY',('Message / context / keys / signature','Keep M and context stable for replay','Physical memory type: TBD'),kind='memory')
p.box('interconnect',90,480,1520,65,'SYSTEM INTERCONNECT',(),kind='data')
p.edge('cpu-bus','cpu','interconnect',ta=(195/1520,0),both=True)
p.edge('program-bus','program','interconnect',ta=(740/1520,0),both=True)
p.edge('ram-bus','systemram','interconnect',ta=(1305/1520,0),both=True)
p.box('dma',90,650,540,210,'DMA ENGINE',('Control slave: configured by CPU','Memory master: system RAM read/write','MM2S → IP RX  /  IP TX → S2MM','DMA_DONE: memory transfer complete'))
p.box('ip',1070,650,540,210,'SLH-DSA ACCELERATOR IP',('KeyGen / Sign / Verify','CSR slave + RX/TX stream wrapper','Separate FORS and XMSS tree control','One shared SHAKE256 core'),kind='green')
p.edge('dma-control','interconnect','dma',sa=(180/1520,1),ta=(1/3,0),both=True,label=(115,580,290,'DMA CSR slave'))
p.edge('dma-memory','dma','interconnect',sa=(.75,0),ta=(405/1520,1),both=True,label=(430,610,185,'Memory master'))
p.edge('ip-control','interconnect','ip',sa=(1250/1520,1),ta=(.5,0),kind='control',both=True,label=(1250,580,180,'IP CSR / status'))
p.edge('rx-stream','dma','ip',sa=(1,.38),ta=(0,.38),label=(720,700,260,'MM2S → RX: input stream'))
p.edge('tx-stream','ip','dma',sa=(0,.75),ta=(1,.75),label=(720,820,260,'TX → S2MM: output stream'))
p.text('soc-note',90,905,1520,'Driver checks IP_DONE and DMA_DONE before using output memory. Verify returns status without a required TX payload.',15)
p.footer('Proposed AXI integration; protocol widths, address map, clocks and IRQ routing remain to be specified. CPU runs the driver; IP executes SLH-DSA.')
p.save()

p=Page('02 · Accelerator architecture','02-accelerator-architecture',1900,1510)
p.heading('02 / ACCELERATOR','SLH-DSA IP · control, datapath and shared memory','Separate FORS / XMSS tree controllers • One shared SHAKE256 • Editable functional architecture')
p.panel('ip-boundary',60,180,1780,1220,'SLH-DSA ACCELERATOR  /  IP BOUNDARY')
p.panel('datapath-region',460,230,1340,700,'ENGINE DATAPATHS + SHARED HASH SERVICE')
p.box('top',90,260,310,210,'TOP CONTROLLER',('Job FSM / latched operation','KeyGen / Sign / Verify dispatch','Hypertree layer / tree / leaf','Command and completion owner','Replay / I/O phases / errors'),kind='ctrl')
p.box('msg',90,535,310,220,'MESSAGE PROCESSING',('Pure framing: 0 || |ctx| || ctx || M','Sign: PRFmsg → R → replay','Sign / Verify: Hmsg','Extract md, idx_tree, idx_leaf','Hash-service client'),kind='ctrl')
p.box('compare',90,1030,310,150,'ROOT COMPARATOR',('Candidate root vs PK.root','Enable after valid Verify input','VERIFY_VALID / VERIFY_OK'),kind='green')
p.box('fors',500,290,380,210,'FORS ENGINE',('Own tree controller + datapath','md → FORS indices / secret leaves','Stack / auth paths / roots / ADRS','Sign + pk / pk from signature','Calls PRF / F / H / T_L'))
p.box('xmss',940,290,380,210,'XMSS ENGINE',('Own tree controller + datapath','One tree / layer per command','Stack / nodes / auth paths / ADRS','RootGen / Sign + root / pk from sig','Calls WOTS engine and H'))
p.box('wots',1380,290,380,210,'WOTS+ ENGINE',('Base-w / checksum / chain control','pkGen / Sign / pk from signature','Chain value registers + ADRS','Zero-step capture / endpoint staging','Calls PRF / F / T_L'))
p.edge('top-fors','top','fors',sa=(1,82.5/210),ta=(0,.25),kind='control',both=True,label=(405,290,90,'cmd / rsp'))
p.edge('top-xmss','top','xmss',sa=(.98,0),ta=(.5,0),via=((393.8,212),(1130,212)),kind='control',both=True,label=(640,230,280,'XMSS cmd / completion'))
p.edge('xmss-wots','xmss','wots',sa=(1,.4),ta=(0,.4),kind='control',both=True,label=(1322,333,56,'call'))
p.edge('top-msg','top','msg',kind='control',both=True,label=(260,492,230,'prepare / digest ready'))
p.box('hash-service',500,570,1260,60,'HASH COMMAND ARBITER  /  OWNER + ADRS SNAPSHOT  /  ONE REQUEST IN FLIGHT',(),kind='ctrl')
for n,x in [('fors',690),('xmss',1130),('wots',1570)]:p.edge(n+'-hash',n,'hash-service',ta=((x-500)/1260,0),both=True,label=(x+20,530,164,'hash request / result'))
p.edge('msg-hash','msg','hash-service',sa=(1,.25),ta=(0,.5),via=((475,590),(475,600)),kind='control',both=True)
p.box('formatter',500,710,280,150,'INPUT MUX / FORMATTER',('Opcode-specific prefix + payload','PRF / F / H / T_L / PRFmsg / Hmsg','Context / RAM / message bytes','Byte order and length handling'))
p.box('adapter',840,710,250,150,'SHAKE ADAPTER',('New hash per request','Absorb / squeeze control','Core protocol translation','Padding / ports: inspect core'))
p.box('shake',1150,710,270,150,'SHAKE256 CORE',('Existing third-party IP','One shared instance','Full XOF vs permutation: TBD','Latency / ports: unverified'),kind='green')
p.box('result',1480,710,280,150,'RESULT / ROUTER',('Hold data and valid on stall','Return to request owner','RAM / chain / digest / root','Release on consumption'))
p.edge('arbiter-adapter','hash-service','adapter',sa=(465/1260,1),ta=(.5,0),kind='control',label=(985,655,180,'opcode / lengths'))
p.edge('format-adapter','formatter','adapter',sa=(1,.5),ta=(0,.5))
p.edge('adapter-shake','adapter','shake',sa=(1,.5),ta=(0,.5))
p.edge('shake-result','shake','result',sa=(1,.5),ta=(0,.5))
p.edge('chain-feedback','result','formatter',sa=(.5,1),ta=(.5,1),via=((1620,900),(640,900)),label=(790,878,690,'WOTS chain feedback: fresh hash per step'))
p.box('fabric',500,985,1260,65,'LOCAL DATA BUS / MEMORY CONTROL  ·  ADDRESS + READ/WRITE + ARBITRATION + OWNERSHIP',())
p.edge('ram-operands','fabric','formatter',sa=(.02,0),ta=(25.2/280,1),both=True)
p.edge('result-ram','result','fabric',sa=(.92,1),ta=(1237.6/1260,0),label=(1535,945,185,'Result write / ack'))
p.box('ram',500,1110,780,130,'SHARED SRAM / BRAM + STAGING',('Separate FORS / XMSS scratch regions; tree nodes and authentication paths','WOTS endpoints → T_len; FORS roots → T_k; signature / RX / TX staging','Buffer capacities, ports and lifetimes: TBD'),kind='memory')
p.box('context',1340,1110,420,130,'KEY / JOB-STATE STORAGE',('Logical view; RTL placement: TBD','Keys / parameters / R / md / indices','ADRS is local to each engine'),kind='memory')
p.edge('fabric-ram','fabric','ram',sa=(390/1260,1),both=True)
p.edge('fabric-context','fabric','context',sa=(1050/1260,1),both=True)
p.edge('message-mem','msg','fabric',sa=(1,.8),ta=(0,.5),via=((455,711),(455,1007.5)),both=True)
p.edge('compare-mem','fabric','compare',sa=(.04,.8),ta=(1,.5),via=((550.4,1060),(420,1060),(420,1105)),kind='teal',both=True,label=(100,985,295,'Root operands via RAM'))
p.box('wrapper',90,1310,1670,65,'SOC WRAPPER  ·  AXI4 CSR  +  AXI4-STREAM RX/TX FIFOs  +  FRAMING  +  STATUS / IRQ',(),kind='green')
p.edge('wrapper-memory','wrapper','ram',sa=(.5,0),ta=(.65,1),via=((925,1275),(1007,1275)),both=True,label=(1040,1260,200,'RX / TX staging'))
p.edge('wrapper-top','wrapper','top',sa=(0,.5),ta=(0,.6),via=((64,1342.5),(64,386)),kind='control',both=True)
p.text('engine-mem-note',60,1410,1780,'All engine datapaths access local RAM through the memory service; grouped read/write links are summarized here.',14,COL['muted'])
p.text('wrapper-ports',110,1380,1630,'clk / reset     •     AXI4 ↔ system interconnect     •     AXI4-Stream ↔ DMA     •     IRQ / status → host CPU',14,COL['muted'])
p.footer('Blue: data / request-result  •  Amber dashed: control / completion  •  Violet: storage  •  Green: I/O / compare / existing core. Functional proposal, not RTL port specification.')
p.save()

p=Page('03 · Controller FSM','03-controller-fsm',1700,1110)
p.heading('03 / CONTROL','Job lifecycle and algorithm ownership','Job-level state transitions • Separate tree controllers • Shared hash and memory services')
for id,x,title,body in [('idle',100,'IDLE',('Wait for START',)),('load',490,'CHECK / LOAD',('Validate job and load context',)),('exec',880,'EXECUTE',('Dispatch algorithm commands',)),('drain',1270,'DRAIN',('Finish required I/O transfers',))]:p.box(id,x,250,300,120,title,body,'ctrl')
p.box('done',1270,475,300,120,'DONE',('Latched status / result / IRQ',),'green')
p.box('error',490,475,300,120,'ERROR',('Report fault; recover / clear',),'ctrl')
p.edge('idle-load','idle','load',sa=(1,.5),ta=(0,.5),kind='control',label=(405,278,80,'START'))
p.edge('load-exec','load','exec',sa=(1,.5),ta=(0,.5),kind='control',label=(795,278,80,'valid'))
p.edge('exec-drain','exec','drain',sa=(1,.5),ta=(0,.5),kind='control',label=(1185,278,80,'finished'))
p.edge('drain-done','drain','done',kind='control',label=(1420,405,150,'I/O complete'))
p.edge('done-idle','done','idle',sa=(.5,1),ta=(.5,1),via=((1420,650),(250,650)),kind='control',label=(920,638,240,'acknowledge / clear'))
p.edge('load-error','load','error',kind='red',label=(660,410,180,'validation / load fault'))
p.edge('exec-error','exec','error',sa=(.5,1),ta=(1,.3),via=((1030,430),(825,430),(825,511)),kind='red')
p.edge('drain-error','drain','error',sa=(.15,1),ta=(1,.7),via=((1315,450),(850,450),(850,559)),kind='red')
p.edge('error-idle','error','idle',sa=(0,.5),ta=(0,.5),via=((60,535),(60,310)),kind='red',label=(185,523,260,'recover / clear / reset'))
p.box('top-ownership',90,730,460,240,'TOP / HYPERTREE SCHEDULER',('Sign: message prep → FORS pk → HT','HT: call XMSS per layer; pass roots','KeyGen: highest-layer XMSS root','Verify: final root → comparator','Own completion / replay / errors'),'ctrl')
p.box('engine-ownership',620,730,470,240,'ENGINE CONTROLLERS',('FORS: private tree state / auth paths','XMSS: private tree state / auth paths','XMSS owns WOTS command dispatch','WOTS: chains / checksum / capture','No shared TreeHash controller'),'data')
p.box('services',1160,730,450,240,'SHARED SERVICES',('SHAKE: one accepted request at a time','Latch owner / opcode / ADRS snapshot','RAM: read / write / acknowledgement','Hold output stable under backpressure','Separate engines do not imply 2 hashes'),'memory')
p.text('verify-note',90,1000,1520,'Verify: no mandatory TX payload. Invalid signature → VERIFY_OK=0; transport / engine faults use error status.',15)
p.footer('Reset enters IDLE after initialization. Detailed START-while-busy, abort, clear and zeroization semantics remain to be specified.')
p.save()

ET.indent(mx,space='  ')
path=OUT/'SLH_DSA_Accelerator_SoC.drawio'
ET.ElementTree(mx).write(path,encoding='utf-8',xml_declaration=True)
parsed=ET.parse(path)
for d in parsed.findall('diagram'):
 cells=d.findall('.//mxCell');ids=[c.get('id') for c in cells]
 assert len(ids)==len(set(ids)),d.get('name')
 for c in cells:
  for a in ('parent','source','target'):
   assert not c.get(a) or c.get(a) in ids,(d.get('name'),c.get('id'),a)
 assert not any('shape=image' in c.get('style','') for c in cells)
(OUT/'validation.json').write_text(json.dumps({'native_editable_pages':len(reports),'pages':reports,'xml_reparsed':True,'unique_ids_per_page':True,'references_valid':True,'embedded_bitmap_nodes':0},indent=2))
print(json.dumps(reports,indent=2))
