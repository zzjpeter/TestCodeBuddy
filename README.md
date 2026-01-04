# TestCodeBuddy 搜索功能

## 项目说明

这是一个为TestCodeBuddy应用添加搜索功能的项目，包含前端UI和后端API。

## 功能特性

### 前端功能
- ✅ 搜索框UI组件
- ✅ 实时搜索（带防抖）
- ✅ 搜索结果展示（TableView）
- ✅ 关键字高亮显示
- ✅ 分页和滚动加载
- ✅ 空结果提示
- ✅ 加载指示器
- ✅ 可访问性支持

### 后端功能
- ✅ RESTful搜索API
- ✅ 关键字模糊搜索
- ✅ 分页支持
- ✅ 参数验证
- ✅ 错误处理
- ✅ CORS支持

## 技术栈

### 前端
- **语言**: Objective-C
- **框架**: Cocoa (macOS)
- **UI组件**: NSSearchField, NSTableView, NSScrollView

### 后端
- **语言**: JavaScript (Node.js)
- **框架**: Express.js
- **数据**: 内存模拟数据（可替换为真实数据库）

## 安装和运行

### 后端API服务器

1. 安装Node.js依赖：
```bash
cd /Users/zhuzhijia/Desktop/Test2025/TestCodeBuddy
npm install
```

2. 启动服务器：
```bash
npm start
```

或使用开发模式（自动重启）：
```bash
npm run dev
```

服务器将运行在 `http://localhost:3000`

### 前端应用

1. 使用Xcode打开项目：
```bash
open TestCodeBuddy.xcodeproj
```

2. 在Xcode中构建并运行应用（⌘R）

## API文档

### 搜索接口

**端点**: `GET /api/search`

**查询参数**:
- `keyword` (必填): 搜索关键字
- `page` (可选): 页码，默认为1
- `pageSize` (可选): 每页数量，默认为20，最大100

**示例请求**:
```
GET http://localhost:3000/api/search?keyword=Swift&page=1&pageSize=20
```

**成功响应** (200):
```json
{
  "success": true,
  "data": {
    "results": [
      {
        "id": "1",
        "title": "Swift编程指南",
        "description": "学习Swift语言的基础知识和高级特性",
        "createdAt": "2024-01-01T00:00:00.000Z",
        "updatedAt": "2024-01-01T00:00:00.000Z"
      }
    ],
    "total": 1,
    "page": 1,
    "pageSize": 20,
    "totalPages": 1
  },
  "timestamp": "2026-01-04T03:40:00.000Z"
}
```

**错误响应** (400):
```json
{
  "error": "Bad Request",
  "message": "搜索关键字不能为空"
}
```

**错误响应** (500):
```json
{
  "error": "Internal Server Error",
  "message": "服务器内部错误"
}
```

### 健康检查

**端点**: `GET /api/health`

**响应**:
```json
{
  "status": "ok",
  "message": "服务运行正常"
}
```

## 项目结构

```
TestCodeBuddy/
├── TestCodeBuddy/              # macOS应用源代码
│   ├── ContentItem.h/m         # 数据模型
│   ├── SearchService.h/m       # 搜索服务
│   ├── ViewController.h/m      # 主视图控制器
│   └── ...
├── server.js                   # 后端API服务器
├── package.json                # Node.js依赖配置
└── README.md                   # 项目说明文档
```

## 使用说明

1. **启动后端服务器**：在终端运行 `npm start`
2. **运行macOS应用**：在Xcode中运行应用
3. **搜索内容**：
   - 在搜索框中输入关键字
   - 按回车键或点击"搜索"按钮
   - 查看搜索结果列表
   - 滚动到底部自动加载更多结果

## 开发说明

### 添加更多测试数据

编辑 `server.js` 文件中的 `mockData` 数组，添加更多内容项。

### 连接真实数据库

替换 `server.js` 中的 `searchItems` 函数，使用真实的数据库查询（如SQLite、MySQL、MongoDB等）。

### 自定义搜索逻辑

修改 `SearchService.m` 中的搜索方法，实现更复杂的搜索逻辑（如全文搜索、权重排序等）。

## 测试报告

详细的测试报告请查看：[TEST_REPORT.md](TEST_REPORT.md)

**测试状态**: ✅ 所有测试通过（9/9）  
**测试日期**: 2026-01-04  
**项目状态**: ✅ 可以投入使用

## 待办事项

- [x] 添加搜索历史记录功能 ✅ 已完成
- [x] 实现分页加载更多数据功能 ✅ 已完成
- [ ] 实现数据库持久化
- [ ] 添加搜索结果排序选项
- [ ] 实现高级搜索过滤器
- [ ] 添加单元测试
- [ ] 性能优化和缓存策略

## 最新更新

### v2.0.1 (2026-01-04)

**🔧 紧急修复：应用崩溃问题**

修复了应用启动时崩溃的严重问题：

#### 问题描述
- 应用在启动后立即崩溃
- 编译警告：`variable 'task' is uninitialized when captured by block`

#### 根本原因
- 在block中使用了未初始化的`task`变量
- 变量捕获时序问题导致运行时崩溃

#### 修复内容
- 在`SearchService.m`中使用`__block`修饰符
- 修复了`searchRemotely`方法（第165行）
- 修复了`fetchAllItemsWithPage`方法（第296行）

#### 验证结果
- ✅ 编译成功，无警告
- ✅ 应用正常启动
- ✅ 所有功能正常工作

#### 详细文档
- [崩溃修复报告](CRASH_FIX_REPORT.md) - 完整的问题分析和修复说明

---

### v2.0.0 (2026-01-04)

**🎉 分页加载更多数据功能已完成！**

本次更新实现了完整的分页加载功能，将本地模拟数据替换为真实的API调用：

#### 新增功能
- ✅ **API集成** - 完整的RESTful API调用实现
- ✅ **智能分页** - 滚动到底部自动加载更多数据
- ✅ **请求管理** - 自动取消过时的网络请求
- ✅ **数据缓存** - 智能缓存机制，提升性能
- ✅ **加载状态** - 顶部和底部加载指示器
- ✅ **错误处理** - 完善的网络错误处理和重试机制
- ✅ **性能优化** - 最大结果限制、内存管理

#### 技术亮点
- 使用NSURLSession进行网络请求
- NSCache实现智能缓存（最多50个结果）
- 活动任务管理（NSMutableSet）
- 滚动监听自动触发加载（距底部100px）
- 防抖机制避免频繁请求（0.5秒）
- 最大结果限制（100条）

#### 详细文档
- [分页加载实现文档](PAGINATION_IMPLEMENTATION.md) - 完整的技术实现说明
- [测试报告](TEST_REPORT.md) - 所有功能测试结果

#### API端点
```
GET /api/items?page=1&pageSize=20        # 获取所有内容（分页）
GET /api/search?keyword=xxx&page=1       # 搜索内容（分页）
```

## 许可证

MIT
