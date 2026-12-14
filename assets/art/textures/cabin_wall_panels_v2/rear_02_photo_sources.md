# 后壁中央替换板摄影贴图

`rear_02_photo_albedo.png` 是一张 1024 × 2048 的不透明 sRGB Albedo。摄影底材采用旧白色漆面，补漆、擦痕和检修口下方的积灰由两张原图的独立裁切拼成。压低原照片的大尺度明暗和色偏，保留涂层颗粒及磨损。图像未烘焙 Godot 照明。灰钢裁切使用用户提供的 1820 × 1820 PNG 版本，实际输入 SHA-256 为 `6d015dfcb7f73a528427da40e320679ed0be075d0d6a8b0fa1acd3c772916e2e`。表中 SHA-1 为 Commons 上的 JPG 原档标识。

| 来源 | 作者与许可 | 使用位置 | 原档 SHA-1 |
| --- | --- | --- | --- |
| [旧白漆钢板](https://commons.wikimedia.org/wiki/File:White_painted_slightly_worn_scratched_chipped_steel_metal_surface_seamless_texture.jpg) | Sisters.seamless，CC0 1.0 | 底漆、检修盖侧边旧补漆与下沿较新的补漆 | `c08f15462e88786b445532468b2bad85f94b6617` |
| [灰色磨损钢板](https://commons.wikimedia.org/wiki/File:Grey_slightly_scuffed_worn_scratched_rough_leaking_seamless_metal_steel_texture.jpg) | Sisters.seamless，CC0 1.0 | 盖板下方局部积灰、擦痕与左侧板边磨损 | `e625c2dfe5372b6bbc6be7253774d7568e117a0c` |

标准 UV Quad 只遮盖 `Panel_Rear_02` 的内侧平面，使用原替换板的微表面贴图与强度。关闭场景中的 `后壁/后壁中央板摄影样板` 即可查看原板。
