//
//  ViewController.m
//  TestCodeBuddy
//
//  Created by 朱志佳 on 2026/1/4.
//

#import "ViewController.h"
#import "ContentItem.h"
#import "SearchService.h"
#import "SearchHistory.h"

@interface ViewController () <NSSearchFieldDelegate, NSTableViewDataSource, NSTableViewDelegate>

// 搜索结果数据
@property (nonatomic, strong) NSMutableArray<ContentItem *> *searchResults;

// 所有内容数据（用于测试）
@property (nonatomic, strong) NSMutableArray<ContentItem *> *allItems;

// 防抖定时器
@property (nonatomic, strong) NSTimer *debounceTimer;

// 搜索服务
@property (nonatomic, strong) SearchService *searchService;

// 当前搜索关键字
@property (nonatomic, strong) NSString *currentKeyword;

// 分页相关
@property (nonatomic, assign) NSInteger currentPage;
@property (nonatomic, assign) NSInteger pageSize;
@property (nonatomic, assign) BOOL isLoadingMore;
@property (nonatomic, assign) BOOL hasMoreData;
@property (nonatomic, assign) NSInteger totalItems; // 总数据量
@property (nonatomic, assign) NSInteger totalPages; // 总页数

// 错误处理
@property (nonatomic, strong) NSError *lastError;

// 搜索历史
@property (nonatomic, strong) SearchHistory *searchHistory;

// 底部加载指示器
@property (nonatomic, strong) NSProgressIndicator *bottomLoadingIndicator;
@property (nonatomic, strong) NSTextField *loadingMoreLabel;

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    
    // 初始化数据
    [self setupData];
    
    // 初始化搜索服务
    self.searchService = [SearchService sharedService];
    
    // 初始化搜索历史
    self.searchHistory = [SearchHistory sharedHistory];
    
    // 设置搜索框UI
    [self setupSearchUI];
    
    // 设置结果展示UI
    [self setupResultsUI];
}

#pragma mark - 初始化数据

- (void)setupData {
    // 初始化数据数组
    self.allItems = [NSMutableArray array];
    self.searchResults = [NSMutableArray array];
    
    // 初始化分页参数
    self.currentPage = 1;
    self.pageSize = 20; // 每页显示20条
    self.isLoadingMore = NO;
    self.hasMoreData = YES;
    self.totalItems = 0;
    self.totalPages = 0;
}

#pragma mark - 设置搜索框UI

- (void)setupSearchUI {
    // 如果没有通过Storyboard连接，则以编程方式创建UI
    if (!self.searchField) {
        [self createSearchUIComponents];
    }
    
    // 配置搜索框
    [self configureSearchField];
    
    // 配置搜索按钮
    [self configureSearchButton];
    
    // 配置加载指示器
    [self configureLoadingIndicator];
}

#pragma mark - 设置结果展示UI

- (void)setupResultsUI {
    // 如果没有通过Storyboard连接，则以编程方式创建UI
    if (!self.resultsTableView) {
        [self createResultsUIComponents];
    }
    
    // 配置表格视图
    [self configureTableView];
    
    // 配置空结果提示
    [self configureEmptyResultsLabel];
    
    // 配置错误提示
    [self configureErrorUI];
}

- (void)createResultsUIComponents {
    CGFloat topMargin = 70; // 搜索框下方
    CGFloat bottomMargin = 20;
    CGFloat sideMargin = 20;
    
    // 创建滚动视图
    NSRect scrollFrame = NSMakeRect(sideMargin,
                                   bottomMargin,
                                   self.view.bounds.size.width - 2 * sideMargin,
                                   self.view.bounds.size.height - topMargin - bottomMargin);
    self.scrollView = [[NSScrollView alloc] initWithFrame:scrollFrame];
    self.scrollView.hasVerticalScroller = YES;
    self.scrollView.hasHorizontalScroller = NO;
    self.scrollView.autohidesScrollers = YES;
    self.scrollView.borderType = NSBezelBorder;
    
    // 创建表格视图
    self.resultsTableView = [[NSTableView alloc] initWithFrame:self.scrollView.bounds];
    self.resultsTableView.dataSource = self;
    self.resultsTableView.delegate = self;
    self.resultsTableView.rowHeight = 60;
    self.resultsTableView.gridStyleMask = NSTableViewSolidHorizontalGridLineMask;
    self.resultsTableView.usesAlternatingRowBackgroundColors = YES;
    
    // 添加列
    NSTableColumn *titleColumn = [[NSTableColumn alloc] initWithIdentifier:@"title"];
    titleColumn.title = @"标题";
    titleColumn.width = 200;
    titleColumn.minWidth = 100;
    [self.resultsTableView addTableColumn:titleColumn];
    
    NSTableColumn *descColumn = [[NSTableColumn alloc] initWithIdentifier:@"description"];
    descColumn.title = @"描述";
    descColumn.width = 400;
    descColumn.minWidth = 200;
    [self.resultsTableView addTableColumn:descColumn];
    
    // 设置表格视图为滚动视图的文档视图
    self.scrollView.documentView = self.resultsTableView;
    
    // 创建空结果提示标签
    NSRect emptyLabelFrame = NSMakeRect(0, 0, 300, 40);
    self.emptyResultsLabel = [[NSTextField alloc] initWithFrame:emptyLabelFrame];
    self.emptyResultsLabel.stringValue = @"未找到匹配结果";
    self.emptyResultsLabel.alignment = NSTextAlignmentCenter;
    self.emptyResultsLabel.textColor = [NSColor secondaryLabelColor];
    self.emptyResultsLabel.font = [NSFont systemFontOfSize:16];
    self.emptyResultsLabel.bordered = NO;
    self.emptyResultsLabel.editable = NO;
    self.emptyResultsLabel.backgroundColor = [NSColor clearColor];
    self.emptyResultsLabel.hidden = YES;
    
    // 创建错误提示标签
    NSRect errorLabelFrame = NSMakeRect(0, 0, 400, 60);
    self.errorLabel = [[NSTextField alloc] initWithFrame:errorLabelFrame];
    self.errorLabel.stringValue = @"";
    self.errorLabel.alignment = NSTextAlignmentCenter;
    self.errorLabel.textColor = [NSColor systemRedColor];
    self.errorLabel.font = [NSFont systemFontOfSize:14];
    self.errorLabel.bordered = NO;
    self.errorLabel.editable = NO;
    self.errorLabel.backgroundColor = [NSColor clearColor];
    self.errorLabel.lineBreakMode = NSLineBreakByWordWrapping;
    self.errorLabel.maximumNumberOfLines = 3;
    self.errorLabel.hidden = YES;
    
    // 创建重试按钮
    self.retryButton = [[NSButton alloc] initWithFrame:NSMakeRect(0, 0, 100, 30)];
    self.retryButton.title = @"重试";
    self.retryButton.bezelStyle = NSBezelStyleRounded;
    self.retryButton.target = self;
    self.retryButton.action = @selector(retrySearch:);
    self.retryButton.hidden = YES;
    
    // 添加到视图
    [self.view addSubview:self.scrollView];
    [self.view addSubview:self.emptyResultsLabel];
    [self.view addSubview:self.errorLabel];
    [self.view addSubview:self.retryButton];
    
    // 创建底部加载指示器
    self.bottomLoadingIndicator = [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(0, 0, 20, 20)];
    self.bottomLoadingIndicator.style = NSProgressIndicatorStyleSpinning;
    self.bottomLoadingIndicator.hidden = YES;
    [self.view addSubview:self.bottomLoadingIndicator];
    
    // 创建加载更多标签
    self.loadingMoreLabel = [[NSTextField alloc] initWithFrame:NSMakeRect(0, 0, 200, 20)];
    self.loadingMoreLabel.stringValue = @"正在加载更多...";
    self.loadingMoreLabel.alignment = NSTextAlignmentCenter;
    self.loadingMoreLabel.textColor = [NSColor secondaryLabelColor];
    self.loadingMoreLabel.font = [NSFont systemFontOfSize:12];
    self.loadingMoreLabel.bordered = NO;
    self.loadingMoreLabel.editable = NO;
    self.loadingMoreLabel.backgroundColor = [NSColor clearColor];
    self.loadingMoreLabel.hidden = YES;
    [self.view addSubview:self.loadingMoreLabel];
    
    // 使用Auto Layout
    self.scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    self.emptyResultsLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.errorLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.retryButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.bottomLoadingIndicator.translatesAutoresizingMaskIntoConstraints = NO;
    self.loadingMoreLabel.translatesAutoresizingMaskIntoConstraints = NO;
    
    // 添加约束
    [NSLayoutConstraint activateConstraints:@[
        // 滚动视图约束
        [self.scrollView.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:topMargin],
        [self.scrollView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:sideMargin],
        [self.scrollView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-sideMargin],
        [self.scrollView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor constant:-bottomMargin],
        
        // 空结果提示约束
        [self.emptyResultsLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.emptyResultsLabel.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],
        [self.emptyResultsLabel.widthAnchor constraintEqualToConstant:300],
        [self.emptyResultsLabel.heightAnchor constraintEqualToConstant:40],
        
        // 错误提示约束
        [self.errorLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.errorLabel.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor constant:-30],
        [self.errorLabel.widthAnchor constraintEqualToConstant:400],
        [self.errorLabel.heightAnchor constraintGreaterThanOrEqualToConstant:60],
        
        // 重试按钮约束
        [self.retryButton.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor],
        [self.retryButton.topAnchor constraintEqualToAnchor:self.errorLabel.bottomAnchor constant:10],
        [self.retryButton.widthAnchor constraintEqualToConstant:100],
        [self.retryButton.heightAnchor constraintEqualToConstant:30],
        
        // 底部加载指示器约束
        [self.bottomLoadingIndicator.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor constant:-60],
        [self.bottomLoadingIndicator.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor constant:-30],
        [self.bottomLoadingIndicator.widthAnchor constraintEqualToConstant:20],
        [self.bottomLoadingIndicator.heightAnchor constraintEqualToConstant:20],
        
        // 加载更多标签约束
        [self.loadingMoreLabel.centerXAnchor constraintEqualToAnchor:self.view.centerXAnchor constant:40],
        [self.loadingMoreLabel.centerYAnchor constraintEqualToAnchor:self.bottomLoadingIndicator.centerYAnchor],
        [self.loadingMoreLabel.widthAnchor constraintEqualToConstant:200],
        [self.loadingMoreLabel.heightAnchor constraintEqualToConstant:20]
    ]];
}

- (void)configureTableView {
    // 设置可访问性
    self.resultsTableView.accessibilityLabel = @"搜索结果列表";
    
    // 监听滚动事件
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(scrollViewDidScroll:)
                                                 name:NSViewBoundsDidChangeNotification
                                               object:self.scrollView.contentView];
    
    // 启用滚动视图的边界变化通知
    [self.scrollView.contentView setPostsBoundsChangedNotifications:YES];
}

- (void)configureEmptyResultsLabel {
    // 设置可访问性
    self.emptyResultsLabel.accessibilityLabel = @"未找到匹配结果";
}

- (void)configureErrorUI {
    // 设置可访问性
    self.errorLabel.accessibilityLabel = @"错误提示";
    self.retryButton.accessibilityLabel = @"重试按钮";
}

#pragma mark - 错误处理

- (void)showError:(NSError *)error {
    self.lastError = error;
    
    // 隐藏其他视图
    self.scrollView.hidden = YES;
    self.emptyResultsLabel.hidden = YES;
    
    // 显示错误信息
    NSString *errorMessage = [self friendlyErrorMessage:error];
    self.errorLabel.stringValue = errorMessage;
    self.errorLabel.hidden = NO;
    self.retryButton.hidden = NO;
    
    NSLog(@"显示错误: %@", errorMessage);
}

- (void)hideError {
    self.errorLabel.hidden = YES;
    self.retryButton.hidden = YES;
    self.lastError = nil;
}

- (NSString *)friendlyErrorMessage:(NSError *)error {
    if (!error) {
        return @"发生未知错误";
    }
    
    // 根据错误类型返回友好的错误消息
    if ([error.domain isEqualToString:NSURLErrorDomain]) {
        switch (error.code) {
            case NSURLErrorNotConnectedToInternet:
            case NSURLErrorNetworkConnectionLost:
                return @"网络连接失败，请检查网络设置";
            case NSURLErrorTimedOut:
                return @"搜索超时，请重试";
            case NSURLErrorCannotFindHost:
            case NSURLErrorCannotConnectToHost:
                return @"服务暂时不可用，请稍后重试";
            default:
                return [NSString stringWithFormat:@"网络错误：%@", error.localizedDescription];
        }
    } else if ([error.domain isEqualToString:@"com.testcodebuddy.searchservice"]) {
        // SearchService的错误
        return error.localizedDescription;
    }
    
    return error.localizedDescription ?: @"发生未知错误";
}

- (void)retrySearch:(id)sender {
    NSLog(@"重试搜索");
    [self hideError];
    [self performSearch:sender];
}

- (void)createSearchUIComponents {
    // 创建搜索框
    self.searchField = [[NSSearchField alloc] initWithFrame:NSMakeRect(20, 0, 400, 30)];
    
    // 创建搜索按钮
    self.searchButton = [[NSButton alloc] initWithFrame:NSMakeRect(430, 0, 80, 30)];
    
    // 创建加载指示器
    self.loadingIndicator = [[NSProgressIndicator alloc] initWithFrame:NSMakeRect(520, 5, 20, 20)];
    
    // 计算位置（距离顶部20像素）
    CGFloat topMargin = 20;
    CGFloat viewHeight = self.view.bounds.size.height;
    CGFloat yPosition = viewHeight - topMargin - 30;
    
    // 设置搜索框位置
    NSRect searchFrame = self.searchField.frame;
    searchFrame.origin.y = yPosition;
    self.searchField.frame = searchFrame;
    
    // 设置搜索按钮位置
    NSRect buttonFrame = self.searchButton.frame;
    buttonFrame.origin.y = yPosition;
    self.searchButton.frame = buttonFrame;
    
    // 设置加载指示器位置
    NSRect indicatorFrame = self.loadingIndicator.frame;
    indicatorFrame.origin.y = yPosition + 5;
    self.loadingIndicator.frame = indicatorFrame;
    
    // 添加到视图
    [self.view addSubview:self.searchField];
    [self.view addSubview:self.searchButton];
    [self.view addSubview:self.loadingIndicator];
    
    // 使用Auto Layout
    self.searchField.translatesAutoresizingMaskIntoConstraints = NO;
    self.searchButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.loadingIndicator.translatesAutoresizingMaskIntoConstraints = NO;
    
    // 添加约束
    [NSLayoutConstraint activateConstraints:@[
        // 搜索框约束
        [self.searchField.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:topMargin],
        [self.searchField.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:20],
        [self.searchField.widthAnchor constraintEqualToConstant:400],
        [self.searchField.heightAnchor constraintEqualToConstant:30],
        
        // 搜索按钮约束
        [self.searchButton.topAnchor constraintEqualToAnchor:self.view.topAnchor constant:topMargin],
        [self.searchButton.leadingAnchor constraintEqualToAnchor:self.searchField.trailingAnchor constant:10],
        [self.searchButton.widthAnchor constraintEqualToConstant:80],
        [self.searchButton.heightAnchor constraintEqualToConstant:30],
        
        // 加载指示器约束
        [self.loadingIndicator.centerYAnchor constraintEqualToAnchor:self.searchButton.centerYAnchor],
        [self.loadingIndicator.leadingAnchor constraintEqualToAnchor:self.searchButton.trailingAnchor constant:10],
        [self.loadingIndicator.widthAnchor constraintEqualToConstant:20],
        [self.loadingIndicator.heightAnchor constraintEqualToConstant:20]
    ]];
}

- (void)configureSearchField {
    // 设置占位符文本
    [[self.searchField cell] setPlaceholderString:@"搜索标题或描述..."];
    
    // 设置代理
    self.searchField.delegate = self;
    
    // 设置搜索框样式
    self.searchField.bezelStyle = NSTextFieldRoundedBezel;
    
    // 启用搜索按钮和取消按钮
    [[self.searchField cell] setSendsWholeSearchString:NO];
    [[self.searchField cell] setSendsSearchStringImmediately:NO];
    
    // 设置可访问性标签
    self.searchField.accessibilityLabel = @"搜索框";
    self.searchField.accessibilityPlaceholderValue = @"搜索标题或描述...";
}

- (void)configureSearchButton {
    // 设置按钮标题
    self.searchButton.title = @"搜索";
    
    // 设置按钮样式
    self.searchButton.bezelStyle = NSBezelStyleRounded;
    
    // 绑定点击事件
    self.searchButton.target = self;
    self.searchButton.action = @selector(performSearch:);
    
    // 设置可访问性标签
    self.searchButton.accessibilityLabel = @"搜索按钮";
}

- (void)configureLoadingIndicator {
    // 设置为旋转样式
    self.loadingIndicator.style = NSProgressIndicatorStyleSpinning;
    
    // 初始隐藏
    self.loadingIndicator.hidden = YES;
    
    // 设置可访问性标签
    self.loadingIndicator.accessibilityLabel = @"正在搜索";
}

#pragma mark - 搜索操作

- (void)performSearch:(id)sender {
    NSString *keyword = self.searchField.stringValue;
    NSLog(@"执行搜索，关键字: %@", keyword);
    
    // 隐藏之前的错误
    [self hideError];
    
    // 取消之前的请求
    [self.searchService cancelAllRequests];
    
    // 显示加载指示器
    [self showLoadingIndicator:YES];
    
    // 重置分页状态
    self.currentPage = 1;
    self.hasMoreData = YES;
    self.isLoadingMore = NO;
    self.totalItems = 0;
    self.totalPages = 0;
    
    // 清空当前结果
    [self.searchResults removeAllObjects];
    [self.resultsTableView reloadData];
    
    // 保存当前关键字
    self.currentKeyword = keyword;
    
    // 添加到搜索历史（非空关键字）
    if (keyword && [keyword length] > 0) {
        [self.searchHistory addSearchKeyword:keyword];
    }
    
    // 调用API搜索
    if (!keyword || [keyword length] == 0) {
        // 空关键字，获取所有内容
        [self fetchAllItemsFromAPI];
    } else {
        // 执行搜索
        [self searchFromAPI:keyword];
    }
}

- (void)searchFromAPI:(NSString *)keyword {
    [self.searchService searchRemotely:keyword
                                  page:self.currentPage
                              pageSize:self.pageSize
                            completion:^(NSArray<ContentItem *> * _Nullable results, NSError * _Nullable error) {
        [self showLoadingIndicator:NO];
        
        if (error) {
            NSLog(@"搜索失败: %@", error.localizedDescription);
            [self showError:error];
            return;
        }
        
        NSLog(@"搜索成功，找到 %lu 个结果", (unsigned long)[results count]);
        
        // 更新结果
        [self.searchResults removeAllObjects];
        [self.searchResults addObjectsFromArray:results];
        
        // 更新分页状态
        // 注意：这里假设API返回的结果数量小于pageSize时表示没有更多数据
        self.hasMoreData = [results count] >= self.pageSize;
        
        // 更新UI
        [self updateResultsUI];
    }];
}

- (void)fetchAllItemsFromAPI {
    [self.searchService fetchAllItemsWithPage:self.currentPage
                                     pageSize:self.pageSize
                                   completion:^(NSArray<ContentItem *> * _Nullable results, NSError * _Nullable error) {
        [self showLoadingIndicator:NO];
        
        if (error) {
            NSLog(@"获取内容失败: %@", error.localizedDescription);
            [self showError:error];
            return;
        }
        
        NSLog(@"获取内容成功，找到 %lu 个结果", (unsigned long)[results count]);
        
        // 更新结果
        [self.searchResults removeAllObjects];
        [self.searchResults addObjectsFromArray:results];
        
        // 更新分页状态
        self.hasMoreData = [results count] >= self.pageSize;
        
        // 更新UI
        [self updateResultsUI];
    }];
}

- (void)updateResultsUI {
    // 刷新表格
    [self.resultsTableView reloadData];
    
    // 显示或隐藏空结果提示
    if ([self.searchResults count] == 0) {
        self.emptyResultsLabel.hidden = NO;
        self.scrollView.hidden = YES;
    } else {
        self.emptyResultsLabel.hidden = YES;
        self.scrollView.hidden = NO;
    }
}

#pragma mark - 滚动加载

- (void)scrollViewDidScroll:(NSNotification *)notification {
    // 检查是否滚动到底部
    NSClipView *clipView = self.scrollView.contentView;
    NSRect visibleRect = clipView.documentVisibleRect;
    NSRect documentRect = clipView.documentRect;
    
    // 计算滚动位置
    CGFloat scrollPosition = visibleRect.origin.y + visibleRect.size.height;
    CGFloat documentHeight = documentRect.size.height;
    
    // 当滚动到距离底部100像素时触发加载更多
    if (scrollPosition >= documentHeight - 100) {
        [self loadMoreIfNeeded];
    }
}

- (void)loadMoreIfNeeded {
    // 检查是否正在加载或没有更多数据
    if (self.isLoadingMore || !self.hasMoreData) {
        return;
    }
    
    // 检查当前结果数量是否达到限制
    NSInteger maxResults = 100; // 最大显示100条结果
    if ([self.searchResults count] >= maxResults) {
        self.hasMoreData = NO;
        NSLog(@"已达到最大结果数量限制: %ld", (long)maxResults);
        return;
    }
    
    NSLog(@"触发加载更多...");
    
    // 标记正在加载
    self.isLoadingMore = YES;
    
    // 显示底部加载指示器
    [self showBottomLoadingIndicator:YES];
    
    // 增加页码
    self.currentPage++;
    
    // 调用API加载更多
    if (!self.currentKeyword || [self.currentKeyword length] == 0) {
        // 获取所有内容的下一页
        [self loadMoreAllItemsFromAPI];
    } else {
        // 搜索结果的下一页
        [self loadMoreSearchResultsFromAPI];
    }
}

- (void)loadMoreSearchResultsFromAPI {
    [self.searchService searchRemotely:self.currentKeyword
                                  page:self.currentPage
                              pageSize:self.pageSize
                            completion:^(NSArray<ContentItem *> * _Nullable results, NSError * _Nullable error) {
        self.isLoadingMore = NO;
        [self showBottomLoadingIndicator:NO];
        
        if (error) {
            NSLog(@"加载更多搜索结果失败: %@", error.localizedDescription);
            // 恢复页码
            self.currentPage--;
            // 不显示错误提示，避免打断用户体验
            return;
        }
        
        NSLog(@"加载了 %lu 条新搜索结果", (unsigned long)[results count]);
        
        if ([results count] > 0) {
            // 追加新数据
            [self.searchResults addObjectsFromArray:results];
            [self.resultsTableView reloadData];
        }
        
        // 更新分页状态
        if ([results count] < self.pageSize) {
            self.hasMoreData = NO;
            NSLog(@"没有更多搜索结果了");
        }
    }];
}

- (void)loadMoreAllItemsFromAPI {
    [self.searchService fetchAllItemsWithPage:self.currentPage
                                     pageSize:self.pageSize
                                   completion:^(NSArray<ContentItem *> * _Nullable results, NSError * _Nullable error) {
        self.isLoadingMore = NO;
        [self showBottomLoadingIndicator:NO];
        
        if (error) {
            NSLog(@"加载更多内容失败: %@", error.localizedDescription);
            // 恢复页码
            self.currentPage--;
            // 不显示错误提示，避免打断用户体验
            return;
        }
        
        NSLog(@"加载了 %lu 条新内容", (unsigned long)[results count]);
        
        if ([results count] > 0) {
            // 追加新数据
            [self.searchResults addObjectsFromArray:results];
            [self.resultsTableView reloadData];
        }
        
        // 更新分页状态
        if ([results count] < self.pageSize) {
            self.hasMoreData = NO;
            NSLog(@"没有更多内容了");
        }
    }];
}

- (void)showBottomLoadingIndicator:(BOOL)show {
    if (show) {
        self.bottomLoadingIndicator.hidden = NO;
        self.loadingMoreLabel.hidden = NO;
        [self.bottomLoadingIndicator startAnimation:nil];
    } else {
        [self.bottomLoadingIndicator stopAnimation:nil];
        self.bottomLoadingIndicator.hidden = YES;
        self.loadingMoreLabel.hidden = YES;
    }
}

- (void)showLoadingIndicator:(BOOL)show {
    if (show) {
        self.loadingIndicator.hidden = NO;
        [self.loadingIndicator startAnimation:nil];
        self.searchButton.enabled = NO;
        self.searchField.enabled = NO;
    } else {
        [self.loadingIndicator stopAnimation:nil];
        self.loadingIndicator.hidden = YES;
        self.searchButton.enabled = YES;
        self.searchField.enabled = YES;
    }
}

#pragma mark - NSSearchFieldDelegate

- (void)controlTextDidChange:(NSNotification *)notification {
    // 文本变化时的处理（使用防抖机制避免频繁搜索）
    NSSearchField *searchField = [notification object];
    if (searchField == self.searchField) {
        NSLog(@"搜索框文本变化: %@", searchField.stringValue);
        
        // 取消之前的定时器
        if (self.debounceTimer) {
            [self.debounceTimer invalidate];
            self.debounceTimer = nil;
        }
        
        // 创建新的定时器，延迟0.5秒后执行搜索
        self.debounceTimer = [NSTimer scheduledTimerWithTimeInterval:0.5
                                                              target:self
                                                            selector:@selector(performDebouncedSearch:)
                                                            userInfo:searchField.stringValue
                                                             repeats:NO];
    }
}

- (void)performDebouncedSearch:(NSTimer *)timer {
    NSString *keyword = timer.userInfo;
    NSLog(@"防抖搜索触发，关键字: %@", keyword);
    
    // 取消之前的请求
    [self.searchService cancelAllRequests];
    
    // 显示加载指示器
    [self showLoadingIndicator:YES];
    
    // 重置分页状态
    self.currentPage = 1;
    self.hasMoreData = YES;
    self.isLoadingMore = NO;
    
    // 清空当前结果
    [self.searchResults removeAllObjects];
    [self.resultsTableView reloadData];
    
    // 保存当前关键字
    self.currentKeyword = keyword;
    
    // 调用API搜索
    if (!keyword || [keyword length] == 0) {
        // 空关键字，获取所有内容
        [self fetchAllItemsFromAPI];
    } else {
        // 执行搜索
        [self searchFromAPI:keyword];
    }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector {
    // 处理回车键
    if (commandSelector == @selector(insertNewline:)) {
        // 取消防抖定时器，立即执行搜索
        if (self.debounceTimer) {
            [self.debounceTimer invalidate];
            self.debounceTimer = nil;
        }
        [self performSearch:control];
        return YES;
    }
    return NO;
}

#pragma mark - NSTableViewDataSource

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView {
    return [self.searchResults count];
}

#pragma mark - NSTableViewDelegate

- (NSView *)tableView:(NSTableView *)tableView viewForTableColumn:(NSTableColumn *)tableColumn row:(NSInteger)row {
    if (row < 0 || row >= [self.searchResults count]) {
        return nil;
    }
    
    ContentItem *item = self.searchResults[row];
    NSString *identifier = tableColumn.identifier;
    
    // 创建或重用cell
    NSTableCellView *cellView = [tableView makeViewWithIdentifier:identifier owner:self];
    if (!cellView) {
        cellView = [[NSTableCellView alloc] initWithFrame:NSMakeRect(0, 0, tableColumn.width, tableView.rowHeight)];
        cellView.identifier = identifier;
        
        // 创建文本字段
        NSTextField *textField = [[NSTextField alloc] initWithFrame:cellView.bounds];
        textField.bordered = NO;
        textField.backgroundColor = [NSColor clearColor];
        textField.editable = NO;
        textField.lineBreakMode = NSLineBreakByTruncatingTail;
        [cellView addSubview:textField];
        cellView.textField = textField;
        
        // 使用Auto Layout
        textField.translatesAutoresizingMaskIntoConstraints = NO;
        [NSLayoutConstraint activateConstraints:@[
            [textField.leadingAnchor constraintEqualToAnchor:cellView.leadingAnchor constant:5],
            [textField.trailingAnchor constraintEqualToAnchor:cellView.trailingAnchor constant:-5],
            [textField.topAnchor constraintEqualToAnchor:cellView.topAnchor constant:5],
            [textField.bottomAnchor constraintEqualToAnchor:cellView.bottomAnchor constant:-5]
        ]];
    }
    
    // 设置内容
    if ([identifier isEqualToString:@"title"]) {
        // 标题列 - 使用高亮
        if (self.currentKeyword && [self.currentKeyword length] > 0) {
            cellView.textField.attributedStringValue = [self.searchService highlightKeyword:self.currentKeyword
                                                                                      inText:item.title];
        } else {
            cellView.textField.stringValue = item.title;
        }
        cellView.textField.font = [NSFont boldSystemFontOfSize:13];
    } else if ([identifier isEqualToString:@"description"]) {
        // 描述列 - 使用高亮
        NSString *description = item.itemDescription ?: @"";
        if (self.currentKeyword && [self.currentKeyword length] > 0) {
            cellView.textField.attributedStringValue = [self.searchService highlightKeyword:self.currentKeyword
                                                                                      inText:description];
        } else {
            cellView.textField.stringValue = description;
        }
        cellView.textField.font = [NSFont systemFontOfSize:12];
        cellView.textField.textColor = [NSColor secondaryLabelColor];
    }
    
    return cellView;
}

- (void)tableViewSelectionDidChange:(NSNotification *)notification {
    NSInteger selectedRow = self.resultsTableView.selectedRow;
    if (selectedRow >= 0 && selectedRow < [self.searchResults count]) {
        ContentItem *selectedItem = self.searchResults[selectedRow];
        NSLog(@"选中项: %@", selectedItem.title);
    }
}

- (void)setRepresentedObject:(id)representedObject {
    [super setRepresentedObject:representedObject];

    // Update the view, if already loaded.
}

@end
