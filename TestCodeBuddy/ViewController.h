//
//  ViewController.h
//  TestCodeBuddy
//
//  Created by 朱志佳 on 2026/1/4.
//

#import <Cocoa/Cocoa.h>

@interface ViewController : NSViewController

// 搜索框控件
@property (nonatomic, strong) IBOutlet NSSearchField *searchField;

// 搜索按钮
@property (nonatomic, strong) IBOutlet NSButton *searchButton;

// 加载指示器
@property (nonatomic, strong) IBOutlet NSProgressIndicator *loadingIndicator;

// 搜索结果表格视图
@property (nonatomic, strong) IBOutlet NSTableView *resultsTableView;

// 滚动视图（包含表格视图）
@property (nonatomic, strong) IBOutlet NSScrollView *scrollView;

// 空结果提示视图
@property (nonatomic, strong) IBOutlet NSTextField *emptyResultsLabel;

// 错误提示视图
@property (nonatomic, strong) IBOutlet NSTextField *errorLabel;

// 重试按钮
@property (nonatomic, strong) IBOutlet NSButton *retryButton;

@end

