#!/bin/bash
# demo.sh - 搜索功能演示脚本

echo "=========================================="
echo "  TestCodeBuddy 搜索功能演示"
echo "=========================================="
echo ""

# 检查服务器是否运行
echo "1. 检查后端服务器状态..."
response=$(curl -s http://localhost:3000/api/health)
if [[ $response == *"ok"* ]]; then
    echo "   ✅ 后端服务器运行正常"
else
    echo "   ❌ 后端服务器未运行，请先启动: npm start"
    exit 1
fi
echo ""

# 演示搜索功能
echo "2. 演示搜索功能..."
echo ""

echo "   测试1: 搜索 'Swift'"
curl -s "http://localhost:3000/api/search?keyword=Swift&page=1&pageSize=5" | python3 -m json.tool | head -20
echo ""

echo "   测试2: 搜索 'macOS'"
curl -s "http://localhost:3000/api/search?keyword=macOS&page=1&pageSize=5" | python3 -m json.tool | head -20
echo ""

echo "   测试3: 获取所有内容（前5条）"
curl -s "http://localhost:3000/api/items?page=1&pageSize=5" | python3 -m json.tool | head -20
echo ""

echo "=========================================="
echo "  演示完成！"
echo "=========================================="
echo ""
echo "提示："
echo "  - 后端服务器: http://localhost:3000"
echo "  - 健康检查: curl http://localhost:3000/api/health"
echo "  - 搜索接口: curl 'http://localhost:3000/api/search?keyword=xxx'"
echo "  - 查看文档: cat README.md"
echo "  - 测试报告: cat TEST_REPORT.md"
echo ""
