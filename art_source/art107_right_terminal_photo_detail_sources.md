# ART-10 v2 · Right Terminal Photo Detail Pass

Base editable scene: `art107_right_terminal_photo_uv.blend` in the #107 worktree. The #108 worktree hosts this visual review. The original photo UVs, material inputs and 23 meshes are present in the new editable copy. Numbered `Detail` UV maps place independently packed photo patches. The existing `Game_UV` was transferred from the previously deployed atlas version. Blender Cycles baked only diffuse color at 1024² with 8-pixel island extension. The new GLB contains the same geometry and sampler data as `art107_right_terminal_atlas.glb`.

| Photograph | Applied detail |
| --- | --- |
| [Electrical switchgear, P199, public domain](https://commons.wikimedia.org/wiki/File:Electrical_switchgear.JPG) | Punched grille rectified from a photograph of the front of a switchgear cabinet, placed on the display housing's right cheek. |
| [IndustrialSwitchgear, Mainstreetmark, public domain](https://commons.wikimedia.org/wiki/File:IndustrialSwitchgear.JPG) | Small light-toned equipment-plate crop on the underside of the display housing. It serves as a physical surface detail and adds no gameplay text. |
| [Bolted grey metal panel, Sisters.seamless, CC0 1.0](https://commons.wikimedia.org/wiki/File:Bolted_top_edge_grey_textured_cast_finish_clean_rough_metal_sheet_surface_texture.jpg) | Lower keypad fixing points, the narrow keypad lip and four turned strips used to assemble the lower cabinet's service-panel perimeter. |
| [Electrical enclosure, SMC, public domain](https://commons.wikimedia.org/wiki/File:Electricalenclosure.JPG) | Local softer surface marks on the lever mounting face. Its existing functional label remains a separate project asset. |
| [Esselte oscilloscope, Unnerving duck, CC0 1.0](https://commons.wikimedia.org/wiki/File:Esselte_oscilloscope.jpg) | A clear enamel crop to clean the stretched lower-edge grille pattern in the pre-bake source. |

Patches were cropped, color-balanced, masked and placed on individual faces before baking. The preview lights in the Blender source are for the comparison render. Godot uses #108's existing lights. Restore the `art107_right_terminal_atlas.glb` reference in the right-terminal visual wrapper to return to the previous Godot version.
