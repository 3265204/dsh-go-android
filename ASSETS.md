# 品牌与素材

DSH for Android 的源码以 AGPL-3.0 发布（见 [LICENSE](LICENSE)）。上游 DSH Go 的名称、品牌标识及其衍生图形不在 AGPL-3.0 授权范围内，版权归上游作者 ccch1mneyyy 所有。可以为构建、测试和运行本仓库使用。以修改版或衍生作品再发布时，请换成自己的名称和素材。

| 素材 | 位置 | 说明 |
| --- | --- | --- |
| 应用图标与品牌鲸鱼 | [矢量母版](src/flutter/assets/brand/)、Android 图标资源、`src/flutter/lib/ui/shell/brand_glyph.g.dart` | 方案 A，单株螺旋水芽和左上方两颗水珠 |
| 启动画面和对话动画 | [矢量绘制](src/flutter/lib/ui/shell/whale_art.dart)、[启动时间线](src/flutter/lib/launch/whale_motion.dart)、[对话指示器](src/flutter/lib/ui/chat/widgets/whale_indicator.dart) | 新对话播放一次，回复时按输出速度循环。减少动画时显示静态图形。 |
| 插件岛页面资源 | `src/flutter/assets/islands/` | 当前插件页面运行时使用 |
| 图标字体 | `src/flutter/assets/fonts/DshIcons.ttf` | 由 Phosphor 图标裁剪生成，遵循其许可 |
| JetBrains Mono | `src/flutter/assets/fonts/JetBrainsMono-*.ttf` 与 `OFL.txt` | SIL Open Font License |

Android 最低支持 API 26。桌面图标用 `mipmap-anydpi-v26/` 的自适应 XML，不维护低版本用的分辨率 PNG。

第三方代码、字体、图标与运行时组件的完整声明见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。

图形以 [glyph-mono.svg](src/flutter/assets/brand/glyph-mono.svg) 为准。修改后运行 `python3 src/flutter/tool/make_brand_mark.py` 同步明暗 SVG、Flutter 路径、Android 启动器前景和通知图标。用 `python3 src/flutter/tool/make_brand_mark.py --check` 检查是否同步。桌面预览和启动器共用相同的安全区缩放，保留现有图标配色和启动器别名。
