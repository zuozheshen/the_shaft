# #109 Step 3B 摄影素材预处理

| 编号 | 原档 | 裁切中间件 | 预处理输出 |
| --- | --- | --- | --- |
| 02 | `brands-people-7JDv9vBeYQA-unsplash.jpg` | `02_crop.png`，984 × 2120 | `02_preprocessed.png`，984 × 2120 |
| 06 | `Concrete Texture.jpg` | `06_crop.png`，2340 × 980 | `06_preprocessed.png`，2340 × 980 |

- 02 取下半部一块模板内侧，排除地面和周围接缝。原片四角从左上起顺时针为 `(1660,1740)`、`(2645,1640)`、`(2635,3850)`、`(1660,3770)`。保存的裁切中间件已做透视校正。
- 06 取右上侧同一板块，排除斜向台阶边和上下横缝。原片矩形为 `(3120,415)–(5460,1395)`，直接裁切。
- 两张分别估算低频亮度场，使用同一 RGB 增益减弱明暗梯度，并保持各自的中位亮度。保留原始灰色倾向、孔洞和模板纹理。
- 02 原片由 Brands&People 提供。 [Unsplash 照片](https://unsplash.com/photos/gray-concrete-wall-during-daytime-7JDv9vBeYQA) · [Unsplash License](https://unsplash.com/license)
- 06 原片由 Archiwriter1 提供。裁切件、预处理件和含该照片的对照图采用 CC BY-SA 4.0。 [Wikimedia Commons 原片](https://commons.wikimedia.org/wiki/File:Concrete_Texture.jpg) · [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)