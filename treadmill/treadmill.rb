# frozen_string_literal: true
# encoding: UTF-8
#
# =============================================================================
# 商用跑步机参数化生成脚本（适用于 SketchUp 2020 及以上版本）
# =============================================================================
# 使用方式：
#   1. 在 SketchUp 2020 中打开「窗口 -> Ruby 控制台」（Window -> Ruby Console）
#   2. 输入：load "/你的路径/treadmill/treadmill.rb"  并回车
#   3. 脚本将在模型原点 (0, 0, 0) 处自动生成完整的商用跑步机组件
#
# 坐标系约定：
#   - 原点 (0, 0, 0)：跑台中心正下方地面
#   - X 轴：宽度方向（左侧 -W/2，右侧 +W/2）
#   - Y 轴：长度方向（后部上台端 -L/2，前部机头端 +L/2；跑者面朝 +Y）
#   - Z 轴：高度方向（地面 0，向上 +H）
#   - 单位：毫米 (mm)
# =============================================================================

require "sketchup.rb"

module CommercialTreadmill
  # 允许重复 load 脚本时无警告刷新参数
  remove_const(:PARAMS) if const_defined?(:PARAMS, false)

  # ===========================================================================
  # 可调参数区（所有尺寸单位均为毫米 mm，修改后重新 load 脚本即可生效）
  # ===========================================================================
  PARAMS = {
    # --- 整体外廓尺寸 ---
    total_length:          2100.0, # 总长 (Y轴)
    total_width:            900.0, # 总宽 (X轴)
    total_height:          1600.0, # 总高 (Z轴)

    # --- 跑台底座 ---
    deck_ground_clearance:   42.0, # 跑台裙边底部离地间隙
    deck_height:            240.0, # 跑台边条顶面高度
    deck_side_inset:         10.0, # 底座侧面相对整机最大宽度的单侧内缩量
    belt_width:             580.0, # 跑带宽度
    belt_recess:              4.0, # 跑带相对两侧边条顶面的下沉量
    motor_hood_length:      520.0, # 前端电机罩长度
    motor_hood_rise:         38.0, # 电机罩顶面高出跑台顶面的弧形隆起高度
    rear_cap_length:         68.0, # 后部深灰弧形端盖长度

    # --- 前倾立柱 ---
    upright_width:           76.0, # 单根立柱横向厚度 (X方向)
    upright_depth_bottom:   176.0, # 立柱底部前后宽度 (Y方向)
    upright_depth_top:      146.0, # 立柱顶部前后宽度 (Y方向)
    upright_base_y_ratio:    0.34, # 立柱底部中心Y坐标占总长的比例（正值靠近机头）
    upright_lean_offset:    500.0, # 立柱底部到顶部的倾斜水平偏移（正值还原参考图造型，负值反向倾斜）

    # --- 两侧扶手 ---
    handrail_height:       1095.0, # 水平扶手顶面高度 (Z轴)
    handrail_rear_extend:   425.0, # 扶手从立柱顶向后（跑者侧）水平延伸长度
    handrail_front_sweep:   230.0, # 扶手向前过渡至控制台的弧段水平投影长度
    handrail_thickness:      96.0, # 扶手侧面竖向厚度
    crossbar_diameter:       40.0, # 前部心率握把横杆直径

    # --- 顶部控制台与显示屏 ---
    console_top_y_ratio:     0.36, # 控制台最高点Y坐标占总长的比例
    screen_width:           540.0, # 显示屏画面宽度（约 21.5 寸商用触控屏）
    screen_height:          336.0, # 显示屏画面斜向高度
    screen_bezel:            24.0, # 显示屏外框单边宽度

    # --- 底部滚轮与脚垫 ---
    front_wheel_diameter:    84.0, # 前部移动滚轮直径（底部精确贴地 Z=0）
    front_wheel_width:       36.0, # 前部移动滚轮宽度
    rear_roller_diameter:    64.0, # 后部跑带驱动尾轴滚筒直径
    foot_pad_diameter:       54.0, # 底部橡胶调节脚垫直径

    # --- 材质颜色（RGB 0~255）---
    color_matte_black:      [32, 33, 36],     # 整体哑光黑
    color_dark_gray:        [78, 82, 88],     # 边条 / 立柱局部深灰
    color_accent_gray:      [126, 130, 138],  # 扶手侧标牌 / 电机罩徽标浅深灰
    color_belt_black:       [14, 14, 16],     # 跑带纯黑
    color_rubber_black:     [22, 23, 25],     # 滚轮与橡胶脚垫黑
    color_screen_dark:      [14, 18, 24],     # 显示屏深色底面
    color_screen_glass:     [96, 118, 146],   # 显示屏亮面玻璃反光色调
    screen_glass_alpha:     0.14,             # 显示屏亮面玻璃透明度 (0~1)

    # --- 模型精度与行为 ---
    curve_segments:          14,              # 圆弧及滚轮分段数（建议 12~24）
    set_model_units_mm:    true,              # 自动将当前模型显示单位设为毫米
    component_name: "商用跑步机"               # 自动打成的组件名称
  }.freeze

  # ===========================================================================
  # 几何与材质辅助模块
  # ===========================================================================
  module GeometryHelper
    EPS_MM = 0.05 unless const_defined?(:EPS_MM, false)

    def pt(x_mm, y_mm, z_mm)
      Geom::Point3d.new(x_mm.to_f.mm, y_mm.to_f.mm, z_mm.to_f.mm)
    end

    def vec(x_mm, y_mm, z_mm)
      Geom::Vector3d.new(x_mm.to_f.mm, y_mm.to_f.mm, z_mm.to_f.mm)
    end

    def clamp(val, min_v, max_v)
      return min_v if val < min_v
      return max_v if val > max_v
      val
    end

    # 三次贝塞尔曲线求点
    def cubic_bezier(p0, p1, p2, p3, t)
      u = 1.0 - t
      tt = t * t
      uu = u * u
      uuu = uu * u
      ttt = tt * t
      [
        uuu * p0[0] + 3.0 * uu * t * p1[0] + 3.0 * u * tt * p2[0] + ttt * p3[0],
        uuu * p0[1] + 3.0 * uu * t * p1[1] + 3.0 * u * tt * p2[1] + ttt * p3[1]
      ]
    end

    # 三次贝塞尔曲线切向量（单位化）
    def cubic_bezier_tangent(p0, p1, p2, p3, t)
      u = 1.0 - t
      dx = 3.0 * u * u * (p1[0] - p0[0]) +
           6.0 * u * t * (p2[0] - p1[0]) +
           3.0 * t * t * (p3[0] - p2[0])
      dy = 3.0 * u * u * (p1[1] - p0[1]) +
           6.0 * u * t * (p2[1] - p1[1]) +
           3.0 * t * t * (p3[1] - p2[1])
      len = Math.sqrt(dx * dx + dy * dy)
      return [1.0, 0.0] if len < 1e-9
      [dx / len, dy / len]
    end

    # 去除连续重合顶点，避免 SketchUp 短边报错
    def clean_loop(points)
      cleaned = []
      eps = EPS_MM.mm
      points.each do |p|
        if cleaned.empty? || cleaned.last.distance(p) > eps
          cleaned << p
        end
      end
      if cleaned.length > 1 && cleaned.first.distance(cleaned.last) <= eps
        cleaned.pop
      end
      cleaned
    end

    # 计算多边形纽厄尔法线（返回 [nx, ny, nz]）
    def polygon_normal_vec(points)
      nx = 0.0
      ny = 0.0
      nz = 0.0
      n = points.length
      n.times do |i|
        curr = points[i]
        nxt = points[(i + 1) % n]
        nx += (curr.y - nxt.y) * (curr.z + nxt.z)
        ny += (curr.z - nxt.z) * (curr.x + nxt.x)
        nz += (curr.x - nxt.x) * (curr.y + nxt.y)
      end
      v = Geom::Vector3d.new(nx, ny, nz)
      v.length > 1e-9 ? v.normalize : Geom::Vector3d.new(0, 0, 1)
    end

    # 计算顶点重心
    def centroid(points)
      sx = 0.0
      sy = 0.0
      sz = 0.0
      n = points.length.to_f
      points.each do |p|
        sx += p.x
        sy += p.y
        sz += p.z
      end
      Geom::Point3d.new(sx / n, sy / n, sz / n)
    end

    # 安全添加带材质的平面，并按期望法向翻转朝外
    def add_oriented_face(entities, points, expected_normal, material)
      pts = clean_loop(points)
      return nil if pts.length < 3
      face = entities.add_face(pts)
      return nil unless face
      if expected_normal && expected_normal.length > 1e-9
        face.reverse! if face.normal.dot(expected_normal) < 0.0
      end
      assign_face_material(face, material)
      face
    rescue StandardError
      nil
    end

    def assign_face_material(face, material)
      return unless face && material
      face.material = material
      face.back_material = material
    end

    # 创建轴对齐长方体（单位 mm）
    def add_box(entities, x0, y0, z0, x1, y1, z1, material)
      xa, xb = [x0, x1].minmax
      ya, yb = [y0, y1].minmax
      za, zb = [z0, z1].minmax
      dz = zb - za
      return nil if (xb - xa) < EPS_MM || (yb - ya) < EPS_MM || dz < EPS_MM

      pts = [
        pt(xa, ya, za),
        pt(xb, ya, za),
        pt(xb, yb, za),
        pt(xa, yb, za)
      ]
      face = entities.add_face(pts)
      return nil unless face
      # Z=0 平面上 SketchUp 会强制法向朝下，统一翻转为 +Z 后正向拉伸
      face.reverse! if face.normal.z < 0.0
      assign_face_material(face, material)
      face.pushpull(dz.mm)
      paint_entities_faces(entities, material)
      face
    end

    # 沿任意轴向拉伸 2D 轮廓（保证法向朝外）
    # profile_pts: Point3d 数组（位于平面上），extrude_vec: Vector3d
    def add_extruded_profile(entities, profile_pts, extrude_vec, material)
      pts = clean_loop(profile_pts)
      return nil if pts.length < 3
      dist = extrude_vec.length
      return nil if dist < EPS_MM.mm

      before_faces = entities.grep(Sketchup::Face)
      face = entities.add_face(pts)
      return nil unless face
      dir = extrude_vec.normalize
      face.reverse! if face.normal.dot(dir) < 0.0
      face.pushpull(dist)
      new_faces = entities.grep(Sketchup::Face) - before_faces
      new_faces.each { |f| assign_face_material(f, material) }
      face
    end

    # 通用放样实体：沿多个相同顶点数的截面环生成闭合实心体
    # rings: Array<Array<Point3d>>，每个环顶点数相同且呈凸/星形排布
    def add_loft_solid(entities, rings, material,
                       cap_start: true, cap_end: true,
                       smooth_u: true, smooth_v: false,
                       face_material_block: nil)
      return if rings.length < 2
      n_pts = rings.first.length
      return if n_pts < 3

      # 统一截面的绕向：使第一截面的法向指向实体外侧（与放样前进方向相反）
      c0 = centroid(rings[0])
      c1 = centroid(rings[1])
      loft_dir = c0.vector_to(c1)
      n0 = polygon_normal_vec(rings[0])
      ordered_rings = if loft_dir.length > 1e-9 && n0.dot(loft_dir) > 0.0
                        rings.map(&:reverse)
                      else
                        rings
                      end

      side_u_edges = []
      side_v_edges = []
      diag_edges = []

      (ordered_rings.length - 1).times do |ri|
        r0 = ordered_rings[ri]
        r1 = ordered_rings[ri + 1]
        rc0 = centroid(r0)
        rc1 = centroid(r1)
        sec_center = Geom::Point3d.new(
          (rc0.x + rc1.x) * 0.5,
          (rc0.y + rc1.y) * 0.5,
          (rc0.z + rc1.z) * 0.5
        )

        n_pts.times do |i|
          j = (i + 1) % n_pts
          p00 = r0[i]
          p01 = r0[j]
          p11 = r1[j]
          p10 = r1[i]

          # 跳过退化边
          next if p00.distance(p01) < EPS_MM.mm && p10.distance(p11) < EPS_MM.mm

          face_mat = face_material_block ? face_material_block.call(ri, i) : material
          face_mat ||= material

          # 检测四点是否共面；共面直接建四边形，否则拆为两个三角形避免 SketchUp 拒面
          mid = Geom::Point3d.new(
            (p00.x + p01.x + p11.x + p10.x) * 0.25,
            (p00.y + p01.y + p11.y + p10.y) * 0.25,
            (p00.z + p01.z + p11.z + p10.z) * 0.25
          )
          out_hint = sec_center.vector_to(mid)

          if coplanar_quad?(p00, p01, p11, p10)
            f = add_oriented_face(entities, [p00, p10, p11, p01], out_hint, face_mat)
            if f
              collect_loft_edges(f, p00, p01, p10, p11, side_u_edges, side_v_edges)
            end
          else
            f1 = add_oriented_face(entities, [p00, p10, p11], out_hint, face_mat)
            f2 = add_oriented_face(entities, [p00, p11, p01], out_hint, face_mat)
            if f1
              collect_loft_edges(f1, p00, p01, p10, p11, side_u_edges, side_v_edges)
              e_diag = find_edge(f1, p00, p11)
              diag_edges << e_diag if e_diag
            end
            if f2
              collect_loft_edges(f2, p00, p01, p10, p11, side_u_edges, side_v_edges)
            end
          end
        end
      end

      # 端盖封口
      if cap_start
        d_start = centroid(ordered_rings[1]).vector_to(centroid(ordered_rings[0]))
        add_oriented_face(entities, ordered_rings.first, d_start, material)
      end
      if cap_end
        d_end = centroid(ordered_rings[-2]).vector_to(centroid(ordered_rings[-1]))
        add_oriented_face(entities, ordered_rings.last.reverse, d_end, material)
      end

      # 柔滑内部对角线与指定方向边线
      diag_edges.uniq.each do |e|
        next unless e && e.valid?
        e.soft = true
        e.smooth = true
      end
      if smooth_u
        side_u_edges.uniq.each do |e|
          next unless e && e.valid?
          next unless e.faces.length == 2
          # 仅对两个相邻面夹角平滑的边线柔滑（保留锐利折线）
          ang = e.faces[0].normal.angle_between(e.faces[1].normal)
          if ang < 55.degrees
            e.soft = true
            e.smooth = true
          end
        end
      end
      if smooth_v
        side_v_edges.uniq.each do |e|
          next unless e && e.valid?
          next unless e.faces.length == 2
          ang = e.faces[0].normal.angle_between(e.faces[1].normal)
          if ang < 55.degrees
            e.soft = true
            e.smooth = true
          end
        end
      end
    end

    # 生成沿 X 轴的圆柱（如滚轮、滚轴、横杆）
    def add_cylinder_x(entities, x0, x1, cy, cz, radius, segments, material)
      xa, xb = [x0, x1].minmax
      ring0 = []
      ring1 = []
      segments.times do |i|
        theta = (2.0 * Math::PI * i) / segments
        y = cy + radius * Math.cos(theta)
        z = cz + radius * Math.sin(theta)
        ring0 << pt(xa, y, z)
        ring1 << pt(xb, y, z)
      end
      add_loft_solid(entities, [ring0, ring1], material,
                     cap_start: true, cap_end: true,
                     smooth_u: false, smooth_v: true)
    end

    # 生成沿 Z 轴的竖直圆柱（如脚垫、支腿）
    def add_cylinder_z(entities, cx, cy, z0, z1, radius_bot, radius_top, segments, material)
      za, zb = [z0, z1].minmax
      ring0 = []
      ring1 = []
      segments.times do |i|
        theta = (2.0 * Math::PI * i) / segments
        c = Math.cos(theta)
        s = Math.sin(theta)
        ring0 << pt(cx + radius_bot * c, cy + radius_bot * s, za)
        ring1 << pt(cx + radius_top * c, cy + radius_top * s, zb)
      end
      add_loft_solid(entities, [ring0, ring1], material,
                     cap_start: true, cap_end: true,
                     smooth_u: false, smooth_v: true)
    end

    # 生成 2D 圆角/倒角矩形截面顶点（中心在 (0,0)，宽 w，高 h，倒角 r）
    # 返回固定 8 个顶点（便于跨截面放样对齐）
    def chamfer_rect_2d(w, h, r)
      hw = w * 0.5
      hh = h * 0.5
      cr = clamp(r, 1.0, [hw * 0.45, hh * 0.45].min)
      [
        [-hw + cr, -hh],
        [ hw - cr, -hh],
        [ hw,      -hh + cr],
        [ hw,       hh - cr],
        [ hw - cr,  hh],
        [-hw + cr,  hh],
        [-hw,       hh - cr],
        [-hw,      -hh + cr]
      ]
    end

    # 给实体集合中尚未赋材质的面统一赋材质
    def paint_entities_faces(entities, material)
      return unless material
      entities.grep(Sketchup::Face).each do |f|
        assign_face_material(f, material) if f.material.nil?
      end
    end

    private

    def coplanar_quad?(p0, p1, p2, p3)
      v1 = p0.vector_to(p1)
      v2 = p0.vector_to(p2)
      n = v1.cross(v2)
      return true if n.length < 1e-9
      n.normalize!
      dist = p0.vector_to(p3).dot(n).abs
      dist < 0.02.mm
    end

    def find_edge(face, pa, pb)
      eps = EPS_MM.mm
      face.edges.find do |e|
        ep0 = e.start.position
        ep1 = e.end.position
        (ep0.distance(pa) < eps && ep1.distance(pb) < eps) ||
          (ep0.distance(pb) < eps && ep1.distance(pa) < eps)
      end
    end

    def collect_loft_edges(face, p00, p01, p10, p11, u_list, v_list)
      e_u0 = find_edge(face, p00, p01)
      e_u1 = find_edge(face, p10, p11)
      e_v0 = find_edge(face, p00, p10)
      e_v1 = find_edge(face, p01, p11)
      u_list << e_u0 if e_u0
      u_list << e_u1 if e_u1
      v_list << e_v0 if e_v0
      v_list << e_v1 if e_v1
    end
  end

  # ===========================================================================
  # 跑步机主体生成器
  # ===========================================================================
  class Builder
    include GeometryHelper

    def initialize(model, params = PARAMS)
      @model = model
      @p = PARAMS.merge(params)
      @mats = {}
      compute_derived_metrics
    end

    def build
      configure_model_units if @p[:set_model_units_mm]
      setup_materials

      definition = @model.definitions.add(@p[:component_name])
      definition.description = "商用跑步机参数化模型 (#{@p[:total_length].round}x#{@p[:total_width].round}x#{@p[:total_height].round}mm)"
      root_entities = definition.entities

      # 按结构要求分为 5 个命名群组
      build_deck_base(root_entities)
      build_uprights(root_entities)
      build_handrails(root_entities)
      build_console(root_entities)
      build_bottom_rollers(root_entities)

      # 在模型原点放置组件实例（原点位于跑台中心正下方地面）
      instance = @model.active_entities.add_instance(definition, Geom::Transformation.new)
      instance.name = @p[:component_name]
      instance
    end

    private

    # 预计算各部件联动尺寸，确保修改任意外部参数时各部件严丝合缝
    def compute_derived_metrics
      @len       = @p[:total_length].to_f
      @wid       = @p[:total_width].to_f
      @hei       = @p[:total_height].to_f
      @half_l    = @len * 0.5
      @half_w    = @wid * 0.5

      @deck_z0   = @p[:deck_ground_clearance].to_f
      @deck_z1   = @p[:deck_height].to_f
      @deck_hw   = @half_w - @p[:deck_side_inset].to_f
      @belt_hw   = clamp(@p[:belt_width].to_f * 0.5, 180.0, @deck_hw - 70.0)
      @belt_z    = @deck_z1 - @p[:belt_recess].to_f

      @hood_y0   = @half_l - @p[:motor_hood_length].to_f
      @hood_ztop = @deck_z1 + @p[:motor_hood_rise].to_f
      @rear_cap_y = -@half_l + @p[:rear_cap_length].to_f

      # 立柱关键定位
      @up_w      = @p[:upright_width].to_f
      @up_outer_x = @half_w
      @up_inner_x = @half_w - @up_w
      @up_mid_x  = @half_w - @up_w * 0.5
      @up_dbot   = @p[:upright_depth_bottom].to_f
      @up_dtop   = @p[:upright_depth_top].to_f
      @up_y_bot  = clamp(@len * @p[:upright_base_y_ratio].to_f, @hood_y0 + 60.0, @half_l - @up_dbot * 0.6 - 40.0)
      @up_y_top  = @up_y_bot - @p[:upright_lean_offset].to_f

      # 扶手与控制台连接曲线参数
      @hr_z_top  = clamp(@p[:handrail_height].to_f, @deck_z1 + 500.0, @hei - 280.0)
      @hr_thick  = @p[:handrail_thickness].to_f
      @hr_z_mid  = @hr_z_top - @hr_thick * 0.5
      @hr_y_rear = clamp(@up_y_top - @p[:handrail_rear_extend].to_f, -@half_l + 300.0, @up_y_top - 120.0)
      @hr_y_turn = @up_y_top + 40.0
      @hr_y_join = @up_y_top + @p[:handrail_front_sweep].to_f
      @hr_z_join = @hr_z_top + 78.0

      # 控制台顶部高点（精确对齐 total_height）
      @con_y_top = clamp(@len * @p[:console_top_y_ratio].to_f, @hr_y_join + 160.0, @half_l - 130.0)
      @con_z_top = @hei

      # 侧翼从扶手衔接点到控制台顶部的公共三次贝塞尔曲线（扶手与控制台严格共面无缝衔接）
      @wing_p0 = [@hr_y_turn, @hr_z_top]
      @wing_p1 = [@hr_y_turn + (@con_y_top - @hr_y_turn) * 0.45, @hr_z_top + 10.0]
      @wing_p2 = [@con_y_top - (@con_y_top - @hr_y_turn) * 0.16, @con_z_top - (@con_z_top - @hr_z_top) * 0.42]
      @wing_p3 = [@con_y_top, @con_z_top]
      @wing_split_t = 0.42 # t<=0.42 归属两侧扶手，t>=0.42 归属顶部控制台

      @seg = [@p[:curve_segments].to_i, 8].max
    end

    def configure_model_units
      opts = @model.options["UnitsOptions"]
      return unless opts
      opts["LengthFormat"] = Length::Decimal if defined?(Length::Decimal)
      opts["LengthUnit"]   = Length::Millimeter if defined?(Length::Millimeter)
    end

    def setup_materials
      @mats[:matte_black]  = get_or_create_material("Treadmill_MatteBlack",  @p[:color_matte_black])
      @mats[:dark_gray]    = get_or_create_material("Treadmill_DarkGray",    @p[:color_dark_gray])
      @mats[:accent_gray]  = get_or_create_material("Treadmill_AccentGray",  @p[:color_accent_gray])
      @mats[:belt_black]   = get_or_create_material("Treadmill_BeltBlack",   @p[:color_belt_black])
      @mats[:rubber_black] = get_or_create_material("Treadmill_RubberBlack", @p[:color_rubber_black])
      @mats[:screen_dark]  = get_or_create_material("Treadmill_ScreenDark",  @p[:color_screen_dark])
      @mats[:screen_glass] = get_or_create_material("Treadmill_ScreenGlass", @p[:color_screen_glass], @p[:screen_glass_alpha])
      @mats[:screen_shine] = get_or_create_material("Treadmill_ScreenShine", [220, 232, 246], 0.09)
    end

    def get_or_create_material(name, rgb, alpha = 1.0)
      mat = @model.materials[name] || @model.materials.add(name)
      mat.color = Sketchup::Color.new(rgb[0], rgb[1], rgb[2])
      mat.alpha = alpha.to_f if alpha < 1.0
      mat
    end

    # =========================================================================
    # 1. 跑台底座（含底座主体、跑带面、两侧边条、前端电机罩）
    # =========================================================================
    def build_deck_base(parent_entities)
      group = parent_entities.add_group
      group.name = "跑台底座"
      ents = group.entities

      # 1.1 底座主体（哑光黑厚重侧裙与底盘框架）
      build_deck_chassis(ents)

      # 1.2 跑带面（纯黑宽幅商用跑带，后部顺滑包绕尾轴）
      build_running_belt(ents)

      # 1.3 两侧边条（局部深灰防滑边条 + 后部弧形深灰端盖 + 立柱底部深灰固定座）
      build_side_rails_and_trims(ents)

      # 1.4 前端电机罩（哑光黑圆润流线型机头罩 + 顶部徽标装饰片）
      build_motor_hood(ents)

      group
    end

    def build_deck_chassis(parent_ents)
      g = parent_ents.add_group
      g.name = "底座主体"
      ents = g.entities

      # 跑台主体长度从后端盖内侧到电机罩起始线
      y_back = @rear_cap_y
      y_front = @hood_y0 + 18.0
      # 侧面哑光黑裙边截面（含底部圆润倒角，跑带下方为实心承重底板）
      z_bot = @deck_z0
      z_ch  = z_bot + 16.0
      z_mid = @deck_z1 - 24.0
      z_top_under_belt = @belt_z - 3.0
      x_out = @deck_hw
      x_in  = @belt_hw + 6.0

      # 中央承重跑板底座（跑带正下方）
      add_box(ents, -x_in, -@half_l + 55.0, z_bot + 12.0, x_in, @hood_y0 + 30.0, z_top_under_belt, @mats[:matte_black])

      # 左右两侧厚重哑光黑侧裙（带下沿倒角）
      [-1.0, 1.0].each do |side|
        x_outer = side * x_out
        x_inner = side * x_in
        x_bevel = side * (x_out - 14.0)

        profile = [
          pt(x_inner, y_back, z_bot + 10.0),
          pt(x_bevel, y_back, z_bot),
          pt(x_outer, y_back, z_ch),
          pt(x_outer, y_back, z_mid),
          pt(x_inner, y_back, z_mid)
        ]
        add_extruded_profile(ents, profile, vec(0.0, y_front - y_back, 0.0), @mats[:matte_black])
      end
    end

    def build_running_belt(parent_ents)
      g = parent_ents.add_group
      g.name = "跑带面"
      ents = g.entities

      # 跑带在 Y 轴从后部滚筒外弧 (-half_l + 6) 一直延伸入电机罩内 (hood_y0 + 14)
      y_front = @hood_y0 + 14.0
      r_tail = (@p[:rear_roller_diameter].to_f * 0.5) + 4.0
      cy_tail = -@half_l + r_tail + 4.0
      cz_tail = @belt_z - r_tail
      thick = 6.0

      # 构造跑带纵向截面（YZ 平面）并沿 X 轴宽幅拉伸
      # 上表面 + 后部绕过尾轴的半圆包覆 + 下回程短边，形成闭合纯黑跑带
      profile = []
      profile << pt(-@belt_hw, y_front, @belt_z)
      profile << pt(-@belt_hw, cy_tail, @belt_z)

      arc_steps = 8
      (1..arc_steps).each do |i|
        ang = Math::PI * 0.5 + Math::PI * (i.to_f / arc_steps)
        py = cy_tail + r_tail * Math.cos(ang)
        pz = cz_tail + r_tail * Math.sin(ang)
        profile << pt(-@belt_hw, py, pz)
      end

      profile << pt(-@belt_hw, y_front, cz_tail - r_tail)
      profile << pt(-@belt_hw, y_front, cz_tail - r_tail + thick)
      profile << pt(-@belt_hw, cy_tail, cz_tail - r_tail + thick)

      (arc_steps - 1).downto(1) do |i|
        ang = Math::PI * 0.5 + Math::PI * (i.to_f / arc_steps)
        py = cy_tail + (r_tail - thick) * Math.cos(ang)
        pz = cz_tail + (r_tail - thick) * Math.sin(ang)
        profile << pt(-@belt_hw, py, pz)
      end

      profile << pt(-@belt_hw, cy_tail, @belt_z - thick)
      profile << pt(-@belt_hw, y_front, @belt_z - thick)

      add_extruded_profile(ents, profile, vec(@belt_hw * 2.0, 0.0, 0.0), @mats[:belt_black])
    end

    def build_side_rails_and_trims(parent_ents)
      g = parent_ents.add_group
      g.name = "两侧边条"
      ents = g.entities

      y_back  = @rear_cap_y
      y_front = @hood_y0 + 22.0
      z_bot   = @deck_z1 - 24.0
      z_top   = @deck_z1
      x_out   = @deck_hw
      x_in    = @belt_hw + 8.0

      [-1.0, 1.0].each do |side|
        # 1) 跑道两侧防滑深灰边条（顶面微倒角，与哑光黑侧裙形成高级双色分层）
        rail_profile = [
          pt(side * x_in,         y_back, z_bot),
          pt(side * x_out,        y_back, z_bot),
          pt(side * x_out,        y_back, z_top - 6.0),
          pt(side * (x_out - 8.0), y_back, z_top),
          pt(side * (x_in + 4.0), y_back, z_top),
          pt(side * x_in,         y_back, z_top - 4.0)
        ]
        add_extruded_profile(ents, rail_profile, vec(0.0, y_front - y_back, 0.0), @mats[:dark_gray])

        # 2) 后部弧形深灰包角端盖（参考图最左侧的标志性深灰弧面端盖）
        # 沿 Y 轴在 [-half_l, rear_cap_y] 之间放样出圆润包角
        cap_rings = []
        steps = 6
        (0..steps).each do |i|
          t = i.to_f / steps
          y = @rear_cap_y - t * @p[:rear_cap_length].to_f
          # 越靠近最后端，上下高度略微收弧，前端完美贴合跑台侧面
          drop_top = (t * t) * 26.0
          lift_bot = (t * t) * 24.0
          inset_out = (t * t) * 10.0

          z0 = @deck_z0 + lift_bot
          z1 = @deck_z1 - drop_top
          xo = side * (x_out - inset_out)
          xi = side * x_in
          xm_o = side * (x_out - inset_out - 8.0)

          ring = [
            pt(xi,   y, z0 + 8.0),
            pt(xm_o, y, z0),
            pt(xo,   y, z0 + 14.0),
            pt(xo,   y, z1 - 10.0),
            pt(xm_o, y, z1),
            pt(xi,   y, z1 - 2.0)
          ]
          cap_rings << ring
        end
        add_loft_solid(ents, cap_rings, @mats[:dark_gray],
                       cap_start: true, cap_end: true,
                       smooth_u: true, smooth_v: false)

        # 3) 立柱底部深灰护板底座（参考图前部立柱与跑台交界处的深灰台阶底座）
        col_y0 = @up_y_bot - @up_dbot * 0.68
        col_y1 = @up_y_bot + @up_dbot * 0.62
        col_x_in  = side * (@deck_hw - 30.0)
        col_x_out = side * (@half_w - 2.0)
        add_box(ents, col_x_in, col_y0, @deck_z0 - 12.0, col_x_out, col_y1, @deck_z0 + 30.0, @mats[:dark_gray])
      end
    end

    def build_motor_hood(parent_ents)
      g = parent_ents.add_group
      g.name = "前端电机罩"
      ents = g.entities

      # 沿 Y 轴从 @hood_y0 到 @half_l 放样圆润流线型商用机头罩
      stations = [
        # [y_t (0..1), z_bot_offset, z_top, x_inset]
        [0.00,  0.0, @deck_z1,            0.0],
        [0.14,  0.0, @hood_ztop - 10.0,   0.0],
        [0.36,  0.0, @hood_ztop,          0.0],
        [0.66,  2.0, @hood_ztop - 4.0,    2.0],
        [0.84,  8.0, @hood_ztop - 22.0,  10.0],
        [0.94, 18.0, @hood_ztop - 58.0,  26.0],
        [1.00, 38.0, @deck_z0 + 82.0,    56.0]
      ]

      hood_len = @half_l - @hood_y0
      rings = stations.map do |yt, zb_off, zt, x_ins|
        y = @hood_y0 + yt * hood_len
        zb = @deck_z0 + zb_off
        hw = @deck_hw - x_ins
        ch_b = 18.0
        ch_t = 28.0
        [
          pt(-hw + ch_b, y, zb),
          pt( hw - ch_b, y, zb),
          pt( hw,        y, zb + ch_b),
          pt( hw,        y, zt - ch_t),
          pt( hw - ch_t, y, zt),
          pt(-hw + ch_t, y, zt),
          pt(-hw,        y, zt - ch_t),
          pt(-hw,        y, zb + ch_b)
        ]
      end

      add_loft_solid(ents, rings, @mats[:matte_black],
                     cap_start: true, cap_end: true,
                     smooth_u: true, smooth_v: false)

      # 机头顶面装饰徽标牌（参考图电机罩顶部的圆角亮灰标牌）
      badge_w = clamp(@deck_hw * 0.25, 70.0, 120.0)
      badge_l = 44.0
      badge_y = @hood_y0 + hood_len * 0.42
      badge_z0 = @hood_ztop - 2.0
      badge_z1 = @hood_ztop + 3.0
      b_pts_2d = chamfer_rect_2d(badge_w, badge_l, 14.0)
      b_profile = b_pts_2d.map { |bx, by| pt(bx, badge_y + by, badge_z0) }
      add_extruded_profile(ents, b_profile, vec(0.0, 0.0, badge_z1 - badge_z0), @mats[:accent_gray])
    end

    # =========================================================================
    # 2. 两根前倾立柱（左、右成组，整体哑光黑 + 外侧深灰饰面）
    # =========================================================================
    def build_uprights(parent_entities)
      group = parent_entities.add_group
      group.name = "前倾立柱"
      ents = group.entities

      build_single_upright(ents, -1.0, "左侧立柱")
      build_single_upright(ents,  1.0, "右侧立柱")

      group
    end

    def build_single_upright(parent_ents, side, name)
      g = parent_ents.add_group
      g.name = name
      ents = g.entities

      # 立柱从底座内部 Z=@deck_z0+10 一直插入扶手底部 Z=@hr_z_top-26（无缝咬合）
      z_bot = @deck_z0 + 10.0
      z_top = @hr_z_top - 26.0
      x_mid = side * @up_mid_x

      # 沿高度方向分 4 层截面，底部略宽、顶部微收，还原商用跑步机肌肉感
      levels = [
        [0.00, @up_dbot,            @up_w],
        [0.12, @up_dbot * 0.96,     @up_w],
        [0.88, @up_dtop * 1.03,     @up_w],
        [1.00, @up_dtop,            @up_w]
      ]

      rings = levels.map do |t, depth_y, width_x|
        z = z_bot + t * (z_top - z_bot)
        yc = @up_y_bot + t * (@up_y_top - @up_y_bot)
        pts_2d = chamfer_rect_2d(width_x, depth_y, 12.0)
        pts_2d.map { |dx, dy| pt(x_mid + dx, yc + dy, z) }
      end

      # 外侧面（索引对应外侧直边）采用局部深灰材质，其余面为哑光黑
      # chamfer_rect_2d 中：右侧直边是索引 2->3（side > 0 为外侧），左侧直边是索引 6->7（side < 0 为外侧）
      outer_face_idx = side > 0 ? 2 : 6
      mat_picker = proc do |_ring_idx, edge_idx|
        edge_idx == outer_face_idx ? @mats[:dark_gray] : @mats[:matte_black]
      end

      add_loft_solid(ents, rings, @mats[:matte_black],
                     cap_start: true, cap_end: true,
                     smooth_u: false, smooth_v: false,
                     face_material_block: mat_picker)

      # 立柱外侧独立微凸深灰装饰条（增强局部深灰层次与边缘光影）
      strip_d_bot = @up_dbot - 42.0
      strip_d_top = @up_dtop - 38.0
      x_s0 = side * (@half_w - 2.5)
      x_s1 = side * @half_w
      z_s0 = z_bot + 70.0
      z_s1 = z_top - 45.0
      t0 = (z_s0 - z_bot) / (z_top - z_bot)
      t1 = (z_s1 - z_bot) / (z_top - z_bot)
      y_s0 = @up_y_bot + t0 * (@up_y_top - @up_y_bot)
      y_s1 = @up_y_bot + t1 * (@up_y_top - @up_y_bot)

      xa, xb = [x_s0, x_s1].minmax
      r_bot = [
        pt(xa, y_s0 - strip_d_bot * 0.5, z_s0),
        pt(xb, y_s0 - strip_d_bot * 0.5, z_s0),
        pt(xb, y_s0 + strip_d_bot * 0.5, z_s0),
        pt(xa, y_s0 + strip_d_bot * 0.5, z_s0)
      ]
      r_top = [
        pt(xa, y_s1 - strip_d_top * 0.5, z_s1),
        pt(xb, y_s1 - strip_d_top * 0.5, z_s1),
        pt(xb, y_s1 + strip_d_top * 0.5, z_s1),
        pt(xa, y_s1 + strip_d_top * 0.5, z_s1)
      ]
      add_loft_solid(ents, [r_bot, r_top], @mats[:dark_gray],
                     cap_start: true, cap_end: true,
                     smooth_u: false, smooth_v: false)
    end

    # =========================================================================
    # 3. 两侧扶手（左扶手、右扶手、前部心率握把）
    # =========================================================================
    def build_handrails(parent_entities)
      group = parent_entities.add_group
      group.name = "两侧扶手"
      ents = group.entities

      build_single_handrail(ents, -1.0, "左侧扶手")
      build_single_handrail(ents,  1.0, "右侧扶手")
      build_front_crossbar(ents)

      group
    end

    # 共享辅助：根据侧翼曲线参数生成横截面环（使扶手与控制台完美无缝衔接）
    def side_arm_ring(side, y_top, z_top, tangent_y, tangent_z, thick_n, width_x, outer_x_abs)
      # 法向朝向臂体内部（向下偏后）：(ny, nz) = (tangent_z, -tangent_y)
      ny =  tangent_z
      nz = -tangent_y
      # 确保法向朝向下方（nz < 0）
      if nz > 0.0
        ny = -ny
        nz = -nz
      end

      cx = side * (outer_x_abs - width_x * 0.5)
      # 截面在 (X, N) 平面上：u = dx, v = 沿内法向深度 (0..thick_n)
      pts_2d = chamfer_rect_2d(width_x, thick_n, 16.0)
      pts_2d.map do |dx, dv|
        depth = dv + thick_n * 0.5 # 映射 [-thick/2, +thick/2] -> [0, thick]
        px = cx + dx
        py = y_top + ny * depth
        pz = z_top + nz * depth
        pt(px, py, pz)
      end
    end

    def build_single_handrail(parent_ents, side, name)
      g = parent_ents.add_group
      g.name = name
      ents = g.entities

      rings = []

      # 1) 后部微收端头（圆润收尾）
      rings << side_arm_ring(side, @hr_y_rear, @hr_z_top - 10.0, 1.0, 0.0, @hr_thick - 24.0, @up_w - 14.0, @half_w - 6.0)
      rings << side_arm_ring(side, @hr_y_rear + 18.0, @hr_z_top, 1.0, 0.0, @hr_thick, @up_w, @half_w)

      # 2) 水平握持直段（覆盖立柱顶部上方）
      rings << side_arm_ring(side, @up_y_top - 110.0, @hr_z_top, 1.0, 0.0, @hr_thick + 4.0, @up_w, @half_w)
      rings << side_arm_ring(side, @hr_y_turn, @hr_z_top, 1.0, 0.0, @hr_thick + 8.0, @up_w, @half_w)

      # 3) 前部上扬弧段（沿共享贝塞尔曲线从 t=0 到 t=@wing_split_t）
      arc_steps = 5
      (1..arc_steps).each do |i|
        t = @wing_split_t * (i.to_f / arc_steps)
        py, pz = cubic_bezier(@wing_p0, @wing_p1, @wing_p2, @wing_p3, t)
        ty, tz = cubic_bezier_tangent(@wing_p0, @wing_p1, @wing_p2, @wing_p3, t)
        thick = @hr_thick + 8.0 - t * 14.0
        rings << side_arm_ring(side, py, pz, ty, tz, thick, @up_w, @half_w)
      end

      add_loft_solid(ents, rings, @mats[:matte_black],
                     cap_start: true, cap_end: true,
                     smooth_u: true, smooth_v: false)

      # 扶手后端外侧矩形浅深灰装饰牌（还原参考图扶手端部的浅灰矩形铭牌）
      badge_y0 = @hr_y_rear + 28.0
      badge_y1 = badge_y0 + 112.0
      badge_z0 = @hr_z_top - @hr_thick * 0.5 - 16.0
      badge_z1 = badge_z0 + 32.0
      x_in_b  = side * (@half_w - 3.5)
      x_out_b = side * @half_w # 保持总宽严格不超 total_width
      add_box(ents, x_in_b, badge_y0, badge_z0, x_out_b, badge_y1, badge_z1, @mats[:accent_gray])
    end

    def build_front_crossbar(parent_ents)
      g = parent_ents.add_group
      g.name = "前部心率握把"
      ents = g.entities

      # 位于两侧扶手之间、略微向跑者弧弯的商用握把横杆
      r_bar = @p[:crossbar_diameter].to_f * 0.5
      z_bar = @hr_z_top - 22.0
      y_side = @up_y_top + 10.0
      y_mid  = @up_y_top - 32.0
      x_span = @up_inner_x + 12.0

      steps = 12
      rings = []
      (0..steps).each do |i|
        u = -1.0 + 2.0 * (i.to_f / steps)
        x = u * x_span
        # 抛物线缓弧
        y = y_mid + (u * u) * (y_side - y_mid)
        # 切向 (dx, dy)
        dy_dx = (2.0 * u * (y_side - y_mid)) / x_span
        t_len = Math.sqrt(1.0 + dy_dx * dy_dx)
        nx = -dy_dx / t_len
        ny =  1.0 / t_len

        ring = []
        @seg.times do |k|
          ang = (2.0 * Math::PI * k) / @seg
          ca = Math.cos(ang)
          sa = Math.sin(ang)
          ring << pt(x + r_bar * ca * nx, y + r_bar * ca * ny, z_bar + r_bar * sa)
        end
        rings << ring
      end

      # 中部左右两段心率金属感应区采用深灰材质
      mat_picker = proc do |ring_idx, _edge_idx|
        if (ring_idx >= 2 && ring_idx <= 4) || (ring_idx >= 7 && ring_idx <= 9)
          @mats[:dark_gray]
        else
          @mats[:matte_black]
        end
      end

      add_loft_solid(ents, rings, @mats[:matte_black],
                     cap_start: true, cap_end: true,
                     smooth_u: true, smooth_v: true,
                     face_material_block: mat_picker)

      # 中央快捷调速/坡度拨杆座（参考图扶手正中微凸的两个快捷拨杆）
      add_box(ents, -78.0, y_mid - 18.0, z_bar - 18.0, 78.0, y_mid + 34.0, z_bar + 20.0, @mats[:matte_black])
      [-32.0, 32.0].each do |lx|
        add_cylinder_z(ents, lx, y_mid + 4.0, z_bar + 18.0, z_bar + 54.0, 9.0, 6.0, 10, @mats[:accent_gray])
        add_cylinder_z(ents, lx, y_mid + 4.0, z_bar + 52.0, z_bar + 62.0, 8.5, 7.0, 10, @mats[:dark_gray])
      end
    end

    # =========================================================================
    # 4. 顶部控制台（含控制台外壳、倾斜显示屏、操控台与置物槽）
    # =========================================================================
    def build_console(parent_entities)
      group = parent_entities.add_group
      group.name = "顶部控制台"
      ents = group.entities

      # 4.1 控制台外壳（左右上扬侧翼 + 流畅饱满的背部弧形壳体）
      build_console_shell(ents)

      # 4.2 操控台与置物槽（显示屏下方的水杯槽与手机置物台）
      build_console_tray(ents)

      # 4.3 倾斜显示屏（深色屏幕 + 略带亮面的透明玻璃层与高光）
      build_tilted_screen(ents)

      group
    end

    def build_console_shell(parent_ents)
      g = parent_ents.add_group
      g.name = "控制台外壳"
      ents = g.entities

      # 1) 左右两条续接扶手的上扬侧翼臂（沿贝塞尔曲线从 @wing_split_t 延伸至 1.0，顶面精确抵达 total_height）
      [-1.0, 1.0].each do |side|
        rings = []
        steps = 8
        (0..steps).each do |i|
          frac = i.to_f / steps
          t = @wing_split_t + frac * (1.0 - @wing_split_t)
          py, pz = cubic_bezier(@wing_p0, @wing_p1, @wing_p2, @wing_p3, t)
          ty, tz = cubic_bezier_tangent(@wing_p0, @wing_p1, @wing_p2, @wing_p3, t)
          thick = @hr_thick + 8.0 - t * 14.0
          # 顶部外侧略微向内收窄，打造优雅的商用雕塑流线
          outer_x = @half_w - (frac * frac) * 24.0
          w_x = @up_w - frac * 14.0
          rings << side_arm_ring(side, py, pz, ty, tz, thick, w_x, outer_x)
        end

        # 顶部末端圆润封顶（确保最高点不超过 @con_z_top）
        py_end, pz_end = cubic_bezier(@wing_p0, @wing_p1, @wing_p2, @wing_p3, 1.0)
        rings << side_arm_ring(side, py_end + 14.0, pz_end - 18.0, 0.4, 0.9, 54.0, @up_w - 26.0, @half_w - 34.0)

        add_loft_solid(ents, rings, @mats[:matte_black],
                       cap_start: true, cap_end: true,
                       smooth_u: true, smooth_v: false)
      end

      # 2) 控制台全宽背部流线型外壳（参考图镜面反射中可见的哑光黑拱形机头背壳）
      # 沿高度从下托底（与置物台底部无缝融合）到顶部横梁放样，形成饱满一体化的控制台主机壳
      tray_z_bot = @hr_z_top - 68.0
      back_stations = [
        # [frac_t, front_y_offset, back_y_depth, half_width_x, z_override_or_offset, is_abs_z]
        [0.00, -18.0, 112.0, @up_inner_x + 26.0, tray_z_bot, true],
        [0.06, -12.0, 126.0, @up_inner_x + 28.0, -76.0,      false],
        [0.24,  10.0, 136.0, @up_inner_x + 24.0, -48.0,      false],
        [0.54,  16.0, 134.0, @up_inner_x + 18.0, -24.0,      false],
        [0.82,  14.0, 112.0, @up_inner_x + 8.0,  -10.0,      false],
        [0.96,   8.0,  76.0, @up_inner_x - 8.0,   -3.0,      false],
        [1.00,  14.0,  46.0, @up_inner_x - 28.0,  -1.0,      false]
      ]

      back_rings = back_stations.map do |frac, fy_off, depth, hwx, z_val, is_abs_z|
        t = @wing_split_t + frac * (1.0 - @wing_split_t)
        py, pz = cubic_bezier(@wing_p0, @wing_p1, @wing_p2, @wing_p3, t)
        z = is_abs_z ? z_val : [pz + z_val, @con_z_top].min
        yf = py + fy_off
        yb = yf + depth
        ch_x = clamp(hwx * 0.09, 14.0, 32.0)
        ch_y = 20.0
        [
          pt(-hwx + ch_x, yf,        z),
          pt( hwx - ch_x, yf,        z),
          pt( hwx,        yf + ch_y, z),
          pt( hwx,        yb - ch_y, z),
          pt( hwx - ch_x, yb,        z),
          pt(-hwx + ch_x, yb,        z),
          pt(-hwx,        yb - ch_y, z),
          pt(-hwx,        yf + ch_y, z)
        ]
      end

      add_loft_solid(ents, back_rings, @mats[:matte_black],
                     cap_start: true, cap_end: true,
                     smooth_u: true, smooth_v: false)
    end

    def build_console_tray(parent_ents)
      g = parent_ents.add_group
      g.name = "操控台与置物槽"
      ents = g.entities

      # 连接左右扶手前段的横向置物平台（位于屏幕下方、心率握把前方）
      y_split, _z_split = cubic_bezier(@wing_p0, @wing_p1, @wing_p2, @wing_p3, @wing_split_t)
      y0 = @up_y_top + 18.0
      y1 = y_split + 56.0
      z_top = @hr_z_top - 12.0
      z_bot = z_top - 58.0
      hw = @up_inner_x + 18.0

      # 平台主体（略微前倾，与背部外壳无缝衔接）
      r0 = [
        pt(-hw, y0, z_bot),
        pt( hw, y0, z_bot),
        pt( hw, y0, z_top - 6.0),
        pt(-hw, y0, z_top - 6.0)
      ]
      r1 = [
        pt(-hw, y1, z_bot + 10.0),
        pt( hw, y1, z_bot + 10.0),
        pt( hw, y1, z_top + 24.0),
        pt(-hw, y1, z_top + 24.0)
      ]
      add_loft_solid(ents, [r0, r1], @mats[:matte_black],
                     cap_start: true, cap_end: true,
                     smooth_u: false, smooth_v: false)

      # 中央浅凹手机/毛巾置物槽（深灰边框装饰）
      tray_hw = clamp(hw * 0.38, 70.0, 155.0)
      add_box(ents, -tray_hw, y0 + 26.0, z_top + 2.0, tray_hw, y1 - 36.0, z_top + 14.0, @mats[:dark_gray])

      # 左右两侧圆形水杯托环
      cup_y = (y0 + y1) * 0.5
      cup_z = z_top + 10.0
      cup_x = clamp(hw * 0.68, tray_hw + 55.0, hw - 52.0)
      [-cup_x, cup_x].each do |cx|
        add_cylinder_z(ents, cx, cup_y, cup_z - 14.0, cup_z + 6.0, 42.0, 44.0, 16, @mats[:dark_gray])
        add_cylinder_z(ents, cx, cup_y, cup_z + 5.0,  cup_z + 8.0, 34.0, 34.0, 16, @mats[:belt_black])
      end
    end

    def build_tilted_screen(parent_ents)
      g = parent_ents.add_group
      g.name = "倾斜显示屏"
      ents = g.entities

      # 计算倾斜显示屏的空间平面：位于控制台前部，面向跑者 (-Y, +Z)
      y_low, z_low = cubic_bezier(@wing_p0, @wing_p1, @wing_p2, @wing_p3, @wing_split_t + 0.04)
      y_high, z_high = cubic_bezier(@wing_p0, @wing_p1, @wing_p2, @wing_p3, 0.96)

      # 显示屏斜向方向向量（由底到顶）
      dy = y_high - y_low
      dz = z_high - z_low
      span_len = Math.sqrt(dy * dy + dz * dz)
      uy = dy / span_len
      uz = dz / span_len

      # 垂直于屏幕指向跑者前方的法向（-Y, +Z）
      ny = -uz
      nz =  uy

      # 根据参数计算屏幕外框尺寸，并自动限制在控制台可用空间内
      bezel = @p[:screen_bezel].to_f
      max_outer_w = (@up_inner_x - 18.0) * 2.0
      outer_w = clamp(@p[:screen_width].to_f + bezel * 2.0, 240.0, max_outer_w)
      inner_w = outer_w - bezel * 2.0

      max_outer_h = span_len - 10.0
      outer_h = clamp(@p[:screen_height].to_f + bezel * 2.0, 180.0, max_outer_h)
      inner_h = outer_h - bezel * 2.0

      # 屏幕中心定位在斜向区间的偏中上部
      mid_s = span_len * 0.52
      cy = y_low + uy * mid_s + ny * 10.0
      cz = z_low + uz * mid_s + nz * 10.0

      # 局部坐标 -> 世界坐标转换辅助（u=X宽, v=沿屏斜向高度, w=沿屏幕前法向凸起）
      scr_pt = lambda do |u, v, w|
        pt(u, cy + uy * v + ny * w, cz + uz * v + nz * w)
      end

      # 1) 显示屏外框与背部安装箱体（哑光黑 + 微倒角外框）
      bezel_depth = 34.0
      back_ring = chamfer_rect_2d(outer_w - 10.0, outer_h - 10.0, 16.0).map { |u, v| scr_pt.call(u, v, -bezel_depth) }
      front_ring = chamfer_rect_2d(outer_w, outer_h, 14.0).map { |u, v| scr_pt.call(u, v, 0.0) }
      add_loft_solid(ents, [back_ring, front_ring], @mats[:matte_black],
                     cap_start: true, cap_end: true,
                     smooth_u: false, smooth_v: false)

      # 屏幕外框深灰金属细装饰边（提升商用质感）
      trim_ring0 = chamfer_rect_2d(outer_w + 3.0, outer_h + 3.0, 15.0).map { |u, v| scr_pt.call(u, v, -7.0) }
      trim_ring1 = chamfer_rect_2d(outer_w + 2.0, outer_h + 2.0, 15.0).map { |u, v| scr_pt.call(u, v, -1.0) }
      add_loft_solid(ents, [trim_ring0, trim_ring1], @mats[:dark_gray],
                     cap_start: false, cap_end: false,
                     smooth_u: false, smooth_v: false)

      # 2) 深色显示屏面板底面（紧贴外框前方 1.0mm）
      hw_i = inner_w * 0.5
      hh_i = inner_h * 0.5
      n_vec = vec(0.0, ny, nz)

      dark_pts = [
        scr_pt.call(-hw_i, -hh_i, 1.0),
        scr_pt.call( hw_i, -hh_i, 1.0),
        scr_pt.call( hw_i,  hh_i, 1.0),
        scr_pt.call(-hw_i,  hh_i, 1.0)
      ]
      add_oriented_face(ents, dark_pts, n_vec, @mats[:screen_dark])

      # 3) 屏幕表面透明亮面玻璃层（位于深色面板前 1.2mm，呈现深色带一点亮面的玻璃质感）
      glass_pts = [
        scr_pt.call(-hw_i, -hh_i, 2.2),
        scr_pt.call( hw_i, -hh_i, 2.2),
        scr_pt.call( hw_i,  hh_i, 2.2),
        scr_pt.call(-hw_i,  hh_i, 2.2)
      ]
      add_oriented_face(ents, glass_pts, n_vec, @mats[:screen_glass])

      # 4) 柔和斜向玻璃高光带（隐藏轮廓边线，在 SketchUp 视口下也能直观看出屏幕亮面反光）
      shine_pts = [
        scr_pt.call(-hw_i * 0.92,  hh_i * 0.92, 2.8),
        scr_pt.call( hw_i * 0.25,  hh_i * 0.92, 2.8),
        scr_pt.call(-hw_i * 0.55, -hh_i * 0.92, 2.8),
        scr_pt.call(-hw_i * 0.92, -hh_i * 0.92, 2.8)
      ]
      shine_face = add_oriented_face(ents, shine_pts, n_vec, @mats[:screen_shine])
      if shine_face
        shine_face.edges.each { |e| e.hidden = true }
      end
    end

    # =========================================================================
    # 5. 底部滚轮（前部移动滚轮、后部尾轴滚筒、底部支撑脚垫）
    # =========================================================================
    def build_bottom_rollers(parent_entities)
      group = parent_entities.add_group
      group.name = "底部滚轮"
      ents = group.entities

      # 5.1 前部左右移动滚轮（轮底精确触地 Z = 0）
      wheel_r = @p[:front_wheel_diameter].to_f * 0.5
      wheel_w = @p[:front_wheel_width].to_f
      wheel_y = @half_l - 165.0
      wheel_x = @deck_hw - 105.0

      [[-1.0, "左前滚轮"], [1.0, "右前滚轮"]].each do |side, name|
        wg = ents.add_group
        wg.name = name
        we = wg.entities
        cx = side * wheel_x
        # 橡胶外轮
        add_cylinder_x(we, cx - wheel_w * 0.5, cx + wheel_w * 0.5, wheel_y, wheel_r, wheel_r, @seg + 4, @mats[:rubber_black])
        # 深灰轮毂与轮轴
        add_cylinder_x(we, cx - wheel_w * 0.5 - 3.0, cx + wheel_w * 0.5 + 3.0, wheel_y, wheel_r, wheel_r * 0.45, 12, @mats[:dark_gray])
        # 轮架支耳连接至底座下方
        bracket_z1 = [@deck_z0 + 24.0, wheel_r + 22.0].max
        [-1.0, 1.0].each do |bs|
          bx0 = cx + bs * (wheel_w * 0.5 + 4.0)
          bx1 = bx0 + bs * 8.0
          add_box(we, bx0, wheel_y - 18.0, wheel_r - 8.0, bx1, wheel_y + 18.0, bracket_z1, @mats[:dark_gray])
        end
      end

      # 5.2 后部跑带驱动尾轴滚筒（安装于后部跑带包覆腔内）
      rg = ents.add_group
      rg.name = "后部尾轴滚筒"
      re = rg.entities
      r_tail = @p[:rear_roller_diameter].to_f * 0.5
      cy_tail = -@half_l + r_tail + 8.0
      cz_tail = @belt_z - r_tail - 4.0
      add_cylinder_x(re, -@belt_hw - 6.0, @belt_hw + 6.0, cy_tail, cz_tail, r_tail, @seg + 4, @mats[:dark_gray])
      # 两侧轴芯伸入后部端盖
      add_cylinder_x(re, -@deck_hw + 24.0, @deck_hw - 24.0, cy_tail, cz_tail, 12.0, 10, @mats[:accent_gray])

      # 5.3 底部橡胶支撑脚垫（前后 4 点触地 Z = 0，还原参考图后方可见支撑脚）
      fg = ents.add_group
      fg.name = "底部支撑脚垫"
      fe = fg.entities
      pad_r = @p[:foot_pad_diameter].to_f * 0.5
      foot_positions = [
        [-@deck_hw + 95.0, -@half_l + 240.0],
        [ @deck_hw - 95.0, -@half_l + 240.0],
        [-@deck_hw + 95.0,  @hood_y0 - 60.0],
        [ @deck_hw - 95.0,  @hood_y0 - 60.0]
      ]
      foot_positions.each do |fx, fy|
        # 橡胶底座垫（Z = 0..16mm）
        add_cylinder_z(fe, fx, fy, 0.0, 16.0, pad_r, pad_r * 0.88, 12, @mats[:rubber_black])
        # 调节螺杆支腿（Z = 14mm 深入底座底盘）
        add_cylinder_z(fe, fx, fy, 14.0, @deck_z0 + 18.0, 12.0, 12.0, 10, @mats[:dark_gray])
      end

      group
    end
  end

  # ===========================================================================
  # 入口方法（支持 Undo 单步撤销）
  # ===========================================================================
  def self.build(custom_params = {})
    model = Sketchup.active_model
    model.start_operation("生成商用跑步机", true)
    begin
      builder = Builder.new(model, custom_params)
      instance = builder.build
      model.commit_operation
      if model.active_view
        model.active_view.zoom_extents
      end
      puts "[CommercialTreadmill] 商用跑步机组件「#{instance.name}」生成完成！"
      instance
    rescue StandardError => e
      model.abort_operation
      puts "[CommercialTreadmill] 生成失败：#{e.message}"
      puts e.backtrace.first(5).join("\n")
      raise
    end
  end
end

# 直接加载或运行脚本时自动生成商用跑步机组件
unless defined?($COMMERCIAL_TREADMILL_NO_AUTORUN) && $COMMERCIAL_TREADMILL_NO_AUTORUN
  CommercialTreadmill.build
end
