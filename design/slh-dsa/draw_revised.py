from pathlib import Path
from html import escape
P=Path(__file__).parent
W,H=2600,2370
s=[f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs><marker id="arrow" markerWidth="9" markerHeight="9" refX="8" refY="4.5" orient="auto-start-reverse"><path d="M0,0 L8,4.5 L0,9" fill="none" stroke="context-stroke" stroke-width="1.6"/></marker></defs><rect width="2600" height="2370" fill="#f3f7fb"/><g font-family="DejaVu Sans,sans-serif">']
blue='#246fa1';amber='#a9650e';green='#22826b'
def t(x,y,v,z=21,c='#18334c',b=False):s.append(f'<text x="{x}" y="{y}" font-size="{z}" fill="{c}" font-weight="'+('bold' if b else 'normal')+'">'+escape(v)+'</text>')
def box(x,y,w,h,title,lines=(),fill='#e4effb',z=23):
 s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="{fill}" stroke="#55758f" stroke-width="2"/>');t(x+18,y+34,title,z,b=True)
 for i,v in enumerate(lines):t(x+18,y+69+29*i,v,20)
def panel(y,h,title):
 s.append(f'<rect x="30" y="{y}" width="2540" height="{h}" rx="14" fill="white" stroke="#adc2d2" stroke-width="2"/>');t(55,y+39,title,28,b=True)
def line(pts,c=blue,both=False,dash=False):s.append('<polyline points="'+' '.join(f'{x},{y}'for x,y in pts)+f'" fill="none" stroke="{c}" stroke-width="3" marker-end="url(#arrow)"'+(' marker-start="url(#arrow)"'if both else '')+(' stroke-dasharray="9 7"'if dash else '')+'/>')
def port(x,y,label):t(x,y,label,19,amber,True)
t(40,48,'SLH-DSA IP / SoC — kiến trúc sửa sau review',38,b=True)
t(40,85,'REV. B • Một SHAKE256 • Một hash request đang xử lý • Shared TreeHash • DMA replay do firmware điều phối',23)
panel(110,370,'A  /  TÍCH HỢP SoC — các cổng control, memory và stream được phân biệt')
box(80,180,410,100,'CPU / DRIVER',['Cấu hình IP + DMA; xử lý replay'])
box(660,180,400,100,'ROM / PROGRAM RAM',['Firmware, stack CPU'])
box(1230,180,450,100,'DATA MEMORY',['M và ctx ổn định qua 2 lượt ký'])
box(1880,180,620,100,'DMA',['CSR slave + memory master; MM2S / S2MM'])
box(80,340,1600,62,'SYSTEM INTERCONNECT — AXI đề xuất; width / address map cần chốt',fill='#dcebf7')
for x in [285,860,1455]:line([(x,280),(x,340)],both=True)
line([(2020,280),(2020,310),(1630,310),(1630,340)],both=True);t(1700,303,'CSR + memory traffic',19)
box(1880,340,620,100,'SLH-DSA IP',['CSR slave; RX input / TX output; status'],fill='#ddf3e8')
line([(1680,372),(1880,372)],both=True);t(1750,356,'IP CSR',19)
line([(2340,280),(2340,340)],both=True);t(2360,317,'RX / TX',19)
t(80,448,'CPU: IP status/IRQ hoặc polling; đồng thời kiểm tra DMA completion. Clock/reset chung là đề xuất ban đầu; khác clock thì cần CDC.',21)
panel(505,505,'B  /  CONTROL PLANE — FSM phát lệnh; các phép dữ liệu nằm trong datapath ở phần C')
box(80,580,460,250,'TOP JOB CONTROLLER',['IDLE → CHECK/LOAD → EXECUTE','→ DRAIN → DONE; ERROR/recovery','KeyGen / Sign / Verify dispatch','START khi BUSY; clear / abort','REPLAY_REQ → CSR/IRQ → driver','Driver chạy lại MM2S; IP đợi RX'],fill='#fff0d6')
# hierarchy with functional FSMs and shared tree traversal
box(650,580,500,130,'PRE / POST FSM',['Framing, 2 lượt ký; signature offsets','Điều khiển parser / packer / comparator'],fill='#fff0d6')
box(1230,580,500,130,'FORS + HT CONTROLLERS',['FORS indices; roots → HT layers','Leaf source: FORS hoặc WOTS+'],fill='#fff0d6')
box(650,755,500,130,'WOTS+ CONTROLLER',['PRF / chain loops; capture vị trí ký','0-step bypass; pk staging → T_len'],fill='#fff0d6')
box(1230,755,500,130,'SHARED TREE CONTROLLER',['FORS / XMSS: TreeHash + auth folding','Stack, height/index; gọi leaf source'],fill='#fff0d6')
box(1890,580,610,305,'HASH COMMAND / OWNER',['Một request đang xử lý tại một thời điểm','Latch: opcode + ADRS + lengths','Source / destination; owner FSM','Dispatch → wait → accept result','Giữ result valid tới khi consumer nhận','Response quay về FSM đang sở hữu','Không mặc định có multi-context SHAKE'],fill='#fff0d6')
line([(540,690),(605,690),(605,930),(2500,930)],amber,dash=True)
for x in [900,1480,2195]:line([(x,885),(x,930)],amber,both=True,dash=True)
# upper FSMs connect within column corridor at left of box (not through lower ones)
line([(650,645),(625,645),(625,930)],amber,both=True,dash=True)
line([(1730,645),(1780,645),(1780,930)],amber,both=True,dash=True)
t(665,965,'C = điều khiển/completion: hash req/rsp, RAM addr/read/write, aux enable, signature capture, status.',21,amber)
t(80,992,'Các FSM dùng chung dịch vụ và ownership; không phải bốn datapath chạy song song. Cổng C cùng tên ở phần C nối về control plane này.',20)
panel(1035,1020,'C  /  DATA PLANE — operands, hash feedback, signature I/O, root comparison và bộ nhớ')
box(80,1120,470,240,'CONTEXT / ADRS REGISTERS',['SK.seed, SK.prf, PK.seed, PK.root','R; digest / indices; parameter set','Seeds / addrand từ provisioning','Deterministic: opt_rand = PK.seed','ADRS type change → clear fields','C: load, update, latch, clear'],fill='#eee5fb')
box(650,1120,570,240,'AUXILIARY DATAPATH',['base-w / checksum; digest bit extraction','md / idx_tree / idx_leaf registers','Node pair select: left / right theo index','WOTS signature tap / 0-step bypass','C: operation, position, capture enable','Operands/results qua memory fabric'])
box(1320,1120,620,240,'MESSAGE / SIGNATURE FRONT-END',['RX: PK/keys, R, M/ctx, signature parts','Pure framing: M′ = 0 || |ctx| || ctx || M','TX: R || SIG_FORS || SIG_HT; key export','Length checks; offsets; RX/TX FIFOs','ready/valid: giữ dữ liệu khi stalled','C: phase, capture, replay, drain'],fill='#ddf3e8')
box(2050,1120,450,240,'ROOT COMPARATOR',['Root candidate + PK.root latched','So sánh sau đủ dữ liệu verify','VERIFY_VALID + VERIFY_OK','Invalid signature ≠ bus/DMA error','C: compare enable / result valid'],fill='#ddf3e8')
# control grouped ports, no physical shared bus implied
for x in [110,680,1350,2080]:port(x,1102,'C ↔ CONTROL PLANE')
# hash pipeline and explicit seed/adrs operand path
box(650,1470,450,195,'INPUT MUX / FORMATTER',['RAM / RX stream / feedback','Opcode-specific prefix + payload','Seed / ADRS từ context registers','Byte order + input/output length'])
box(1200,1470,390,195,'SHAKE ADAPTER',['Init / fresh hash per request','Absorb / squeeze; byte counts','Padding: tùy core thực tế','C: req/rsp + handshake'])
box(1690,1470,390,195,'SHAKE256 CORE',['IP có sẵn; một core dùng chung','Interface / latency: chưa xác minh','Không giả định save/restore state','C: init / completion'],fill='#ddf3e8')
box(2180,1470,320,195,'RESULT / ROUTER',['Data + valid; owner','Hold khi consumer stalled','Feedback / RAM / compare','C: destination / accept'],fill='#ddf3e8')
line([(1100,1560),(1200,1560)]);line([(1590,1560),(1690,1560)]);line([(2080,1560),(2180,1560)])
line([(550,1225),(600,1225),(600,1440),(805,1440),(805,1470)])
t(85,1430,'Seed / ADRS / prefix operands',20)
for x in [680,1230,1720,2210]:port(x,1454,'C')
# RX message streaming direct, staging remains via fabric
line([(1450,1360),(1450,1400),(975,1400),(975,1470)])
t(1270,1389,'M′ stream',19)
# result root to comparator
line([(2340,1470),(2340,1360)],green);t(2360,1430,'root',19,green)
# local feedback only data, not sponge state
line([(2335,1665),(2335,1710),(865,1710),(865,1665)])
t(1150,1698,'CHAIN FEEDBACK: F_j output → F_(j+1) input; ADRS cập nhật; mỗi F là hash mới',20)
# memory bus below pipeline. Upper auxiliary/signature channels routed in inter-column corridors.
box(650,1840,1850,68,'LOCAL MEMORY CONTROLLER / DATA FABRIC — C: address + read/write; RX / TX / hash ownership',fill='#dcebf7',z=22)
box(80,1770,470,235,'SHARED SRAM / BRAM',['Tree stack; nodes; auth-path staging','WOTS endpoints: len × n bytes → T_len','FORS roots staging → T_k','Context / signature / RX/TX staging','Capacity / ports: tính theo parameter set','Message ở RAM SoC; replay qua DMA'],fill='#eee5fb',z=22)
line([(550,1874),(650,1874)],both=True)
line([(720,1840),(720,1765),(700,1765),(700,1665)])
t(765,1807,'RAM → hash operands',20)
line([(2435,1665),(2435,1840)]);t(2060,1810,'hash result → RAM',20)
line([(1180,1360),(1180,1378),(1140,1378),(1140,1840)],both=True);t(1156,1785,'aux ↔ RAM',19)
line([(1860,1360),(1860,1380),(2130,1380),(2130,1840)],both=True);t(1900,1808,'RX/TX staging',19)
# PK.root from context via local memory staging to comparator; no giant wire across boxes
port(100,1752,'C ↔ MEMORY REQUESTS');port(665,1822,'C ↔ RAM CONTROL')
# White underpasses: crossing data channels have no electrical junction.
for x,y in [(1140,1400),(1140,1560),(1140,1710),(2130,1560),(2130,1710)]:
 s.append(f'<path d="M {x-12} {y} L {x+12} {y}" stroke="white" stroke-width="9" fill="none"/>')
 s.append(f'<path d="M {x-12} {y} L {x+12} {y}" stroke="{blue}" stroke-width="3" fill="none"/>')
t(670,1955,'Context load/save và PK.root dùng đường memory fabric; comparator nhận PK.root đã latch + candidate root từ RESULT.',20)
t(670,1985,'TX capture nhận chain value / secret / auth nodes qua staging; không chỉ nhận hash_done. Các cổng nhóm cùng tên nối logic với nhau.',20)
t(80,2032,'Xanh: dữ liệu   •   Cam C: control / completion   •   Xanh lá: root verify   •   Tím: lưu trữ   •   Cổng nhóm biểu diễn kết nối liên trang.',21)
panel(2080,215,'D  /  TRÌNH TỰ CÔNG VIỆC VÀ HỢP ĐỒNG DMA')
t(65,2151,'SIGN',22,b=True);t(245,2151,'RX M′ lượt 1 → PRFmsg / R → REPLAY_REQ → driver chạy lại MM2S → Hmsg → FORS → HT → TX',22)
t(65,2192,'VERIFY',22,b=True);t(245,2192,'Nạp PK + R → Hmsg(M′) → FORS pkFromSig → HT root → comparator → VERIFY_OK',22)
t(65,2233,'KEYGEN',22,b=True);t(245,2233,'Seeds → WOTS leaf generation + shared tree ở tầng cao nhất → PK.root → SK / PK',22)
t(65,2273,'IP_DONE: compute xong + TX đã được nhận; driver kiểm tra thêm DMA_DONE trước khi dùng output RAM. Error/reset: flush và clear secrets theo policy.',20)
t(40,2330,'Kiến trúc đề xuất Rev. B; tham khảo SPHINCSLET / Huang / Jang và review nội bộ. Giao diện SHAKE, CSR, parameter set, RAM, timing còn cần đặc tả.',20)
t(40,2360,'Không thêm TRNG ngầm; nguồn randomness và cryptographic-module boundary cần chốt. Pure mode minh họa; reset/abort/zeroization thuộc control policy.',19)
s.append('</g></svg>');(P/'slh-dsa-revised.svg').write_text(''.join(s))
