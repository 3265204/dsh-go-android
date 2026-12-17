# 品牌与素材

DSH Go 的源码以 AGPL-3.0 发布（见 [LICENSE](LICENSE)），但 DSH Go 名称、品牌标识及其衍生图形不在 AGPL-3.0 授权范围内，版权归上游作者 ccch1mneyyy 所有。可以为构建、测试和运行本仓库使用；以修改版或衍生作品再发布时，请换成自己的名称和素材。

| 素材 | 位置 | 说明 |
| --- | --- | --- |
| 应用图标与品牌鲸尾图形 | `src/flutter/assets/brand/`、生成的启动图标资源与 `src/flutter/lib/ui/shell/brand_glyph.g.dart` | 依 anywhere-labs/dsh-desktop 的 `whale-cobalt.svg` 重绘，MIT，Copyright (c) 2026 Anywhere Labs；详见 `THIRD_PARTY_NOTICES.md` |
| 鲸尾活动指示动画 | `src/flutter/assets/whale/` | 对话活动状态动画，仍用于当前界面 |
| 插件岛页面资源 | `src/flutter/assets/islands/` | 当前插件页面运行时使用 |
| 图标字体 | `src/flutter/assets/fonts/DshIcons.ttf` | 由 Phosphor 图标裁剪生成，遵循其许可 |
| JetBrains Mono | `src/flutter/assets/fonts/JetBrainsMono-*.ttf` 与 `OFL.txt` | SIL Open Font License |

Android 最低支持 API 26。桌面图标用 `mipmap-anydpi-v26/` 的自适应 XML，不维护低版本用的分辨率 PNG。

第三方代码、字体、图标与运行时组件的完整声明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

鲸尾的轮廓和笔画宽度以 `src/flutter/assets/brand/glyph-mono.svg` 为准。修改后运行 `python3 src/flutter/tool/make_brand_mark.py` 同步 SVG 变体和生成资源；用 `python3 src/flutter/tool/make_brand_mark.py --check` 检查是否同步。五个 Android 启动器前景共用 `@string/brand_whale_tail_path`，各自保留配色。
