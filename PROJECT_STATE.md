# The Shaft：稳定项目事实

仅在真实结构变化时更新；动态任务、审批、分支与执行结果记录在 GitHub Issue。
以下事实块供人和 Agent 阅读，不是游戏运行时配置；可执行事实来自 project.godot 和资源。

```json
{
  "godot_version": "4.7",
  "main_scene": "res://scenes/main/main_3d.tscn",
  "autoloads": {
    "DialogueManager": "res://addons/dialogue_manager/dialogue_manager.gd",
    "ContentRegistry": "res://scripts/data/content_registry.gd",
    "_mcp_game_helper": "res://addons/godot_ai/runtime/game_helper.gd"
  }
}
```

## 核心与结构

- 正式入口停靠 318，休息菜单点击「开始值守」后接入首单 DSP-208-041，接乘 208，申报 228。输入完整编号自动查楼层，拨杆执行现有物理联锁。首次登舱接收岗位证，W 的 Q1 或 Q2-B 可取得原定 206 的 #114。
- `scenes/main/main_3d.tscn` 组合游戏运行层、三维操作舱和 RuntimeConnector3D。入口 UID 由 Godot 解析。
- `scenes/runtime/game_runtime.tscn` / GameRuntime 持有唯一 DemoFlowManager；后者协调 ElevatorRuntimeState、DispatchLifecycle、ShiftRunner 和 UIHistoryState。
- `scenes/elevator/elevator_cabin_3d.tscn` 提供固定视角/交互。CabinInterfaceRouter3D 暴露主、左、右三台；左台使用 3D 屏幕 SubViewport、三枚实体栏目键、独立未读灯和带轴向刻线的滚轮，屏幕不再直接接收触控输入；左/右台屏面统一使用深青底、浅色字和同组机身金属材质。主台使用实体监视器、麦克风底座摘录、CAM/门按钮、三灯与 CASE/PHASE 状态条；右台使用实体信息屏、独立 LCD、调阅档案键、4×3 键盘和执行拨杆。
- 主台监控、CASE、左台档案、右台信息屏和数字 LCD 的 Quad 通过 ScreenSurface3D 绑定各自的 SubViewport 纹理，运行时材质按屏面实例复制。监控保留 320×240 及 1.44×1.08 米 4:3 Quad，CASE 保留纯 2D 512×64、nearest 与发光纹理，左台保留 1152×648 及独立弱 CRT 材质；右台两块纯显示视口为 960×324 和 576×96，消费同一目的地快照，摘要屏底部显示操作反馈。CASE 沿用 ConsoleInterface 的 case_phase_display_changed 和 getter。分屏参数和实机验收见 [Terminal Visual Specification V1](docs/design/terminal-visual-specification-v1.md)。几何、碰撞、材质和布局保存在场景中，可在 Inspector 调整。MonitorCameraController3D 继续只负责原监控摄像机、机位和视口启停，keep_aspect=KEEP_HEIGHT、FOV60 和锚点保持。
- 唯一 ConsoleInterface 承载摄像头、门控、CASE 与短提示。麦克风模型为静态资产，底座浅灰方块有唯一的摘录热点及局部反馈。预编写乘客陈述由配置的成功业务事件触发，解析结果归当前派单资料会话。正式 Catalog 空舱无事件。#97 阶段 2 使用同一主台 CRT 屏面叠加透明纯 2D 乘客气泡。可读绘制推进分页，W、转向与遮挡暂停。实体摘录键仅取得当前屏幕已完整呈现的乘客原文，保留来源事件，复按幂等。
- 左台唯一 BuildingTerminalInterface 保留系统日志和乘客档案。档案键在进入时查询当前派单乘客，在栏目内逐份切换人员资料/关联工作记录。滚轮只滚动当前正文，各版本位置及未读属于左台本单 UI 状态；实际朝向左台且正文可见才清除当前文档的未读。右侧第三枚「调阅」键与左侧两个栏目键分组，只取得并在 W 打开当前版本，灯表示当前可调阅。原对话历史保留在 UIHistoryState，左台不再显示转录。
- DestinationControlInterface 保留唯一目的地业务适配职责；字符串输入自动查询静态停靠状态及档案摘要，实体键把当前精确档案版本调阅至 W。执行目标独立来自运行层，拨杆由 Manager 检查地址、静态停靠能力、门、运动和实时表现联锁后发车。楼层索引书、四个书本热点、翻页视口、相关输入锁及专属音效已移除。右台不展示推荐列表、派单关联度或稳定度评估。
- 三台的静态外形在中文“视觉资产”或既有设备视觉挂载内；Godot 保留热点、碰撞、动态屏面、交互反馈与稳定动画轴。左台滚轮由 Node3D“滚轮转轴”驱动；摄影棚门及舱壁/地板沿用已有可替换结构。左台旧页签/返回按钮已移除，真实文字与滚动内容保留。资产流程见 [Blender → Godot 规范](docs/development/blender-godot-assets.md)，主台 V2 Blockout 源为 `art_source/main_console_v2.blend`（`.gdignore` 隔离 Godot import），单一 `main_console_shell.glb` 经 visual wrapper 挂入主台；CRT 前框物理孔口为 1.32×0.99 米（4:3），外宽 1.86 米、纵深 22 厘米的 CRT 模组壳体前凸 7 厘米，bezel 再前伸 4 厘米，屏面相对最前沿内凹 13.9 厘米；后方动态屏面为 1.44×1.08 米。上柜侧带与顶带收窄，主台保持 55° 控件斜面，水平前沿延伸 7 厘米、厚 1.2 厘米，前裙与底座向内收。该 #62 Blockout 为 20 个 Mesh 与一个根 Empty、4 个中性灰材质；结构修正未移动 Godot 场景、Gameplay、热点、碰撞、action_id、CASE 或玩家，FOV 保持 70。当前动态 Quad 与 320×240 feed 保持 4:3 内容；#63 控制件接入既有视觉挂载，#64 在原几何上接入材质/UV/混合来源贴图；#65 局部 CRT 与 CASE 屏面规格见上述展示链路和资产规范。
- 主台 #63 控制件沿用 `art_source/main_console_v2.blend`，专属 `AgentGenerated_ART02_2_Controls` Collection 包含 6 个 Mesh 与 6 个导出根，#62 shell 的 20 个 Mesh、根 Empty 与运行资产保持。运行控制件固定为 6 个 GLB：`desk_microphone`、`button_square`、`button_square_cap`、`button_large`、`button_large_cap`、`indicator_lamp`；通过 4 个中文 visual wrapper 装配，CAM 两键及 OPEN/CLOSE 分别共享框/帽几何。CAM 为 0.17×0.17 米，仅视觉中心收拢到 0.21 米并整体右移 27.5 毫米居中，原热点不动。按钮具有法兰、固定壳体、bezel、凸起帽与真实间隙，大型按钮为 0.25×0.24 米并采用更厚结构；麦克风为厚底座、朝玩家弯出的较长粗鹅颈与短圆柱麦头，TX 靠近麦座。原大 MIC Label3D 隐藏，小型 COMM 保留。CAM 旧选中背光为无 Mesh 的兼容标记，帽自身选中变亮并微弱发光，状态材质按实例隔离；悬停仍使用原 Godot 反馈，麦克风与门控统一为 CAM 的青色薄边框。所有功能文字放在固定面板小铭牌，帽轴不带标签；COMM / CAMERA SELECT / DOOR CONTROL / STATUS 四组铭牌表达层级，DOOR / FAULT 为门控右侧的小圆灯，ConsoleButtonVisual3D 仅作可禁用的短 Tween（CAM 4 毫米、大型按钮 5 毫米），空/缺失轴静默降级；热点、碰撞、action_id 与指示灯不随动。MainConsolePresentation3D 沿用原 CAM 选择与成功开/关门 effect，不新增业务状态机。#62/#63 造型与体验及 #64 材质已获用户人工验收；详细尺寸见资产规范，后续整体验收状态以对应 Issue 为准。
- 主台 #64 静态表面为米白与各级灰色，CAM未选中帽炭灰、安装框/麦杆近黑，原功能状态色保留。26 Mesh仅补UV/材质，7 GLB边界与槽数保持；1024/512/256微表面采用官方CC0 NormalGL/Roughness派生，项目色板、自制麦头网罩及1024 Atlas独立控制。Atlas仅少量应用于CRT散热/检修条（1处通风、2个固定螺丝、UNIT01）与11个既有固定铭牌，不增几何。铭牌保持原薄盒/Transform，共用外部Atlas材质，原Label3D路径/文本保留隐藏；CAM/OPEN/CLOSE外部状态材质按实例隔离。来源/许可/hash记录、确定性派生脚本与重建命令见资产规范；CASE/监控内容保持动态，实际阶段与验收状态以#64有效评论为准。
- 标准手柄通过语义 Input Actions 复用固定转向与唯一业务动作；CabinInteractionController3D 依据当前台位热点的相机投影维护互斥的 3D 焦点。左台滚轮不进入 A 键焦点，只由鼠标滚轮或限速的右摇杆上下驱动。
- `scenes/ui/` 下 ConsoleInterface、BuildingTerminalInterface、DestinationControlInterface 通过显式注入和流程命令访问业务。
- ContentRegistry 从四个 Catalog 加载内容。Floor Catalog 登记 318、001、002 和[楼层数据库 V1.1](docs/development/demo-floor-catalog-v1-1.md)的 34 层。Passenger、Dispatch、Shift Catalog 分别登记梁永革、DSP-208-041 和单派单首班。FloorDefinition 保存三位字符串编号、当前档案、曾用名、历史背景和静态停靠配置，顺序来自 Catalog。Dialogue Manager、适配器及人物/派单/值班 Resource 类型保留，等待后续明确设计。
- `scenes/presentation/monitor_test_stage_3d.tscn` 是正式主场景当前使用的监控摄影棚：可替换楼层切片、纸片乘客、双开门。MonitorCameraController3D 使用同一个世界和一台监控摄像机切换两个机位；MonitorPresentationCoordinator3D 协调门与乘客动作。
- 楼层视觉由独立 FloorVisualProfile Resource 配置，位于 `data/presentation/floor_visuals/`。现有协调器在 setup 和实际到站时先应用楼层视觉，再同步乘客；移动中保持上一楼层。正式 Profile 与 fallback 由操作舱场景显式注入。
- #76 的318已通过人工视觉验收并正式绑定 ART09 Darker R3：八平面、64 px/m、原127色、烘焙为主的Hybrid；正式源floor_318_art09_darker_r3.aseprite，批准Palette和receipt独立记录。Surface、具名遮罩与光照参数分离，通用baker供同结构楼层复用；R3售货机收边为资产专用步骤。原V2/V3及Surface/Lighting候选保留历史。共享动态编号仍深灰无描边贴墙，318位置/大小/颜色冻结；纹理保持白色×Profile tint、Nearest/Unshaded/Alpha Scissor .5，空纹理/reset恢复原材质。制作与正式发布命令见docs/development/floor-lighting-bake.md和docs/development/aseprite-floor-pipeline.md。
- 监控舱内、固定门区与乘客使用渲染层 2；门外环境使用层 3 和一盏共用门外灯。监控摄像机可见层 2+3，玩家摄像机排除这两层。各楼层暂共用 318 的正式门外纹理，墙面数字按实际停靠楼层刷新。
- #66 的舱体材质 V1 保留原生 CSG/BoxMesh，在操作舱四壁/地面/天花、监控乘客舱已有大面及门/框/槛绑定六个共享外部材质；三条无碰撞地脚收边独立挂在“灰盒环境/基础收边”。六张 1024 Normal/Roughness 与独立派生脚本不修改 ART-02 资产或灯光。来源、重建与 reimport 边界见资产规范；实际验收状态以 #66 有效评论为准。

- 舱壁喷漆钢板 V2（#72 / ART-07）使用独立 cabin_wall_panels_v2.blend/source.py → 单一 GLB → visual wrapper，由原 cabin_assembly_v3 装配挂接；原四壁/收边节点保留隐藏，检修门、记录和天花盖板继续沿用。12 块大板的可见面保持旧 V3 ±1.693m，24mm 厚度向墙内展开，台体隐藏安装区局部避让；主/右台约 15mm、左台约 10.5mm 最小间隙。原 CSG、台位、Camera、灯光与业务不变；材质复用既有 V1 微表面。独立重建命令、CSG 对缝底可见深度的限制与历史 #66 生成器边界见资产规范，实际验收仍以 Issue 为准。

- 正式入口先用原玩家相机仰靠休息，开始值守后恢复原主台姿态。Esc / Menu 复用同一个 W 的设置页，按进入来源返回休息菜单、台位或文书。只有设置页暂停业务；普通 W 保留既有行为。设置只存设备偏好，退出仍走 RuntimeConnector3D 的音频收尾。

## 已实现与冻结职责

- 已有内容契约校验、统一流程命令、派单阶段与状态隔离；通用流程通过 tests/fixtures/runtime/ 的无剧情夹具验证，夹具不注册进正式 Catalog。
- 共享资料使用 Document/Field/Source 与文档版本；唯一 DispatchDocumentState 由 ActiveDispatchState 持有，生命周期撤销旧 session。DemoFlowManager 窄接口负责原子乘客收件、系统参考打开、左/右台查询完成取得、主台通话摘录、正式索证/质疑记录；W 只注入受限 Callable 端口。Registry 定义不等于玩家已取得；W 审查使用派单配置的条款适用性及字段组合规则，经统一验证后排入主台乘客回应；DSP-208-041 按同一取得渠道配置 Q1–Q4。摘录使用真实会话、固定文书版本和实际原句来源，Q1 与 Q2-B 共用 #114。契约与旧 #84–#90 审计见 [共享资料契约](docs/design/case-001-document-contract.md)。
- VerificationTerminal3D 挂在既有玩家 Camera 下，用 Blender 机壳和独立 CanvasLayer 表现 W/View 呼出终端。按可用画面的宽高上限等比缩放，用模型 16:9 内屏的四角投影定位 CanvasLayer。Inspector 的宽高参数是画面边距限制，不改变物理比例。VerificationWorkspace/DocumentWindow只持受限资料端口、固定版本引用和本单窗口/滚动/阅读状态，从屏幕下方垂直开合。可折左目录按取得渠道分为乘客材料、规程与样板、人员记录、楼层档案和陈述摘录；目录找回同版本的已开文档，整理窗口负责并排；RuntimeConnector转发session及资料变化。历史入口默认折叠在对应文档内部，仅在已取得旧版确实存在时显示；关闭旧版后可从所属栏目打开最新、再从文件内精确重开旧版。引用来自取得事件，无第二版本库。双证据框各自清空，主体定位精确版本的字段或原文；交付失败提示保留，玩家界面没有重试入口。W开关键优先消费，开合期拦截资料操作，完全展开后其余键盘交给聚焦GUI，GUI后拦截剩余键；输入接管同时阻断三台事件和手柄轮询，主监视器继续解析，W 遮挡时暂缓呈现，收起后恢复有效原焦点或当前台位默认焦点，持有输入释放/回中后再使用。局部字号随画布实际缩放补偿，正式空舱仍无自动资料/剧情；手动夹具预览见[手动资料预览](tests/docs/visual-and-manual.md#手动资料预览)。
- #98 的运输使用原右台拨杆及运行联锁。乘客在舱且门关闭时，可在停靠后重新选路；发车成功才追加行程。OPEN 后的离舱动作以派单会话、动作代次和楼层核对完成回执，失败时保留派单并恢复舱内，收到有效回执后才由 CLOSE 结单。DSP-208-041 在 205、206、208、228 允许离舱，其他有效停靠层可开门并拒绝离舱，关门可继续运输。结果附接乘、申报、实际行程和离舱、已交付核验问题及资料取得记录。
- 已有三台 UI、实时监控、分层 2.5D 切片、纸片乘客、门动画和登/离舱表现。
- 正式业务状态归运行层；表现层不另存派单数据库或决定业务结果。摄像头提供证据，乘客内容来自资源而非 UI 硬编码。
- 不重复创建 GameRuntime、DemoFlowManager、ContentRegistry、DialogueManager、第二套业务状态机或第二 Godot 项目。
- 测试基础设施只验证项目，不参与游戏运行时。测试入口与限制见 `tests/README.md`。
- `addons/godot_ai/` 固定为官方 Godot AI v4.1.0 开发基础设施；`_mcp_game_helper` 只为编辑器启动的游戏进程提供截图、日志和运行时检查，不是 gameplay Manager，导出时由插件剥离。

## 已知技术债与验证边界

- 监控摄影棚的资源文件名仍包含 test，但已被主场景引用，不能当作可删除的测试夹具。
- RuntimeConnector3D 的若干表现依赖缺失时会降级；结构检查应指出正式接线丢失，不能仅以进程正常退出判断健康。
- 正式根窗口关闭由RuntimeConnector3D.request_quit收尾：暂停新业务，停止音频，用无Autoload的audio_shutdown.gd弱引用辅助脚本等待播放实例释放，真实时间超时1秒则报错并退出1。仅真正current_scene接管窗口关闭，临时测试实例不更改全局策略。
- 当前smoke从配置读取正式入口并验证播放中的正常关闭；--quit-after/Editor Stop等直接终止方式绕过收尾，不能据此宣称Godot引擎的音频退出缺陷已经修复。
- Headless 检查不验证 D3D12 实际画面、鼠标焦点、字体可读性、音频或体验节奏；仍需 Godot 人工体验验收。
- 操作舱和监控采用简化/占位美术；不得把现有装饰层级、坐标或材质冻结成结构 API。

## 内容重置后的验证边界

- ContentResetTests 验证正式值守接入首单，并在结束值班后验证空舱查档和自由停靠。DSP208041Tests 通过真实操作台与实际对白解析验证本单核验、拒绝离舱、续运和结单。
- camera_feeds 及其 getter、内容校验已删除；监控继续使用真实渲染链。
- 未配置 initial_shift 为正常空闲态，不当成空值班错误或值班已结束。
- 历史美术源、素材重建工具和开发日志保留；它们不代表旧剧情仍在正式运行。
- 第二阶段已删除确认失用的旧4K纹理组、独立参考/测试图、屏幕shader、墙体小样场景和占位运行音效；逐文件清单见 docs/development/content-reset-stage2-files.json。
- Blender/Aseprite源、现用纹理及被生成脚本读取的旧材质和派生输入保留；不能仅凭运行时无引用判为废弃。
