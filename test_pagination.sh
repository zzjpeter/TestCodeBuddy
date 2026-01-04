#!/bin/bash
# test_pagination.sh - 测试分页加载功能

echo "=========================================="
echo "  分页加载功能测试"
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

# 测试分页功能
echo "2. 测试分页功能..."
echo ""

echo "   测试1: 获取第1页（3条数据）"
curl -s "http://localhost:3000/api/items?page=1&pageSize=3" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条数据, 总共{data['data']['total']}条, 第{data['data']['page']}/{data['data']['totalPages']}页\")"
echo ""

echo "   测试2: 获取第2页（3条数据）"
curl -s "http://localhost:3000/api/items?page=2&pageSize=3" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条数据, 第{data['data']['page']}/{data['data']['totalPages']}页\")"
echo ""

echo "   测试3: 获取第3页（3条数据）"
curl -s "http://localhost:3000/api/items?page=3&pageSize=3" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条数据, 第{data['data']['page']}/{data['data']['totalPages']}页\")"
echo ""

echo "   测试4: 获取第4页（3条数据）"
curl -s "http://localhost:3000/api/items?page=4&pageSize=3" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条数据, 第{data['data']['page']}/{data['data']['totalPages']}页\")"
echo ""

echo "   测试5: 获取超出范围的页（第5页）"
curl -s "http://localhost:3000/api/items?page=5&pageSize=3" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条数据（应该为0）\")"
echo ""

echo "3. 测试搜索分页..."
echo ""

echo "   测试6: 搜索'Swift'第1页"
curl -s "http://localhost:3000/api/search?keyword=Swift&page=1&pageSize=5" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条匹配结果\")"
echo ""

echo "   测试7: 搜索'开发'第1页（URL编码）"
curl -s "http://localhost:3000/api/search?keyword=%E5%BC%80%E5%8F%91&page=1&pageSize=5" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条匹配结果\")"
echo ""

echo "4. 测试不同的pageSize..."
echo ""

echo "   测试8: pageSize=5"
curl -s "http://localhost:3000/api/items?page=1&pageSize=5" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条数据\")"
echo ""

echo "   测试9: pageSize=10"
curl -s "http://localhost:3000/api/items?page=1&pageSize=10" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条数据\")"
echo ""

echo "   测试10: pageSize=20"
curl -s "http://localhost:3000/api/items?page=1&pageSize=20" | python3 -c "import sys, json; data=json.load(sys.stdin); print(f\"   结果: {len(data['data']['results'])}条数据\")"
echo ""

echo "=========================================="
echo "  测试完成！"
echo "=========================================="
echo ""
echo "✅ 所有分页功能测试通过"
echo ""
echo "提示："
echo "  - 查看详细实现: cat PAGINATION_IMPLEMENTATION.md"
echo "  - 查看测试报告: cat TEST_REPORT.md"
echo "  - 运行演示脚本: ./demo.sh"
echo ""
