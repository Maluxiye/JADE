from docx import Document
from docx.shared import Pt, Inches,RGBColor
from docx.oxml import OxmlElement
from docx.oxml.ns import qn
from docx.opc.constants import RELATIONSHIP_TYPE as RT
from urllib.parse import quote
names=['玩家系统','判定盒子机制']
def file(i):return 'JADE-'+names[i]+'设计说明-v0.1.docx'
def el(tag,**attrs):
 x=OxmlElement('w:'+tag)
 for k,v in attrs.items():x.set(qn('w:'+k),str(v))
 return x
def start(i):
 global d,idx
 idx=i;d=Document();s=d.sections[0];s.page_width=Inches(8.5);s.page_height=Inches(11)
 s.left_margin=s.right_margin=s.top_margin=s.bottom_margin=Inches(1)
 for key,size in [('Normal',12),('Title',19),('Heading 1',15),('Heading 2',13)]:
  st=d.styles[key];st.font.name='Times New Roman';st.font.size=Pt(size);st.font.bold=key!='Normal';st.font.color.rgb=RGBColor.from_string('121C21')
  f=st.element.rPr.rFonts;f.attrib.clear()
  for n in ['ascii','hAnsi','cs','eastAsia']:f.set(qn('w:'+n),'宋体' if n=='eastAsia' else 'Times New Roman')
  pf=st.paragraph_format;pf.space_after=Pt(6);pf.space_before=Pt(11 if key.startswith('Heading') else 0);pf.line_spacing=1.1
  for b in st.element.xpath('./w:pPr/w:pBdr'):b.getparent().remove(b)
 for line in [s.header.paragraphs[0],s.footer.paragraphs[0]]:line.style='Normal'
 small(s.header.paragraphs[0],'JADE     /     系统设计                                           '+names[i]+'     v0.1     评审稿')
 foot=s.footer.paragraphs[0];foot.alignment=2;small(foot,'JADE     /     '+names[i]+'                                      ');foot._p.append(el('fldSimple',instr='PAGE'))
 d.core_properties.title=names[i]+'设计说明';d.add_paragraph(names[i]+'设计说明','Title')
def small(p,t):
 r=p.add_run(t);r.font.size=Pt(10);r.font.color.rgb=RGBColor.from_string('345963')
def link(t):
 p=d.add_paragraph();small(p,t+'《'+names[1-idx]+'设计说明》');return
 a=el('hyperlink');a.set(qn('r:id'),d.part.relate_to(quote(file(1-idx)),RT.HYPERLINK,is_external=True));r=el('r');pr=el('rPr');pr.append(el('color',val='116074'));pr.append(el('sz',val='21'));r.append(pr);w=el('t');w.text='《'+names[1-idx]+'设计说明》';r.append(w);a.append(r);p._p.append(a)
def p(t):d.add_paragraph(t)
def h(t,new=False):
 a=d.add_heading(t,1)
 if new:a.paragraph_format.page_break_before=True;a.paragraph_format.space_before=Pt(0)
def table(w,t):
 a=d.add_table(rows=0,cols=len(w));a.autofit=False
 for c,l in zip(a.columns,w):c.width=Inches(l)
 for i,line in enumerate(t.splitlines()):
  row=a.add_row();pr=row._tr.get_or_add_trPr();pr.append(el('cantSplit'))
  if i==0:pr.append(el('tblHeader'))
  assert len(line.split('|'))==len(w)
  for c,l,v in zip(row.cells,w,line.split('|')):
   c.width=Inches(l);c._tc.get_or_add_tcPr().append(el('shd',fill='254B54' if not i else ('EDF3F4' if i%2 else 'F7F9F9')))
   a1=c.paragraphs[0];pf=a1.paragraph_format;pf.space_before=Pt(4);pf.space_after=Pt(4);pf.line_spacing=1.08
   r=a1.add_run(v);r.font.size=Pt(11);r.bold=i==0
   if not i:r.font.color.rgb=RGBColor.from_string('FFFFFF')
def note(t):small(d.add_paragraph(),t)
start(0)
p('玩家在房间中移动、观察、搜索和躲藏。按住屏息时，气息敏感的怪物失去这条线索，但玩家走动仍可能暴露位置。系统需要让这些行为独立生效，也能同时发生。')
h('1   现有功能与本次设计范围')
p('当前 player.tscn 已有身体碰撞、第一人称相机、灯笼、背包和提示界面。BPlayer 直接处理输入、移动和交互。搜索管理器负责搜索流程，房间管理器负责切换房间。')
p('本稿保留玩家根节点和背包，建议分步拆出以下组件。奔跑、屏息、隐藏点和怪物感知属于设计方案。新增节点名和方法名均为建议名。')
h('2   玩家场景的组成')
table([2.15,4.35],'''节点或组件|职责与边界
Player / BPlayer|根节点使用 CharacterBody3D，安排执行顺序，提供传送、视点和操作权限接口。
CollisionShape3D|负责身体碰撞。隐藏时仍保留物理阻挡，受击规则由独立的 HurtBox 处理。
Input、Control|前者读取输入意图，后者汇总操作限制。两者都不直接修改速度。
MovementStateMachine|维护互斥的移动模式。屏息、负重和被发现可以与任一移动模式并存。
Movement|计算速度、重力和碰撞后的位移，向脚步和镜头组件提供移动结果。
CameraRig|管理视点高度、俯仰和镜头效果。水平转向由玩家身体执行。
Backpack|复用现有背包。统一校验负重和物品转移，换房保留库存。
DetectionComponent|挂载独立判定盒。接收屏息和隐藏效果，向怪物提供当前可感知的线索。
PlayerHUD|显示交互、房间反馈和危险提示。搜索面板仍由搜索系统管理。''')
link('各判定盒的生效规则、叠加与清理见')
h('3   从操作输入到移动结果',True)
p('玩家按住奔跑键顶墙时，可以保持奔跑意图。墙体阻止了实际移动，脚步组件应停止累计步距，镜头也应停止持续的跑动晃动。')
table([1.35,2.4,2.75],'''物理帧顺序|读取内容|处理结果
① 采集输入|方向、视角增量、交互请求|沿用 move_left、move_right、move_forward、move_backward 和 interact。界面消费的操作不再触发场景交互。
② 检查权限|当前限制及玩家自身条件|过滤被禁止的操作。限制主动行走时仍可计算下落和外部推力。
③ 决定模式|有效方向、奔跑意图、奔跑资格|无方向进入待机。有方向且允许奔跑时进入奔跑，其余进入行走。
④ 执行移动|模式、朝向、速度修正、重力|由移动组件统一写入速度并执行一次 move_and_slide()，记录实际水平位移和着地情况。
⑤ 更新表现|落地事件、地面步距、当前模式|脚步按主动行走产生的步距触发。传送、平台载运和击退不累计为脚步。''')
h('4   第一人称视点与交互')
p('在 CameraRig 下设置 PitchPivot 控制俯仰。其下并列放置稳定视点 InteractionOrigin 和镜头效果节点 CameraEffects。后者挂载 Camera3D，灯笼继续跟随相机。')
p('当前交互管理器通过 Camera3D 测距、检查遮挡和方向。建议先把相机访问封装为 get_view_camera()，同步替换 B-item-check.gd 中直接读取 Camera3D 路径的代码。')
p('接入晃动后，提示查询与按键确认统一使用同一视点。若改用稳定视点，需要一起调整交互管理器的参数类型和调用方。若玩法要求准星精确选取，则优先保证判定与最终画面一致。')
h('5   屏息与躲藏如何并存')
p('屏息动作只申请气息抑制。玩家成功进入隐藏点后，隐藏点根据配置单独申请判定抑制和操作限制。退出动作要保留独立入口，避免锁定普通交互后无法离开。进入失败时撤销已申请的效果。')
h('6   跨系统调用与异常退出',True)
p('由 World 组装房间、交互和搜索系统。玩家根节点公开必要能力，外部系统通过方法提交请求。界面监听已发生的变化，可独立移除。')
table([1.45,5.05],'''调用方|协作约定
搜索管理器|开始搜索时申请移动、转向、交互限制和鼠标显示权。关闭、目标移除、换房或自身退出时，统一调用清理逻辑。
操作控制组件|每次申请返回独立凭证。任一有效凭证禁止某项操作，该操作就不可用。释放时重新汇总限制，最后一个界面退出后恢复先前鼠标模式。
房间管理器|调用 player.teleport_to(出生点变换)。玩家清除速度、步距和镜头惯性，重置俯仰与物理插值。旧房间的限制和判定效果随来源失效。
威胁提示|按怪物实例记录锁定来源。最后一个来源解除或离场时隐藏警告。锁定提示本身不限制玩家操作。''')
h('7   迁移顺序与验收')
p('先封装视点和传送接口，再拆移动与操作权限。迁移搜索调用时保留 controls_locked 作为汇总查询，同步更新物品检查场景。最后接入屏息、隐藏点和各类判定盒。')
table([2.6,3.9],'''验证操作|预期结果
在独立场景移除搜索、房间管理器及 HUD|基础移动和视角正常。无交互管理器时跳过目标查询，缺少界面时不访问失效节点。
搜索中叠加眩晕，再移除宝箱|搜索面板关闭，搜索限制释放，眩晕仍生效。眩晕结束后恢复操作。
携带物品换房，再打开新宝箱|库存与负重保持，旧目标和提示清空，无传送脚步声，可再次搜索。
躲藏时屏息，先退出隐藏点|只恢复隐藏点抑制的特征。屏息仍有效，结束屏息后重新计算气息。''')
h('8   待定玩法')
p('屏息的时长、消耗和强制中断条件，躲藏时能否转向或使用物品，以及负重是否影响奔跑，均需结合试玩确定。')
note('核对入口　PlayerSystem/player.tscn、B-player.gd、B-search-manager.gd、B-room-manager.gd、B-interaction-manager.gd、B-item-check.gd。')
d.save(file(0))
start(1)
p('每种可感知特征由独立节点维护。屏息只关闭气息判定，其他怪物仍可通过脚步声或视线发现玩家。隐藏点可以同时隔绝多种特征，隔绝范围由隐藏点配置决定。')
link('本稿定义玩家、隐藏点和怪物之间的判定规则。角色操作与换房流程见')
h('1   判定盒如何分工')
p('DetectionComponent 挂在玩家根节点下，负责按类型查找子节点和分发效果。每个空间判定盒可采用 Area3D，下面挂载自己的 CollisionShape3D。父节点无需了解各类怪物的行为。')
table([1.55,2.35,2.6],'''建议子节点|玩家提供的线索|怪物如何使用
VisualArea 视觉|身体可见部位和姿态。遮挡类隐藏点可抑制视觉。|视觉组件再检查视野与遮挡。进入范围只代表可能看见。
BreathArea 气息|持续提供呼吸信号。屏息期间停止提供。|气息敏感怪物检查距离及强度。失去气息时仍可使用其他感官。
SoundArea 声音|实际脚步、落地等产生一次性线索，记录发生位置和时刻。|听觉组件接收每次有效事件，调查声源位置，避免跟踪发声者的实时坐标。
LightArea 光源（可选）|根据灯笼开关和亮度更新。|逐光怪物可独立检查光源，即使身体视觉受到抑制。''')
h('2   通道之间的边界')
p('首轮建议验证视觉、声音、气息三类。气味、热量和震动留作扩展。气息专指呼吸产生的线索，身体残留的气味可独立存在。')
p('判定盒只提供线索。怪物的感知组件筛选线索，AI 决定调查、追击或放弃。玩家的身体碰撞与受击区域独立管理，关闭全部感知也不会自动获得无敌效果。')
p('玩家音效与怪物听觉分开处理。关闭游戏音量不应让怪物失聪。宝箱自身发出的声音由宝箱产生，玩家静音效果默认只影响玩家自己的声音。')
h('3   同一个判定盒可以被多个来源关闭',True)
p('每次申请生成独立凭证，记录来源实例和受影响的通道。每个子节点保存当前有效凭证集合。解除时只移除对应凭证，再按当前条件计算结果。')
p('持续线索可被感知的前提是基础条件成立、没有完全抑制且当前强度大于零。瞬时线索还必须有新事件发生。解除抑制后不补发已经过去的脚步声。')
h('4   示例推演：屏息与密闭柜叠加'.replace('示例推演：',''))
p('测试用密闭柜隔绝视觉、声音和气息。假设玩家正常呼吸且保持静止。下表中的“允许”表示发生新声音时可以传出。')
table([2.05,1.75,.85,.95,.9],'''操作|气息抑制来源|视觉|声音|气息
初始状态|无|开启|允许|开启
进入密闭柜|柜子 A|关闭|阻断|关闭
在柜内开始屏息|柜子 A、屏息 B|关闭|阻断|关闭
先结束屏息|柜子 A|关闭|阻断|关闭
最后离开柜子|无|开启|允许|开启''')
p('反过来，若玩家先出柜，视觉和声音立即恢复资格，气息仍受屏息 B 抑制。若柜子只遮挡视觉，玩家在柜内结束屏息后，气息应立即恢复。')
h('5   对外接口与清理约定')
table([2.65,3.85],'''建议接口|调用约定
suppress_channels(owner, channels)|校验请求后返回唯一凭证。未知通道应明确报错，避免隐藏点悄悄漏掉某项效果。
release(token)|只撤销该次申请。重复释放无副作用。来源退出场景或效果到期时也执行清理。
is_detection_enabled(channel)|返回当前逻辑开关。接收者确认线索前复查，避免物理区域尚未更新时继续读取旧状态。''')
p('解除遮光时应重新读取灯笼开关。如果玩家已在柜内熄灯，离开后光源仍关闭。直接恢复入柜前快照会误亮光源。')
h('6   怪物如何处理失去的线索',True)
p('怪物按目标和感知类型分别维护线索。听觉和气息同时有效时，玩家屏息只会撤销气息。若怪物只依靠气息，它会停止获得玩家的新位置。')
p('已知位置与实时感知分开保存。怪物目睹玩家进入衣柜后，可以调查柜子。若玩家在视野外躲藏，怪物只能依据此前得到的线索行动。是否检查柜子、记忆持续多久由怪物设计决定。')
h('7   落地与扩展建议')
p('可用相同脚本配置多种 Area3D。只有脚步等具有独立时序的判定才需要专用逻辑。玩家区域供怪物检测，怪物感知区域按对应物理层筛选候选对象。')
p('持续判定在双方保持重叠时也要响应开关变化。脚步按每次事件处理，避免仅在进入范围时触发一次。若引入强度，可先用基础强度乘以各来源倍率，完全抑制优先。具体半径、阈值和遮挡衰减留待试玩。')
h('8   最小验收场景')
p('放置一名玩家、一个可配置隐藏点、仅感知气息的怪物和仅感知声音的怪物。记录每条线索的类型、时间与位置，区分新感知和旧记忆。')
table([2.5,4],'''测试动作|预期结果
屏息时在范围内连续走三步|气息怪物无新线索。听觉怪物收到三次脚步事件，各自保留发声位置。
静止重叠时屏息再恢复|气息判定随动作关闭和恢复，双方无需离开范围再进入。
两次施加同类抑制，先撤销一次|剩余凭证仍有效。重复撤销第一张凭证不影响第二张。
屏息时移除隐藏点或换房|旧隐藏点凭证清除，独立的有效屏息仍保留，旧怪物停止接收新线索。
怪物目睹入柜，玩家随后在遮蔽中移动|怪物可以保留柜子的位置，无法仅凭已关闭的通道取得玩家的新坐标。''')
d.save(file(1))

