# BasketballAI — iOS 篮球投篮训练 App

类似 HomeCourt 的 AI 篮球训练应用，实时检测投篮动作、记录热区、展示关键生物力学数据。

---

## 功能

| 功能 | 说明 |
|------|------|
| 📷 实时姿态检测 | 使用 Apple Vision 框架追踪身体关键点，识别投篮动作 |
| 📊 生物力学数据 | 出手时间、出手角度、腿部角度、出手高度、球速 |
| 🗺️ 投篮热区图 | 半场 13 个区域可视化，颜色反映出手量和命中率 |
| ⚡ 出手频率 | 实时显示每分钟出手次数 |
| 🔥 连续命中 | 追踪当前/最佳连续进球数 |
| 🤖 AI 训练建议 | 基于数据给出个性化改进建议 |
| 📈 历史趋势 | 多次训练命中率折线图 |
| ✋ 手动记录 | 点击球场区域手动记录（自动检测备用） |

---

## 在 Xcode 中搭建项目

### 1. 新建项目
1. 打开 **Xcode → File → New → Project**
2. 选择 **iOS → App**
3. 填写：
   - Product Name: `BasketballAI`
   - Bundle ID: `com.yourname.basketballai`
   - Interface: **SwiftUI**
   - Language: **Swift**
   - Minimum Deployment: **iOS 16.0**

### 2. 导入源文件
将 `BasketballAI/` 文件夹下所有 `.swift` 文件拖入 Xcode 项目（选中 **Copy items if needed**）。

文件结构：
```
BasketballAI/
├── BasketballAIApp.swift          ← App 入口
├── Models/
│   ├── Shot.swift                 ← 投篮数据模型 + 区域枚举
│   └── TrainingSession.swift      ← 训练场次 + 数据持久化
├── Services/
│   ├── CameraService.swift        ← AVFoundation 相机管理
│   ├── ShotDetectionService.swift ← Vision 姿态检测 + 生物力学
│   └── StatisticsService.swift    ← 统计聚合 + AI 建议
├── ViewModels/
│   └── SessionViewModel.swift     ← 训练场次业务逻辑
├── Views/
│   ├── HomeView.swift             ← 首页 + Tab 导航
│   ├── CameraSessionView.swift    ← 实时训练主界面
│   ├── CourtHeatmapView.swift     ← 热区图 + 球场绘制
│   ├── SessionSummaryView.swift   ← 训练总结报告
│   ├── HistoryView.swift          ← 历史记录列表
│   └── Components/
│       ├── StatBadgeView.swift         ← HUD 数据卡片
│       └── ShotConfirmationOverlay.swift ← 进球确认弹出
└── Resources/
    └── Info.plist                 ← 相机权限声明
```

### 3. 配置 Info.plist 权限
在项目 **Info** 页签添加：
- `Privacy - Camera Usage Description` → `BasketballAI 需要使用摄像头来实时检测您的投篮动作`

### 4. 添加 Framework
在 **Target → Frameworks, Libraries** 中确保包含：
- `Vision.framework` ✅（自动包含）
- `AVFoundation.framework` ✅（自动包含）

### 5. 构建 & 运行
- 连接真实 iPhone（Vision 姿态检测在模拟器上无法运行相机）
- 选择 Release 构建可获得更流畅的检测帧率
- **最低要求：iPhone XS 或更新机型**（Neural Engine 加速 Vision 推理）

---

## 使用方法

1. **开始训练** → 点击首页大橙色按钮，进入相机界面
2. **摆放手机** → 将手机固定在三脚架上，确保全身在镜头内（建议距离 3–5 米）
3. **开始投篮** → App 自动检测投篮动作，弹出「进了 / 没进」确认按钮
4. **手动记录** → 如检测未触发，点击左下角「+」手动选择区域记录
5. **结束训练** → 点击红色停止按钮，查看完整训练报告和热区图
6. **历史记录** → 底部「历史」标签查看所有训练，支持趋势图对比

---

## 技术架构

```
Camera Feed (AVFoundation)
    ↓
VNDetectHumanBodyPoseRequest (Vision)
    ↓
ShotDetectionService
  ├── 出手动作识别（腕关节高度追踪）
  ├── 生物力学计算（角度、速度、高度）
  └── 球场区域分类（坐标映射）
    ↓
SessionViewModel (Combine + @Published)
    ↓
SwiftUI Views (HUD + 热区图)
    ↓
SessionStore (UserDefaults 持久化)
```

### 检测原理
- **出手识别**：追踪右腕关节 Y 轴坐标，当腕关节超过肩膀高度并到达峰值后下降，判定为出手动作
- **出手角度**：通过腕-肘向量计算与水平面夹角
- **腿部角度**：通过髋-膝-踝三点计算膝关节弯曲角度
- **出手高度**：根据腕关节在画面中的归一化高度，结合球员身高估算（默认 6.5 英尺）
- **区域分类**：将腕关节峰值坐标映射到球场归一化坐标，分类到 13 个热区

### 提升精度（进阶）
- 训练 CoreML 模型专门检测篮球，替代姿态估算法
- 使用双摄/激光测距做球场透视校正（Homography）
- 增加历史帧滤波（卡尔曼滤波）平滑关节点追踪

---

## 未来功能

- [ ] 篮球轨迹追踪（CoreML 目标检测）
- [ ] 自动判断进球（通过篮筐区域穿越检测）
- [ ] Highlight 视频自动剪辑
- [ ] 对手/团队数据对比
- [ ] Apple Watch 配件支持
- [ ] 教练端数据查看 App
