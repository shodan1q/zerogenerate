# zerogenerate

由 [湍流ZeroDev](https://github.com/shodan1q/zeroapp) AI 自动生成的 Flutter 应用集合。

每个子目录是一个独立的 Flutter 应用，由湍流ZeroDev流水线自动生成、编译、测试。

## 应用列表

| 应用 | 说明 | 技术特点 |
|------|------|----------|
| [aethercast](./aethercast) | 高端天气预报 | 粒子动画背景、弧形仪表盘、毛玻璃深色风格、中英双语 |
| [vaultledger](./vaultledger) | 个人财务管理 | 计数滚动动画、环形图、自定义数字键盘、预算进度条、中文界面 |

## 技术规范

- Flutter 3.7+ / Dart 2.19（兼容 HarmonyOS OHOS）
- Material Design 2（`useMaterial3: false`）
- 构造函数使用 `Key? key` 命名参数风格
- 中英文双语支持
- Google AdMob 广告集成
- 深色主题 + 毛玻璃设计

## 生成工具

所有应用由 [湍流ZeroDev](https://github.com/shodan1q/zeroapp) 自动化流水线生成：

- LangGraph 编排 + Claude Opus 4.6 代码生成
- 两阶段生成：蓝图 + 逐文件实现
- 12 项自动修复管道
- `dart analyze` 零错误验证
- iOS / Android 自动编译测试

## 运行方式

```bash
# 进入任意应用目录
cd aethercast

# 安装依赖
flutter pub get

# iOS 模拟器运行
flutter run -d <simulator_id>

# Android 构建
flutter build apk --debug
```
