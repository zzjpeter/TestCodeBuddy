//
//  SearchHistory.m
//  TestCodeBuddy
//
//  Created on 2026-01-04.
//

#import "SearchHistory.h"

static NSString * const kSearchHistoryKey = @"SearchHistoryKey";
static NSInteger const kMaxHistoryCount = 20; // 最多保存20条历史记录

@interface SearchHistory ()

// 搜索历史数组
@property (nonatomic, strong) NSMutableArray<NSString *> *historyList;

// UserDefaults
@property (nonatomic, strong) NSUserDefaults *userDefaults;

@end

@implementation SearchHistory

#pragma mark - 单例

+ (instancetype)sharedHistory {
    static SearchHistory *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _userDefaults = [NSUserDefaults standardUserDefaults];
        [self loadHistory];
    }
    return self;
}

#pragma mark - 加载和保存

- (void)loadHistory {
    NSArray *savedHistory = [self.userDefaults arrayForKey:kSearchHistoryKey];
    if (savedHistory) {
        self.historyList = [savedHistory mutableCopy];
    } else {
        self.historyList = [NSMutableArray array];
    }
    NSLog(@"加载搜索历史: %lu条", (unsigned long)[self.historyList count]);
}

- (void)saveHistory {
    [self.userDefaults setObject:[self.historyList copy] forKey:kSearchHistoryKey];
    [self.userDefaults synchronize];
    NSLog(@"保存搜索历史: %lu条", (unsigned long)[self.historyList count]);
}

#pragma mark - 公共方法

- (void)addSearchKeyword:(NSString *)keyword {
    if (!keyword || [keyword length] == 0) {
        return;
    }
    
    // 去除首尾空格
    NSString *trimmedKeyword = [keyword stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([trimmedKeyword length] == 0) {
        return;
    }
    
    // 如果已存在，先删除旧的
    [self.historyList removeObject:trimmedKeyword];
    
    // 添加到开头
    [self.historyList insertObject:trimmedKeyword atIndex:0];
    
    // 限制历史记录数量
    if ([self.historyList count] > kMaxHistoryCount) {
        [self.historyList removeObjectsInRange:NSMakeRange(kMaxHistoryCount, [self.historyList count] - kMaxHistoryCount)];
    }
    
    // 保存到UserDefaults
    [self saveHistory];
    
    NSLog(@"添加搜索历史: %@", trimmedKeyword);
}

- (NSArray<NSString *> *)getSearchHistory:(NSInteger)limit {
    if (limit <= 0 || limit >= [self.historyList count]) {
        return [self.historyList copy];
    }
    
    return [self.historyList subarrayWithRange:NSMakeRange(0, limit)];
}

- (void)clearHistory {
    [self.historyList removeAllObjects];
    [self saveHistory];
    NSLog(@"清除所有搜索历史");
}

- (void)removeKeyword:(NSString *)keyword {
    if (!keyword) {
        return;
    }
    
    [self.historyList removeObject:keyword];
    [self saveHistory];
    NSLog(@"删除搜索历史: %@", keyword);
}

- (NSInteger)historyCount {
    return [self.historyList count];
}

@end
