from pathlib import Path
from html import escape
P=Path(__file__).parent/'merged';P.mkdir(exist_ok=True)
class D:
 def __init__(self,name,title,w=2000,h=1250):
  self.name=name;self.w=w;self.h=h;self.s=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs><marker id="a" markerWidth="9" markerHeight="9" refX="8" refY="4.5" orient="auto-start-reverse"><path d="M0,0 L8,4.5 L0,9" stroke="context-stroke" stroke-width="1.6" fill="none"/></marker></defs><rect width="100%" height="100%" fill="#fafcff"/><g font-family="DejaVu Sans,sans-serif">'];self.t(35,48,title,31,b=True)
 def t(self,x,y,v,z=20,c='#16334c',b=False):self.s.append(f'<text x="{x}" y="{y}" font-size="{z}" fill="{c}" font-weight="'+('bold'if b else 'normal')+'">'+escape(v)+'</text>')
 def b(self,x,y,w,h,title,ls=(),fill='#e5f0fc'):
  self.s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="8" fill="{fill}" stroke="#4c6b86" stroke-width="2"/>');self.t(x+15,y+30,title,22,b=True)
  for i,v in enumerate(ls):self.t(x+15,y+61+i*27,v,18)
 def l(self,ps,col='#246f9e',both=False,dash=False):self.s.append('<polyline points="'+' '.join(f'{x},{y}'for x,y in ps)+f'" fill="none" stroke="{col}" stroke-width="3" marker-end="url(#a)"'+(' marker-start="url(#a)"'if both else '')+(' stroke-dasharray="9 6"'if dash else '')+'/>')
 def save(self):self.s.append('</g></svg>');(P/(self.name+'.svg')).write_text(''.join(self.s))

a='#a66612';g='#287b65'
d=D('slh-dsa-ip-full','SLH-DSA IP — controller và datapath trong cùng một kiến trúc',2600,1550)
d.t(35,84,'Controller trái • Datapath trên phải • Bus / shared memory ở dưới • SoC wrapper ở đáy',23)
d.b(30,125,2540,1400,'SLH-DSA ACCELERATOR — một IP, một SHAKE256 dùng chung',fill='#ffffff')
d.b(75,240,440,735,'CONTROLLER / CONTROL LOGIC',['TOP JOB FSM','IDLE → CHECK/LOAD → EXECUTE','→ DRAIN → DONE; ERROR/recovery','','PRE / POST: framing / replay / offsets','FORS: indices / leaf / roots','HT: layer / tree / leaf scheduler','WOTS+: chains / capture / compression','Shared TreeHash / auth-path controller','','HASH COMMAND / OWNER','Một hash request đang xử lý','Latch opcode / ADRS / lengths','Source / destination; result accept','','RAM addr / read / write / ownership','Aux enable / sig capture / compare','Status / REPLAY_REQ / error / clear'],fill='#fff0d8')
d.b(625,240,1885,755,'DATAPATH — các khối xử lý dữ liệu dùng chung',fill='#f4f9fc')
d.b(660,300,405,195,'CONTEXT / AUX LOGIC',['SK.seed / SK.prf / PK.seed / PK.root','ADRS, digest / indices, opt_rand','base-w / checksum / node ordering','ADRS type change → clear fields','Seed / ADRS / operands → formatter'],fill='#eee6fa')
d.b(1150,300,670,195,'MESSAGE / SIGNATURE FRONT-END',['RX: keys / PK / R / M / ctx / signature','Pure framing: M′ = 0 || |ctx| || ctx || M','TX: R || SIG_FORS || SIG_HT; key output','Offsets / lengths; RX/TX FIFOs; backpressure','WOTS capture / bypass cả trường hợp 0 bước'],fill='#ddf3e7')
d.b(1930,300,540,195,'ROOT COMPARATOR',['Candidate root + PK.root từ context','Compare khi verify đã đủ dữ liệu','VERIFY_VALID / VERIFY_OK → controller','Sai chữ ký khác lỗi bus / DMA'],fill='#ddf3e7')
d.b(660,655,430,220,'INPUT MUX / FORMATTER',['Context / RAM / RX / chain value','Prefix và payload theo opcode','PRF / F / H / T_l / PRFmsg / Hmsg','Input / output length; byte order','Mỗi F nhận ADRS đã cập nhật'])
d.b(1190,655,345,220,'SHAKE ADAPTER',['Fresh hash per request','Absorb / squeeze sequencing','Padding tùy core hiện có','req/rsp + handshake','Interface / width: cần chốt'])
d.b(1635,655,350,220,'SHAKE256 CORE',['IP đã có của bạn','Một core duy nhất dùng chung','Latency: chưa xác minh','Không giả định multi-context','Không vẽ lại Keccak RTL'],fill='#ddf3e7')
d.b(2085,655,385,220,'RESULT / ROUTER',['Data + valid; owner FSM','Hold khi consumer stalled','Feedback / RAM / root compare','Release khi consumer accept'])
for x,y in [(1090,1190),(1535,1635),(1985,2085)]:d.l([(x,760),(y,760)])
d.l([(790,495),(790,655)]);d.t(810,580,'seed / ADRS',20)
d.l([(1290,495),(1290,560),(975,560),(975,655)]);d.t(1350,546,'M′ stream',20)
d.l([(2250,655),(2250,495)],g);d.t(2270,580,'candidate root',19,g)
d.l([(2250,875),(2250,930),(885,930),(885,875)]);d.t(1150,915,'CHAIN FEEDBACK — dữ liệu F_j → F_(j+1); mỗi F là một hash mới',20)
# Control and completion corridors outside datapath boundary.
d.l([(515,335),(565,335),(565,205),(1370,205),(1370,240)],a,dash=True)
d.t(700,191,'CONTROL: req / opcode / lengths / enable / capture / compare',20,a)
d.l([(2510,755),(2535,755),(2535,1018),(550,1018),(550,420),(515,420)],a,dash=True)
d.t(1270,1009,'COMPLETION: hash / aux / compare / I/O status → controller',19,a)
# Internal bus mirrors the reference sketch. Controller owns memory requests.
d.b(625,1080,1885,70,'LOCAL DATA BUS / MEMORY CONTROLLER — read/write data, address, arbitration và ownership',fill='#dcebf5')
d.b(625,1210,1885,145,'SHARED SRAM / BRAM + STAGING',['Tree stack / nodes / authentication paths • WOTS endpoints: len × n bytes → T_len • FORS roots → T_k','Context load/save • Signature / RX/TX staging • Capacity / ports cần tính theo parameter set'],fill='#eee6fa')
d.l([(1570,1150),(1570,1210)],both=True)
d.l([(705,1080),(705,970),(700,970),(700,875)]);d.t(730,1058,'RAM operands',19)
d.l([(2420,875),(2420,1080)]);d.t(2160,1058,'result → RAM',19)
# Upper blocks reach memory through gaps between pipeline modules.
d.l([(1065,400),(1130,400),(1130,1080)],both=True)
d.l([(1820,400),(1870,400),(1870,600),(2035,600),(2035,1080)],both=True)
# White underpasses at unrelated crossings.
for x,y in [(1130,560),(1130,760),(1130,930),(2035,760),(2035,930)]:
 d.s.append(f'<path d="M {x-12},{y} H {x+12}" stroke="white" stroke-width="10"/><path d="M {x-12},{y} H {x+12}" stroke="#246f9e" stroke-width="3"/>')
d.l([(515,800),(585,800),(585,1175),(1210,1175),(1210,1210)],a,dash=True)
d.t(690,1170,'MEMORY CONTROL: addr / rd / wr / owner',19,a)
d.b(75,1060,440,180,'JOB / I/O POLICY',['REPLAY_REQ → CSR/IRQ → driver','CPU chạy MM2S lượt ký thứ hai','M/ctx ổn định qua hai lượt','IP_DONE + DMA_DONE trước dùng output'],fill='#fff0d8')
d.b(75,1440,2435,75,'SOC WRAPPER — CSR SLAVE + RX/TX STREAMS + STATUS / IRQ',fill='#ddf3e7')
# Boundary at bottom adjusted to contain wrapper.
d.l([(295,975),(295,1060)],a,both=True,dash=True)
d.l([(295,1240),(295,1440)],a,both=True,dash=True);d.t(320,1370,'command / status',19,a)
d.l([(1690,1355),(1690,1440)],both=True);d.t(1720,1400,'RX / TX staging',19)
d.t(75,1540,'clk/reset • CSR ↔ system bus • RX/TX ↔ DMA • IRQ → CPU   |   Xanh: data; cam: control; xanh lá: verify; tím: memory.',19)
d.save()
