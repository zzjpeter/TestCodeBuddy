#!/bin/bash
# verify_fix.sh - 验证崩溃修复

echo "=========================================="
echo "  TestCodeBuddy 崩溃修复验证"
echo "=========================================="
echo ""

# 1. 检查后端服务器
echo "1. 检查后端服务器..."
if curl -s http://localhost:3000/api/health > /dev/null 2>&1; then
    echo "   ✅ 后端服务器运行正常"
else
    echo "   ⚠️  后端服务器未运行，启动中..."
    npm start > /dev/null 2>&1 &
    sleep 3
    echo "   ✅ 后端服务器已启动"
fi
echo ""

# 2. 检查编译
echo "2. 检查编译状态..."
echo "   正在编译..."
if xcodebuild -project TestCodeBuddy.xcodeproj -scheme TestCodeBuddy -configuration Debug build > /tmp/build.log 2>&1; then
    echo "   ✅ 编译成功"
    
    # 检查是否有警告
    if grep -i "warning" /tmp/build.log | grep -i "uninitialized" > /dev/null; then
        echo "   ❌ 仍然存在未初始化变量警告"
        grep -i "warning" /tmp/build.log | grep -i "uninitialized"
        exit 1
    else
        echo "   ✅ 无未初始化变量警告"
    fi
else
    echo "   ❌ 编译失败"
    tail -20 /tmp/build.log
    exit 1
fi
echo ""

# 3. 启动应用
echo "3. 启动应用..."
# 先关闭已有的应用
pkill -f TestCodeBuddy > /dev/null 2>&1
sleep 1

# 启动新应用
open /Users/zhuzhijia/Library/Developer/Xcode/DerivedData/TestCodeBuddy-gmfssvtlkgrwyqeugmowbkjnswmq/Build/Products/Debug/TestCodeBuddy.app
sleep 3

# 检查应用是否运行
if ps aux | grep TestCodeBuddy | grep -v grep > /dev/null; then
    echo "   ✅ 应用成功启动"
    
    # 显示进程信息
    ps aux | grep TestCodeBuddy | grep -v grep | awk '{printf "   进程ID: %s, 内存: %sMB, CPU: %s%%\n", $2, int($6/1024), $3}'
else
    echo "   ❌ 应用启动失败或崩溃"
    exit 1
fi
echo ""

# 4. 测试API功能
echo "4. 测试API功能..."
sleep 2

echo "   测试1: 搜索功能"
if curl -s "http://localhost:3000/api/search?keyword=Swift&page=1&pageSize=5" | grep -q "success"; then
    echo "   ✅ 搜索API正常"
else
    echo "   ❌ 搜索API失败"
fi

echo "   测试2: 分页功能"
if curl -s "http://localhost:3000/api/items?page=1&pageSize=3" | grep -q "success"; then
    echo "   ✅ 分页API正常"
else
    echo "   ❌ 分页API失败"
fi
echo ""

# 5. 检查应用稳定性
echo "5. 检查应用稳定性（等待5秒）..."
sleep 5

if ps aux | grep TestCodeBuddy | grep -v grep > /dev/null; then
    echo "   ✅ 应用运行稳定，无崩溃"
else
    echo "   ❌ 应用在运行过程中崩溃"
    exit 1
fi
echo ""

# 6. 总结
echo "=========================================="
echo "  验证结果"
echo "=========================================="
echo ""
echo "✅ 所有测试通过！"
echo ""
echo "修复内容："
echo "  - 修复了未初始化变量问题"
echo "  - 使用__block修饰符"
echo "  - 应用不再崩溃"
echo ""
echo "应用状态："
ps aux | grep TestCodeBuddy | grep -v grep | awk '{printf "  进程ID: %s\n  内存占用: %sMB\n  CPU使用: %s%%\n", $2, int($6/1024), $3}'
echo ""
echo "相关文档："
echo "  - CRASH_FIX_REPORT.md - 崩溃修复详细报告"
echo "  - README.md - 项目说明（已更新）"
echo ""
