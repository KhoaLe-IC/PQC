from pathlib import Path
from html import escape
import json
P=Path(__file__).parent
s=['<svg xmlns="http://www.w3.org/2000/svg" width="2200" height="1940" viewBox="0 0 2200 1940"><defs><marker id="arr" markerWidth="10" markerHeight="10" refX="8" refY="5" orient="auto-start-reverse"><path d="M0,1 L8,5 L0,9" fill="none" stroke="context-stroke" stroke-width="1.7"/></marker></defs><rect width="2200" height="1940" fill="#f7fafc"/><g font-family="DejaVu Sans, sans-serif">']
def text(x,y,t,size=19,col='#183149',weight='normal'):
 s.append(f'<text x="{x}" y="{y}" font-size="{size}" fill="{col}" font-weight="{weight}">{escape(t)}</text>')
def box(x,y,w,h,title,lines=(),color='#e4f1fb'):
 s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="10" fill="{color}" stroke="#476780" stroke-width="2"/>');text(x+16,y+29,title,21,weight='bold')
 for i,l in enumerate(lines):text(x+16,y+57+i*25,l,17)
def line(points,col='#246d99',dash=False,both=False):
 s.append('<polyline points="'+' '.join(f'{x},{y}' for x,y in points)+f'" fill="none" stroke="{col}" stroke-width="3" marker-end="url(#arr)"'+(' marker-start="url(#arr)"' if both else '')+(' stroke-dasharray="9 6"' if dash else '')+'/>')
def panel(x,y,w,h,title):
 s.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="14" fill="white" stroke="#abc1d1" stroke-width="2"/>');text(x+22,y+34,title,25,weight='bold')
text(40,44,'SLH-DSA • Từ SoC đến bên trong IP',34,weight='bold')
text(40,77,'KIẾN TRÚC ĐỀ XUẤT • Full algorithm IP • Một lõi SHAKE256 dùng chung • Chưa phải RTL đã xác minh',20)
panel(30,105,2140,350,'01  /  TÍCH HỢP SoC — CPU ra lệnh, DMA chuyển dữ liệu, IP thực thi thuật toán')
box(80,170,370,100,'CPU / firmware',['Driver, cấu hình lệnh và DMA','Đọc status / verify result'])
box(580,170,370,100,'Program ROM / RAM',['Chứa firmware và stack CPU'])
box(1110,170,370,100,'Data memory',['M, khóa, chữ ký, buffer DMA'])
box(1650,170,400,100,'DMA engine',['Memory master; MM2S / S2MM','Điều khiển bởi CPU'])
box(80,320,1400,60,'SYSTEM INTERCONNECT — AXI là phương án đề xuất',[], '#d8e9f5')
for x in [265,765,1295]:line([(x,270),(x,320)],both=True)
line([(1850,270),(1850,295),(1400,295),(1400,320)],both=True)
box(1650,325,400,100,'SLH-DSA IP',['Control slave + RX/TX streams','IRQ / busy / done / error'], '#def5e9')
line([(1480,350),(1650,350)]);text(1490,340,'CSR',16)
line([(1910,270),(1910,325)],both=True);text(1940,307,'stream',16)
text(90,420,'IRQ: IP → CPU (tùy chọn polling)     |     clk / reset: phân phối cho các khối     |     UART, GPIO, timer: không cần cho datapath này',17)
panel(30,480,2140,980,'02  /  PHÓNG TO SLH-DSA IP — khối chức năng, điều khiển, bộ nhớ và dịch vụ hash')
box(70,550,370,205,'SoC-facing wrapper',['Control: CMD, START, PARAM','Status: BUSY, DONE, ERROR','Result: VERIFY_OK','RX FIFO / TX FIFO + counters','Handshake / backpressure'], '#def5e9')
box(70,800,370,210,'Job controller / FSM',['Kiểm tra lệnh và độ dài','Chọn KeyGen / Sign / Verify','Điều phối engine, RAM, hash','Bộ đếm vòng / trạng thái lỗi','Hoàn tất: tính toán + I/O'], '#fff0d6')
box(70,1055,370,170,'Parameter / key context',['n, h, d, h′, a, k, WOTS len','SK.seed, SK.prf, PK.seed','PK.root; md; idx_tree / leaf','Parameter set phải chốt'], '#fff0d6')
line([(255,755),(255,800)], '#a86b14',True)
line([(255,1010),(255,1055)], '#a86b14',True)
box(520,550,450,180,'Message + signature front-end',['Pure mode: domain + ctx + M → M′','Sign: PRFmsg → R; Hmsg → indices','Verify: đọc R; Hmsg → indices','Parser / serializer: R || FORS || HT','M′ cần đọc hai lượt khi ký'])
box(1030,550,450,180,'FORS engine',['Tách md thành k chỉ số cây','PRF → secret; F → leaf','Sign: secret + authentication path','Verify: dựng roots từ signature','T_k gom roots → FORS public key'])
box(1540,550,550,180,'WOTS+ engine',['base-w + checksum → chain lengths','PRF tạo phần tử bí mật','F lặp theo chain counter','KeyGen / Sign / pkFromSig','T_len nén WOTS public key'])
box(520,795,450,180,'XMSS / hypertree scheduler',['Lặp d tầng; cập nhật tree / leaf','Sign: WOTS signature + auth path','Verify: WOTS pk → XMSS root','Root tầng dưới → message tầng trên','KeyGen: root cây ở tầng cao nhất'])
box(1030,795,450,180,'Shared tree engine',['FORS / XMSS dùng chung nếu chọn','TreeHash: leaf → parent bằng H','Stack: node + height + index','Lấy authentication path khi ký','Verify: fold auth path theo index'])
box(1540,795,550,180,'ADRS generator + hash scheduler',['ADRS: 32 byte theo FIPS 205','layer / tree / type / local indices','Chọn client; request tag / response','Giữ thứ tự phụ thuộc giữa các hash','Một lõi → các request được tuần tự hóa'], '#fff0d6')
# Two explicit shared service fabrics, not algorithm pipeline.
box(520,1030,1570,58,'INTERNAL DATA FABRIC — RAM request / response; staging; arbitrate ownership',[], '#d8e9f5')
for x,y in [(745,730),(1255,730),(1815,730)]:
 # upper engines use individual right/left corridors to fabric without crossing lower blocks
 pass
for x in [745,1255,1815]:line([(x,975),(x,1030)],both=True)
text(540,1120,'Các engine dùng fabric: cổng nhóm, không phải pipeline thuật toán.',16)
box(520,1145,740,180,'Shared SRAM / BRAM + memory manager',['Vùng context / keys; intermediate nodes; WOTS / FORS roots','Tree stack; authentication path staging; RX/TX buffers','Arbitration + bounds / length checks; chính sách xóa secrets','Dung lượng và số cổng RAM: tính sau khi chọn parameter set'], '#e9e3fa')
box(1330,1145,760,180,'HASH SERVICE → ADAPTER → SHAKE256 CÓ SẴN',['Functions: F, H, T_l, PRF, PRFmsg, Hmsg','Formatter: ghép seed / ADRS / data; kiểm soát output length','SHAKE256 core: dùng lại IP hiện có; request / result handshake','Padding / absorb / squeeze thuộc adapter hay core: phải kiểm tra'], '#def5e9')
line([(890,1088),(890,1145)],both=True)
line([(1710,1088),(1710,1145)],both=True)
line([(1815,975),(2120,975),(2120,1235),(2090,1235)], '#a86b14',True)
line([(440,900),(475,900),(475,530),(1815,530),(1815,550)], '#a86b14',True)
text(620,541,'Control fan-out: enable / mode / counters; completion → controller',16,'#965f10')
line([(440,650),(480,650),(480,1059),(520,1059)],both=True)
text(75,1280,'Nguồn seed / addrand:',19,weight='bold')
text(75,1310,'đầu vào từ SoC; không giả định',17);text(75,1336,'IP có sẵn TRNG bên trong.',17)
text(75,1388,'Xanh: dữ liệu / giao tiếp   •   Cam nét đứt: điều khiển   •   Tím: bộ nhớ   •   Mũi tên hai đầu: request / response',18)
text(75,1420,'Engine phía trên cũng dùng chung RAM và hash service; sơ đồ gom cổng để tránh dây chồng chéo. Không hàm ý mỗi engine có hash core riêng.',17)
panel(30,1480,2140,365,'03  /  JOB FSM + NHÁNH THUẬT TOÁN — thứ tự chức năng, chưa phải lịch chu kỳ RTL')
states=[('IDLE',70,1580),('LOAD / CHECK',390,1580),('EXECUTE',710,1580),('DRAIN / COMMIT',1030,1580),('DONE',1350,1580)]
for title,x,y in states:box(x,y,255,65,title)
for i in range(4):line([(states[i][1]+255,1612),(states[i+1][1],1612)])
box(1680,1560,420,105,'ERROR / RECOVERY',['Length / command / interface error','Cơ chế clear / abort cần đặc tả'], '#ffe4e4')
line([(965,1595),(990,1595),(990,1540),(1890,1540),(1890,1560)], '#b24949',True)
text(75,1692,'KEYGEN',18,weight='bold');text(260,1692,'Seeds → XMSS cây tầng cao nhất → PK.root → xuất SK / PK',18)
text(75,1731,'SIGN',18,weight='bold');text(260,1731,'PRFmsg → R → Hmsg → FORS sign + pk → HT sign → xuất R || SIG_FORS || SIG_HT',18)
text(75,1770,'VERIFY',18,weight='bold');text(260,1770,'Hmsg(R, PK, M′) → FORS pkFromSig → HT verify → so root với PK.root → VERIFY_OK',18)
text(75,1814,'Chỉ báo DONE phải có hợp đồng rõ với DMA; Verify thường trả status. Sign cần replay M′ hoặc buffer đủ để xử lý hai lượt.',17)
text(40,1890,'Căn cứ thuật toán: NIST FIPS 205 §§4–10, Algorithms 18–20. Phân chia engine / bus / RAM / FSM là đề xuất thiết kế.',18)
text(40,1920,'Chưa chốt: parameter set, Pure/HashSLH-DSA, bus width, RAM size, chu kỳ, clock, bảo vệ side-channel; không suy ra từ ảnh này.',17)
s.append('</g></svg>');(P/'slh-dsa-detailed.svg').write_text(''.join(s))
# Clean interactive overview, bus-centered. Details are in the companion SVG.
n=[('cpu','backend','CPU','Driver / cấu hình',100,80),('rom','database','Program memory','Firmware / stack',550,80),('ram','database','Data memory','Message / key / signature',1000,80),('bus','messagebus','SYSTEM INTERCONNECT','AXI đề xuất; control + memory traffic',100,310),('dma','backend','DMA','Memory ↔ streams',100,540),('ip','security','SLH-DSA IP','Full algorithm; SHAKE256 dùng chung',1000,540)]
a={'schema_version':1,'diagram_type':'architecture','meta':{'title':'SLH-DSA SoC — proposed integration','subtitle':'CPU configures jobs; DMA transfers data; IP executes SLH-DSA','quality_profile':'showcase','visual_preset':'blueprint','legend':{'mode':'hidden'},'viewBox':[1440,780]},'components':[{'id':i,'type':t,'label':l,'sublabel':sub,'pos':[x,y],'size':[1250 if i=='bus' else 350,110]}for i,t,l,sub,x,y in n],'connections':[],'cards':[{'dot':'cyan','title':'Scope','items':['IP: KeyGen / Sign / Verify proposal. CPU: driver.','Detailed internal structure: companion SVG / PNG.']},{'dot':'amber','title':'Open decisions','items':['SHAKE interface and parameter set remain to be checked.','Bus / RAM / timing are design choices, not measured results.']}]}
for i in ['cpu','rom','ram']:a['connections'].append({'from':i,'to':'bus','fromSide':'bottom','toSide':'top','route':'straight'})
for i in ['dma','ip']:a['connections'].append({'from':'bus','to':i,'fromSide':'bottom','toSide':'top','route':'straight'})
a['connections'].append({'from':'dma','to':'ip','label':'RX / TX streams','labelDy':-22,'route':'straight'})
(P/'architecture.json').write_text(json.dumps(a,ensure_ascii=False,indent=2))
