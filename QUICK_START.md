# 快速启动指南

## 前提条件

- macOS 10.15+
- Xcode 12+
- Node.js 14+
- npm 6+

## 启动步骤

### 1. 启动后端API服务器

```bash
# 进入项目目录
cd /Users/zhuzhijia/Desktop/Test2025/TestCodeBuddy

# 安装依赖（首次运行）
npm install

# 启动服务器
npm start
```

服务器将在 `http://localhost:3000` 运行

验证服务器是否正常运行：
```bash
curl http://localhost:3000/api/health
```

应该返回：
```json
{"status":"ok","message":"服务运行正常"}
```

### 2. 运行macOS应用

```bash
# 打开Xcode项目
open TestCodeBuddy.xcodeproj

# 或者使用命令行构建和运行
xcodebuild -project TestCodeBuddy.xcodeproj -scheme TestCodeBuddy -configuration Debug
```

在Xcode中：
1. 选择目标设备（My Mac）
2. 点击运行按钮（⌘R）

### 3. 使用搜索功能

1. **输入搜索关键字**：在搜索框中输入关键字（如"Swift"）
2. **触发搜索**：
   - 按回车键，或
   - 点击"搜索"按钮，或
   - 等待0.5秒自动搜索（防抖）
3. **查看结果**：搜索结果将显示在下方的表格中
4. **加载更多**：滚动到底部自动加载更多结果
5. **查看历史**：搜索历史自动保存在本地

## 测试API

### 搜索接口测试

```bash
# 搜索"Swift"
curl "http://localhost:3000/api/search?keyword=Swift&page=1&pageSize=20"

# 搜索"数据库"
curl "http://localhost:3000/api/search?keyword=数据库&page=1&pageSize=10"

# 获取所有内容
curl "http://localhost:3000/api/items?page=1&pageSize=20"
```

## 常见问题

### Q: 后端服务器启动失败？
A: 检查端口3000是否被占用：
```bash
lsof -i :3000
# 如果被占用，可以修改server.js中的端口号
```

### Q: 搜索没有结果？
A: 
1. 确认后端服务器正在运行
2. 检查搜索关键字是否正确
3. 查看Xcode控制台的日志输出

### Q: 如何清除搜索历史？
A: 搜索历史保存在UserDefaults中，可以通过以下方式清除：
```bash
defaults delete com.yourcompany.TestCodeBuddy SearchHistoryKey
```

## 开发模式

使用nodemon自动重启后端服务器：
```bash
npm run dev
```

## 下一步

- 查看 [README.md](README.md) 了解详细功能
- 查看 [IMPLEMENTATION_SUMMARY.md](IMPLEMENTATION_SUMMARY.md) 了解实现细节
- 修改 `server.js` 中的 `mockData` 添加更多测试数据
- 连接真实数据库替换内存数据

## 技术支持

如有问题，请查看：
- Xcode控制台日志
- 后端服务器终端输出
- 浏览器开发者工具（如果有Web界面）

祝使用愉快！🎉
