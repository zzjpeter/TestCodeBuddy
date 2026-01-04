// server.js - 后端搜索API服务器
// 使用Node.js + Express实现

const express = require('express');
const app = express();
const port = 3000;

// 中间件
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// CORS支持
app.use((req, res, next) => {
    res.header('Access-Control-Allow-Origin', '*');
    res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE, OPTIONS');
    res.header('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    if (req.method === 'OPTIONS') {
        return res.sendStatus(200);
    }
    next();
});

// 模拟数据库数据
const mockData = [
    {
        id: '1',
        title: 'Swift编程指南',
        description: '学习Swift语言的基础知识和高级特性',
        createdAt: '2024-01-01T00:00:00.000Z',
        updatedAt: '2024-01-01T00:00:00.000Z'
    },
    {
        id: '2',
        title: 'Objective-C开发教程',
        description: '深入理解Objective-C的运行时机制',
        createdAt: '2024-01-02T00:00:00.000Z',
        updatedAt: '2024-01-02T00:00:00.000Z'
    },
    {
        id: '3',
        title: 'macOS应用开发',
        description: '使用Cocoa框架构建原生macOS应用',
        createdAt: '2024-01-03T00:00:00.000Z',
        updatedAt: '2024-01-03T00:00:00.000Z'
    },
    {
        id: '4',
        title: 'iOS界面设计',
        description: '创建美观且易用的iOS用户界面',
        createdAt: '2024-01-04T00:00:00.000Z',
        updatedAt: '2024-01-04T00:00:00.000Z'
    },
    {
        id: '5',
        title: '数据库优化技巧',
        description: '提升数据库查询性能的最佳实践',
        createdAt: '2024-01-05T00:00:00.000Z',
        updatedAt: '2024-01-05T00:00:00.000Z'
    },
    {
        id: '6',
        title: 'React Native跨平台开发',
        description: '使用React Native构建iOS和Android应用',
        createdAt: '2024-01-06T00:00:00.000Z',
        updatedAt: '2024-01-06T00:00:00.000Z'
    },
    {
        id: '7',
        title: 'Python数据分析',
        description: '使用Python进行数据处理和可视化',
        createdAt: '2024-01-07T00:00:00.000Z',
        updatedAt: '2024-01-07T00:00:00.000Z'
    },
    {
        id: '8',
        title: 'Docker容器化部署',
        description: '学习Docker容器技术和微服务架构',
        createdAt: '2024-01-08T00:00:00.000Z',
        updatedAt: '2024-01-08T00:00:00.000Z'
    },
    {
        id: '9',
        title: 'Git版本控制',
        description: '掌握Git的基本操作和高级技巧',
        createdAt: '2024-01-09T00:00:00.000Z',
        updatedAt: '2024-01-09T00:00:00.000Z'
    },
    {
        id: '10',
        title: 'TypeScript类型系统',
        description: '深入理解TypeScript的类型系统和泛型',
        createdAt: '2024-01-10T00:00:00.000Z',
        updatedAt: '2024-01-10T00:00:00.000Z'
    }
];

// 搜索函数
function searchItems(keyword, page = 1, pageSize = 20) {
    if (!keyword || keyword.trim() === '') {
        return {
            results: [],
            total: 0,
            page: page,
            pageSize: pageSize,
            totalPages: 0
        };
    }

    // 不区分大小写的模糊搜索
    const lowerKeyword = keyword.toLowerCase();
    const filteredItems = mockData.filter(item => {
        const titleMatch = item.title.toLowerCase().includes(lowerKeyword);
        const descMatch = item.description.toLowerCase().includes(lowerKeyword);
        return titleMatch || descMatch;
    });

    // 分页
    const total = filteredItems.length;
    const totalPages = Math.ceil(total / pageSize);
    const startIndex = (page - 1) * pageSize;
    const endIndex = Math.min(startIndex + pageSize, total);
    const results = filteredItems.slice(startIndex, endIndex);

    return {
        results: results,
        total: total,
        page: page,
        pageSize: pageSize,
        totalPages: totalPages
    };
}

// API路由

// 健康检查
app.get('/api/health', (req, res) => {
    res.json({ status: 'ok', message: '服务运行正常' });
});

// 搜索接口
app.get('/api/search', (req, res) => {
    try {
        // 获取查询参数
        const keyword = req.query.keyword;
        const page = parseInt(req.query.page) || 1;
        const pageSize = parseInt(req.query.pageSize) || 20;

        // 参数验证
        if (!keyword) {
            return res.status(400).json({
                error: 'Bad Request',
                message: '搜索关键字不能为空'
            });
        }

        if (keyword.length > 100) {
            return res.status(400).json({
                error: 'Bad Request',
                message: '搜索关键字过长（最大100字符）'
            });
        }

        if (page < 1) {
            return res.status(400).json({
                error: 'Bad Request',
                message: '页码必须大于0'
            });
        }

        if (pageSize < 1 || pageSize > 100) {
            return res.status(400).json({
                error: 'Bad Request',
                message: '每页数量必须在1-100之间'
            });
        }

        // 执行搜索
        const result = searchItems(keyword, page, pageSize);

        // 返回结果
        res.json({
            success: true,
            data: result,
            timestamp: new Date().toISOString()
        });

    } catch (error) {
        console.error('搜索错误:', error);
        res.status(500).json({
            error: 'Internal Server Error',
            message: '服务器内部错误'
        });
    }
});

// 获取所有内容（用于测试）
app.get('/api/items', (req, res) => {
    const page = parseInt(req.query.page) || 1;
    const pageSize = parseInt(req.query.pageSize) || 20;

    const total = mockData.length;
    const totalPages = Math.ceil(total / pageSize);
    const startIndex = (page - 1) * pageSize;
    const endIndex = Math.min(startIndex + pageSize, total);
    const results = mockData.slice(startIndex, endIndex);

    res.json({
        success: true,
        data: {
            results: results,
            total: total,
            page: page,
            pageSize: pageSize,
            totalPages: totalPages
        }
    });
});

// 404处理
app.use((req, res) => {
    res.status(404).json({
        error: 'Not Found',
        message: '请求的资源不存在'
    });
});

// 错误处理中间件
app.use((err, req, res, next) => {
    console.error('服务器错误:', err);
    res.status(500).json({
        error: 'Internal Server Error',
        message: '服务器内部错误'
    });
});

// 启动服务器
app.listen(port, () => {
    console.log(`搜索API服务器运行在 http://localhost:${port}`);
    console.log(`健康检查: http://localhost:${port}/api/health`);
    console.log(`搜索接口: http://localhost:${port}/api/search?keyword=xxx&page=1&pageSize=20`);
});
