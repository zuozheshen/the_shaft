# 人工体验、预览与美术工具验证

[返回测试索引](../README.md)

按 [Godot 视觉流程](../../docs/development/godot-ai.md)核对项目和会话。实机预览命令从已导入 worktree 的根目录执行，由用户运行并反馈。相应 headless 检查见[测试索引](../README.md#按改动定位专项)。

## 人工体验验收

在 Godot 4.7 运行正式入口，初始停靠 318，休息菜单等待「开始值守」。
进入三台后检查转向、门、滚轮、键盘、调阅与拨杆。行驶期间门控应受联锁，到站后才更新楼层表现。

### DSP-208-041 首单验收

1. 点击「开始值守」。主台 CASE 显示 DSP-208-041。按 E 到右台输入 208 并拉拨杆，按 Q 回主台按 OPEN，等登舱动作结束后按 CLOSE。
2. 按 W 打开核验终端，在乘客材料中打开机电岗位证。确认机电签发信息、卡面比例和五项字段。打开完整版规程，把 3.4 或机电补充规程第二条放 A，B 留空，提交后检查 #114 的 206、任务、时段和签发字段。
3. 重启首单，收起核验终端。在主台等初始陈述末页呈现后按麦克风底座摘录键。按 Q 到左台，两次按「乘客档案」读到当班工作记录。正文滚到底后继续下滚可展开任务历史，按「调阅」取得档案。将主台摘录与当班 206 字段放 A/B 可直接取得 #114。再用完整版 3.4 索证，应看到「已收到原派工单 #114。」
4. 返回主台摘录口头改派。在核验终端用它和机电第三条或经右台调阅的 228 访问要求核询。等两句坦白完整呈现，摘录后可用第一句与 228 访问要求追问。第二句不能替代第一句。208 右台详情显示独立的新风压差报告。
5. 分别试不做核验直送 228、去 214 开门听到拒绝后关门续运、抵达 228 保持闭门改送 208。允许离舱的楼层要等实际离舱后再按 CLOSE。208、205、206 都可结单。
6. 手动拉伸和并排岗位证、#114 及左台档案。检查固定文书比例、文字、字段定位、历史展开及音频和节奏。

Headless 不验证字体可读性、D3D12 画面、音频或节奏；Godot AI 自检和用户人工验收分别记录。
相关素材变更记录见[历史基线](historical-baselines.md#门按钮帽素材)。

## 实机预览

### W 电子部门岗位证明

在 Godot 打开 `res://tests/preview/w_role_card_preview.tscn` 后按 F6，或从仓库根目录运行：

```powershell
godot.cmd --path . --scene res://tests/preview/w_role_card_preview.tscn
```

从 703 接乘赵明远后自动并排打开电子岗位证和电子派工单。加 `-- --manual` 可从等待接乘开始。
卡面填满阅读区，拖动角柄时阅读区始终按 560×350 的设计比例等比缩放。检查肖像框、身份、签注和工号都在卡面内。将鼠标悬停在岗位证窗口标题上，查看取得渠道、版本和原始出处。用 Tab 或手柄经过卡内字段，选取资质进入 A 槽，再从派工单取一项进入 B 槽。点 A 槽应回到卡内对应字段，右台和左台调阅记录仍可按旧路径阅读。

在右窗先找 `181`、冷链补给和 `09:00–12:00`，再检查签发时间与完整单号。向左拖右下角缩小派工单，核对分区和字段位置等比缩放。点已引用的证据槽定位原字段，将鼠标悬停在派工单窗口标题上核对版本和来源。

美术替换位于 `res://scenes/ui/documents/department_role_certificate.tscn` 的 `CardFace` 下。更换以下 `TextureRect` 的 `texture` 即可：

| 节点 | 素材 |
| --- | --- |
| `CardArtwork` | 280×175 的电子底板和结构图形，显示为 560×350 |
| `DepartmentMark` | 27×27 的独立后勤标识 |
| `PhotoFrame/Portrait` | 70×85 的可替换中性像素肖像 |

Aseprite 源为 `art_source/ui/documents/logistics_role_card_v1.aseprite`。`Screen_Base` 和 `Screen_Structure` 合成为底板，`Department_Mark` 和 `Portrait_Placeholder` 独立导出。姓名、职位、资质、签注和工号均由 Godot 填入。运行时 PNG 在 `assets/art/ui/documents/`，采用无损、无 mipmap 和 nearest 采样。

从已保存的原生源导出到临时目录，以便先检查再替换对应 PNG：

```powershell
$src = 'art_source/ui/documents/logistics_role_card_v1.aseprite'
$out = '.godot/role-card-export'
New-Item -ItemType Directory -Force -Path $out | Out-Null
& $env:ASEPRITE_PATH --batch --ignore-layer Department_Mark --ignore-layer Portrait_Placeholder $src --save-as "$out/role_card_chrome.png" | Out-Host
& $env:ASEPRITE_PATH --batch --layer Department_Mark $src --crop '14,11,27,27' --save-as "$out/department_logistics_mark.png" | Out-Host
& $env:ASEPRITE_PATH --batch --layer Portrait_Placeholder $src --crop '17,56,70,85' --save-as "$out/role_portrait_placeholder.png" | Out-Host
```

### W 文书布局原型

在 Godot 打开 `res://tests/preview/w_document_layout_preview.tscn` 后按 F6。赵明远登舱后会自动打开同一 W 中的派工单与岗位证。
在派工单点时段、在岗位证点资质，核对 A/B 角标及从槽回到原字段。用 Tab 或手柄经过两栏和横排卡片，确认焦点清晰。
拖窄窗口，检查派工双栏的折行、卡片滚动与独立缩放。加 `-- --manual` 可以从 703 接乘开始，按正常路径调阅资料。

```powershell
godot.cmd --path . --scene res://tests/preview/w_document_layout_preview.tscn
```

现有阅读对照仍可运行。当班记录沿用现有样式，布局原型只识别岗位证明与物资转运派工单。

### W 文书阅读对照

在 Godot 打开 `res://tests/preview/w_reading_comparison_before.tscn`（改前）或
`res://tests/preview/w_reading_comparison.tscn`（改后），按 F6。
两边都从 703 接乘，自动走完登舱和关门，再并排打开派工单与当班记录。可打开「目录」→「乘客材料」查看岗位证明。

```powershell
# 改前
godot.cmd --path . --scene res://tests/preview/w_reading_comparison_before.tscn
# 改后
godot.cmd --path . --scene res://tests/preview/w_reading_comparison.tscn
# 改后，从 703 等待接乘开始，自己操作主台、左右台及 W
godot.cmd --path . --scene res://tests/preview/w_reading_comparison.tscn -- --manual
```

- 先看并排的任务地点和时段，再开岗位证。观察三种纸面是否一眼可分，拖窄一窗后确认中文折行和独立滚动。
- 在新版向下找「编号与来源」，确认人员编号、部门工号、派工单号及来源还可读。08:20 属于排班台账，08:25 出库与 08:26 回传属于总仓台账。
- 在两窗各选 `181 层 · 冷链补给` 入槽，并从槽定位回原文。切换 W 和台位后核对焦点与原窗口，再试左台逐份调阅和右台 181 档案。
- 验收字段样式时，先将鼠标移出文书正文，确认字段只留行首小点。将鼠标移动到一行右侧空白区，确认手形指针和文字附近的悬停提示。用 Tab 或手柄移到字段，确认焦点轮廓清晰。先选派工单、再选当班记录的目的地，原字段右侧应分别显示 A、B。清空左槽后检查 B 保持，点击右槽检查原字段定位。
- 收起 W 后可正常拨杆运输。到 181 后开门，等实际离舱再关门结单。冷链滞留上限是这次测试派工单的文书内容。

### 内容基准第一阶段

在已导入的 Godot 4.7 项目根目录运行以下命令，从 703 层接乘赵明远并优先验证资料。

```powershell
godot.cmd --path . --scene res://tests/preview/verification_workspace_preview.tscn -- --content-baseline --case-b
```

1. 主台按 OPEN，等监控中的乘客登舱，再按 CLOSE。按 W，在「乘客材料」确认收到《部门岗位证明》和《物资转运当次派工单》，打开派工单。
2. 收起 W，按 Q 转向左台。按「乘客档案」读《赵明远人员档案》，按「调阅」打开 W，确认其来自「人员记录」后关闭这一个窗口。收起 W，再按左台「乘客档案」切到《当班排班与工作任务记录》，按「调阅」。
3. W 中按「整理」，把派工单和当班记录并排。逐窗滚动，核对单号 `LG-TR-4204-083`、人员编号 `P-07-204815`、部门工号 `LG-02-1184`、目的地 181 及 `第 42 周期第 04 日 09:00–12:00`。派工原文顶部显示签发来源及版本，当班记录的正文在字段区下方。检查 08:10 签发、08:20 更新以及 08:25 出库和 08:26 回传。
4. 分别点击两窗的「目的地：181 层」字段入槽，可点槽卡定位回原文。按「质疑」应显示「暂未找到需要进一步说明的依据。」槽内引用保留，主监视器保持静默。可清空槽位，再用另一对字段复查。
5. 收起 W，从左台按 E 回主台，转向完成后再按 E 到右台。在实体键盘输入 `181`，确认摘要显示「后勤物资接收」，再按「调阅档案」确认 W 打开《181 楼层档案》。收起 W 后可直接拨杆去 181。要验证改送，先清空并输入 `901`，拨杆到站后保持门关着，再输入 `181` 并拨杆。到 181 再回主台 OPEN，等观察到乘客离舱后 CLOSE 结单。

去掉 `--case-b` 可从 402 层开始完整两单。林秀英登舱时自动提交空批次。等乘客登舱后关门，直接用右台输入 `901` 并拨杆，到站后 OPEN，等离舱再 CLOSE。下一单自动开始，按右台拨杆去 `703` 接乘赵明远。

阅读时对照默认窗口和并排窗口的中文字形、长字段换行、中英文混排，以及时间范围的辨认度。观察两窗滚动是否独立，首屏到可入槽的关键字段要滚几次，字段选中后槽卡与原文定位是否清楚，收起 W 后左台原阅读位置是否保留。可分别用 1080p 和常用小窗口试读。

本夹具在 B 中启用现有字段控件，业务仍使用普通空规则派单和真实质疑入口。自动专项通过 `--content-baseline-only` 运行，见[定向结果判定](runner.md#定向结果判定)。

### 三文件陈述拖选原型

在 Godot 中运行 `res://tests/preview/statement_selection_preview.tscn`。
维修申请已打开，当班任务单在「已调阅资料」，维修核验规程在「规程 / 样板」。
在维修申请中拖选「001」后点「加入比对」，槽内会显示「001」和资料出处。
说明文字和跨行片段也可加入。手柄用方向键选择段落，按 A 高亮，松开再按 A 加入。
可点槽位旁的「定位原文」回到出处。自动回归见 [W 终端专项](documents-and-consoles.md#w-呼出终端定向检查)。

### 休息入口与设置页

在独立游戏窗口验证显示预览和 15 秒回退。用实体手柄确认返回路径与按键，检查布局和实际音量。自动覆盖见[休息入口与开发者页](runtime-and-structure.md#休息入口与开发者页)。

### 手动资料预览

```powershell
godot.cmd --path . --scene res://tests/preview/verification_workspace_preview.tscn
```

预览安装仅进程内的无剧情夹具，直接复用正式main_3d与唯一运行层/W组件。
在612接乘层执行真实登舱命令后，身份证明和维修任务表从乘客原子上传进入乘客材料；
楼层档案由预览驱动模拟右台查询完成取得。另有系统规程和样板，未伪装系统乘客档案。
默认打开三窗；F6提交维修任务表v2，旧窗仍可“查看新版”。
关闭旧窗后，从乘客材料打开维修任务表最新版，再展开窗内“历史版本”重开v1；
左右台结果和系统参考也沿同一路径从各自栏目打开最新、在文档内读旧版。
历史入口仅在已取得旧版确实存在时出现，默认折叠；仅首次取得v2不会显示虚构v1。
展开历史滚到列表起点，收折恢复先前正文位置。目录找回原窗时只置顶聚焦，其他资料仍可继续阅读。
「整理窗口」收折目录留出阅读区；“目录”可重新打开。正式默认入口和Catalog仍是空舱。
F6仅为预览脚本输入，不新增正式 InputMap 或自动剧情。审查与证据托盘的操作见 [W 审查预览](#w-审查预览)。
小屏局部补偿字号，四窗可见行数较少，须独立滚动；最终阅读密度与手柄体验待用户验收。

### 左台乘客档案预览

```powershell
godot.cmd --path . --scene res://tests/preview/left_lookup_preview.tscn
```

预览中按 Q 转到左台，按「乘客档案」查询 P-017，连续按键切换三份文档。滚轮只滚动当前正文。
按「调阅」直接打开 W 中这一份。收起 W、切换到另一份再调阅，可保留两窗并自动并排。
W 的规程/样板和已调阅资料中另有夹具参考及右台来源档案，左台文档须由玩家调阅。
F6 更新维修任务表，从系统日志重新进入档案可查看新版。F7 切换到无工作记录乘客。
正式默认入口仍为空舱。实机可读性、铭牌和手柄体验单独验收。

### W 审查预览

```powershell
godot.cmd --path . --scene res://tests/preview/document_review_preview.tscn
```

在预览中按 W 打开「维修核验规程」，将条款「加入比对」，保留另一项为空，再点「提出质疑」。收件箱可查看工作许可补件，收起 W 后从主监视器读取回应。
也可依次点击「维修申请」和「当班任务单」目的楼层字段旁的「加入比对」，再点「提出质疑」。收起 W 查看乘客回应。

### 主台通话摘录预览

```powershell
godot.cmd --path . --scene res://tests/preview/call_excerpt_preview.tscn
```

面向主台，等监视器显示陈述末页后按麦克风底座的浅灰方块，再按 W 从「陈述摘录」打开乘客原文。复按只提示已取得，未完整呈现的陈述不可摘录。正式入口点击「开始值守」并完成接乘后，可用同一入口摘录 DSP-208-041 陈述。

### 右台楼层档案预览

```powershell
godot.cmd --path . --scene res://tests/preview/right_lookup_preview.tscn
```

转向右台，用实体数字键输入 001，再按「调阅档案」打开 W。F6 更新 001 的来源版本，
收起 W 后再次按调阅键先刷新摘要，再按一次取得新版。005 为不支持静态停靠的测试层。正式空舱无需预览夹具。

### 运输改送预览

可复用[右台楼层档案预览](#右台楼层档案预览)。用右台拨杆到 612 接乘，回主台 OPEN，等乘客登舱后 CLOSE。再用右台去 900，到站后保持门关闭，拨杆改去 742。最终到站后在主台 OPEN，等乘客离舱，再 CLOSE 结单。

## 318 美术工具验证

以下命令用于独立美术制作流程。原空舱内容重置验收未要求运行本节命令。

### #75 Pass A/B 只读布局检查

此步骤只读布局与清单。

```powershell
godot.cmd --headless --path . --script res://tools/aseprite/validate_floor_profile.gd -- --check-layout
```

成功要求退出码 0 和 `LAYOUT CHECKS PASS`。它实例化正式 main_3d，对照
`art_source/floors/floor_slice_layout_v1.json` 检查七个 Quad、完整 Transform、
320×240 机位参数、固定遮挡、Marker、共享编号字号/描边/颜色/贴墙位置和规范化 LF 源文件 hash。
`--print-layout` 可附加输出当前几何 JSON；命令始终只读正式源和清单。
mask 来自 B 的实机校对与固定 Box 射线计算，命令不把几何一致性冒充截图验收。
几何门只读冻结清单；318 正式美术以 ART09 Darker R3 Profile 与 receipt 为准。

### #75 Pass C CLI 与导入校验

CLI 需要本地 Aseprite 1.3.x，运行前先设置 `ASEPRITE_PATH`。Profile 校验需要已导入的 Godot 项目。

```powershell
powershell.exe -NoProfile -File .\tests\tools\aseprite_pipeline_tests.ps1 -AsepritePath "$env:ASEPRITE_PATH"
godot.cmd --headless --path . --script res://tools/aseprite/validate_floor_profile.gd -- --check-profile --density=64
```

检查 CLI 和 Profile 命令均返回退出码 0，分别出现 `ASEPRITE PIPELINE TESTS PASS` 和 `FLOOR PROFILE CHECKS PASS`。

CLI fixture 覆盖正式隐藏层违规、辅助层/参考层排除、RGB 精确 palette、
二值 alpha、固定空层、重复七图 hash/source 不变、新参考副本及拒绝覆盖、
部分发布失败回滚、未知输出与越界路径、未批准正式导出门。
Profile 检查实际七图导入尺寸/像素与 receipt、材质 Scissor 0.5、白色 × tint 和冻结几何。
运行时测试另验证 null/reset 恢复原透明模式、threshold 与 material_override。
CLI 的通过范围限于本节工具验证。工程收尾和人工体验按[测试索引](../README.md#何时运行)执行。
318 正式源与测试 fixture 的色板不同；正式输入使用显式 Source/PaletteFile，禁止以诊断输入误覆盖正式美术。
完整命令和失败恢复见 [管线文档](../../docs/development/aseprite-floor-pipeline.md)。
