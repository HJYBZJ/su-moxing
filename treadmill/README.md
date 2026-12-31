# 商用跑步机 SketchUp 参数化生成脚本

适用于 **SketchUp 2020 及以上版本** 的 Ruby 参数化建模脚本（[`treadmill.rb`](./treadmill.rb)），参考现代高端商用跑步机造型，一键在原点生成分组成层级、材质齐全、自动打包为独立组件的商用跑步机 3D 模型。

## 模型规格与约定

- **默认外廓尺寸**：总长 `2100 mm` × 总宽 `900 mm` × 总高 `1600 mm`
- **坐标系与原点**：
  - 原点 `(0, 0, 0)` 位于 **跑台中心正下方地面**
  - `X 轴`：宽度方向（左侧 `-450 mm` 到右侧 `+450 mm`）
  - `Y 轴`：长度方向（后部上台端 `-1050 mm` 到前部电机罩端 `+1050 mm`，跑者面朝 `+Y` 方向）
  - `Z 轴`：高度方向（地面 `0 mm` 向上到控制台最高点 `1600 mm`）
- **单位**：毫米（`mm`），脚本默认自动将模型显示单位切换为毫米（可通过参数关闭）
- **自动成组与组件**：运行后自动将全部结构打包为单个组件 `商用跑步机`，并支持 `Ctrl + Z` / `Cmd + Z` 单步撤销

---

## 如何在 SketchUp 2020 中运行

### 方式一：通过 Ruby 控制台加载（推荐）

1. 打开 SketchUp 2020，新建或打开一个模型。
2. 点击顶部菜单栏 **窗口 → Ruby 控制台**（英文版：`Window → Ruby Console`）。
3. 在底部输入框中输入以下命令并按 **回车**（请替换为你的本地实际路径，**注意使用正斜杠 `/`**）：

```ruby
# Windows 示例
load "D:/work/su-moxing/treadmill/treadmill.rb"

# macOS 示例
load "/Users/yourname/su-moxing/treadmill/treadmill.rb"
```

4. 控制台输出 `[CommercialTreadmill] 商用跑步机组件「商用跑步机」生成完成！` 后，视图会自动缩放居中，即可看到生成好的 `商用跑步机` 组件。

### 方式二：修改参数后直接重载

修改 `treadmill.rb` 顶部的 `PARAMS` 数值并保存后，在 Ruby 控制台再次执行同一条 `load "..."` 命令，即可无警告立即按新尺寸重新生成。

### 方式三：不改源码，临时按自定义尺寸生成

先通过 `load` 加载过一次脚本后，也可以在 Ruby 控制台直接传参调用：

```ruby
CommercialTreadmill.build(
  total_length: 2200.0,
  total_width:   950.0,
  total_height: 1650.0
)
```

---

## 如何修改参数

打开 [`treadmill.rb`](./treadmill.rb)，所有可调参数都集中在文件开头的 `CommercialTreadmill::PARAMS` 中，单位统一为 **毫米（`mm`）**，各部件位置已做联动约束，调整主尺寸后各部分会自动贴合。

### 1. 整体尺寸与跑台底座

| 参数名 | 默认值 | 说明 |
| :--- | :---: | :--- |
| `total_length` | `2100.0` | 跑步机总长（Y 轴） |
| `total_width` | `900.0` | 跑步机总宽（X 轴） |
| `total_height` | `1600.0` | 跑步机总高（Z 轴，控制台最高点） |
| `deck_ground_clearance` | `42.0` | 跑台侧裙底面离地间隙 |
| `deck_height` | `240.0` | 跑台两侧边条顶面高度 |
| `deck_side_inset` | `10.0` | 底座相对整机最大宽度的单侧内缩 |
| `belt_width` | `580.0` | 跑带宽度（自动限制在两侧边条之间） |
| `belt_recess` | `4.0` | 跑带相对边条顶面的下沉深度 |
| `motor_hood_length` | `520.0` | 前端电机罩长度 |
| `motor_hood_rise` | `38.0` | 电机罩顶面高出跑台的弧形隆起高度 |
| `rear_cap_length` | `68.0` | 后部深灰弧形包角端盖长度 |

### 2. 立柱、扶手与控制台

| 参数名 | 默认值 | 说明 |
| :--- | :---: | :--- |
| `upright_width` | `76.0` | 单根立柱横向厚度（X 方向） |
| `upright_depth_bottom` | `176.0` | 立柱底部前后宽度（Y 方向） |
| `upright_depth_top` | `146.0` | 立柱顶部前后宽度（Y 方向） |
| `upright_base_y_ratio` | `0.34` | 立柱底部中心 Y 坐标占总长的比例 |
| `upright_lean_offset` | `500.0` | 立柱底部到顶部的倾斜水平偏移（正值还原参考图斜姿，负值反向倾斜） |
| `handrail_height` | `1095.0` | 水平扶手顶面高度（Z 轴） |
| `handrail_rear_extend` | `425.0` | 扶手向跑者侧的水平延伸长度 |
| `handrail_front_sweep` | `230.0` | 扶手向前过渡至控制台的弧段长度 |
| `handrail_thickness` | `96.0` | 扶手侧面竖向厚度 |
| `crossbar_diameter` | `40.0` | 前部心率握把横杆管径 |
| `console_top_y_ratio` | `0.36` | 控制台最高点 Y 坐标占总长的比例 |
| `screen_width` | `540.0` | 倾斜显示屏画面宽度 |
| `screen_height` | `336.0` | 倾斜显示屏画面斜向高度 |
| `screen_bezel` | `24.0` | 显示屏外框单边宽度 |

### 3. 底部滚轮、材质颜色与精度选项

| 参数名 | 默认值 | 说明 |
| :--- | :---: | :--- |
| `front_wheel_diameter` | `84.0` | 前部移动滚轮直径（底部精确贴地 `Z = 0`） |
| `front_wheel_width` | `36.0` | 前部移动滚轮宽度 |
| `rear_roller_diameter` | `64.0` | 后部跑带驱动尾轴滚筒直径 |
| `foot_pad_diameter` | `54.0` | 底部 4 个橡胶支撑脚垫直径 |
| `color_matte_black` | `[32, 33, 36]` | 整体哑光黑 RGB |
| `color_dark_gray` | `[78, 82, 88]` | 边条 / 立柱局部深灰 RGB |
| `color_accent_gray` | `[126, 130, 138]` | 扶手铭牌 / 机头徽标浅深灰 RGB |
| `color_belt_black` | `[14, 14, 16]` | 跑带纯黑 RGB |
| `color_screen_dark` | `[14, 18, 24]` | 显示屏深色基底 RGB |
| `color_screen_glass` | `[96, 118, 146]` | 显示屏透明亮面玻璃层色调 |
| `screen_glass_alpha` | `0.14` | 显示屏亮面玻璃层透明度（`0~1`） |
| `curve_segments` | `14` | 圆弧、滚轮分段数（增大更圆滑，建议 `12~24`） |
| `set_model_units_mm` | `true` | 是否自动将当前 SketchUp 模型单位设为毫米 |
| `component_name` | `"商用跑步机"` | 自动生成的组件名称 |

---

## 组件大纲结构（Outliner）

脚本严格按结构分组命名，方便在 SketchUp「大纲」面板中单独选中、隐藏或替换材质：

```text
商用跑步机 (组件)
├── 跑台底座 (群组)
│   ├── 底座主体          # 哑光黑侧裙与承重底盘
│   ├── 跑带面            # 纯黑宽幅跑带（后部包绕尾轴）
│   ├── 两侧边条          # 深灰防滑边条、后部深灰弧形端盖、立柱底部护板
│   └── 前端电机罩        # 哑光黑流线机头罩与顶部装饰徽标
├── 前倾立柱 (群组)
│   ├── 左侧立柱          # 哑光黑主体 + 外侧局部深灰饰板
│   └── 右侧立柱          # 哑光黑主体 + 外侧局部深灰饰板
├── 两侧扶手 (群组)
│   ├── 左侧扶手          # 哑光黑扶手 + 后端外侧深灰铭牌
│   ├── 右侧扶手          # 哑光黑扶手 + 后端外侧深灰铭牌
│   └── 前部心率握把      # 弧形握把 + 深灰心率感应区 + 中央快捷拨杆
├── 顶部控制台 (群组)
│   ├── 控制台外壳        # 上扬侧翼与一体式背部流线外壳
│   ├── 操控台与置物槽    # 手机置物槽与左右水杯托环
│   └── 倾斜显示屏        # 哑光黑外框 + 深色屏面 + 透明亮面玻璃与柔和斜高光
└── 底部滚轮 (群组)
    ├── 左前滚轮          # 橡胶滚轮 + 深灰轮毂与轮架
    ├── 右前滚轮          # 橡胶滚轮 + 深灰轮毂与轮架
    ├── 后部尾轴滚筒      # 跑带后驱动金属滚筒与轴芯
    └── 底部支撑脚垫      # 前后 4 点橡胶脚垫（精确贴地 Z=0）
```

---

## 材质说明与渲染建议

脚本会自动在模型材质库中创建以下命名材质：

- `Treadmill_MatteBlack`：整机哑光黑外壳
- `Treadmill_DarkGray`：边条、立柱外饰板、后端盖、轮架等局部深灰
- `Treadmill_AccentGray`：扶手侧标牌、电机罩徽标、拨杆细节浅深灰
- `Treadmill_BeltBlack`：跑带纯黑
- `Treadmill_RubberBlack`：滚轮与底部脚垫橡胶黑
- `Treadmill_ScreenDark` + `Treadmill_ScreenGlass` + `Treadmill_ScreenShine`：深色屏幕基底 + 透明亮面玻璃覆层 + 隐藏边线的柔和斜高光，在 SketchUp 2020 原生视口下即可呈现「深色带一点亮面」质感；若导入 V-Ray / Enscape / Lumion 渲染，可直接为 `Treadmill_ScreenGlass` 提高反射光泽度或将屏幕 UI 贴图赋给 `Treadmill_ScreenDark`。
