# 操作舱与候梯厅

主台保留实拍的旧面板，档案台用单独的压板和按键框，右台有后换的显示箱。后门两扇钢板的色差和设备的装配方式用来区分更换批次。后方检修门和调度电话都是布景。

## 重新制作

在独立工作区的仓库根目录运行下列命令。脚本会覆盖本套装配的三个 GLB 和表面遮罩。

```powershell
python -B art_source/station_works/station.py
```

需要 NumPy 和 Pillow。几何以米为单位。
`fabric.py` 把几何按装配部件合并。`press.py` 从四面墙的几何烘出 2048 × 1536 的 `station_prints.png`。
图集上排为前后墙，下排为左右墙。R 为积灰与流痕（0.5 中性），G 为边缘露底，B 为接触遮蔽（1 不遮蔽）。
`station_enamel.gdshader` 按模型坐标取样，遮罩以线性数据读取。顶点色记录底色，发光件的 UV 横坐标加 4。纵坐标每两个单位区分一种材质，依次为烤漆、裸金属、橡胶、冷压钢板和纸张。
`cabin_tubes.gdshaderinc` 按灯管实际位置计算表面反射。移动灯具时一并校对管轴位置、长度和亮度比。
模型内节点名和顺序决定场景里的材质覆盖，请保留。

- `duty_station.glb` 在 `scenes/visuals/duty_station.tscn` 组合。后门原有开口由完整钢板封住。压筋、橡胶圈和扶手在钢板前方，背后没有井道场景。
- `passenger_cladding.glb` 为监控层 2 的门扇和门框装配。门扇仍由原动画根带动。
- `waiting_hall.glb` 为门外层 4 的共用墙裙、线管和灯具，随主背景层显隐。未来采用不同门洞布局的楼层需要复核其适配性。
- `dispatch_receiver.glb` 为单独的 Blender 资产。只在新的空白 Blender 场景中运行 `handset.py` 并调用 `build_receiver(Path(输出目录))`，目标目录需已存在且无同名 GLB。导出只选择新建集合，无摄像机、灯光或动画。

## 表面与校验

复用了仓库的 [旧漆钢板](../../assets/art/textures/cabin_wall_panels_v2/rear_02_photo_sources.md)、[M4 摄影钢板](../art109_right_wall_photo_sources/SOURCES.md)、原舱顶字印和橡胶地板。原照片与模型贴图没有覆盖。管路、压条、机壳与后门嵌板由随附的脚本和着色器生成。主台、档案台和调度台的接触痕迹以各自的设备尺寸为准。改动按键或设备位置时需复查贴合。

重导入后从正式主场景开始，查看仰视、三台、后门，再去 208 切换两路监控，检查乘客脚底、门槛、楼号和关门后的对白。操作台外形调整不得挡住屏幕、按键和滚轮。
