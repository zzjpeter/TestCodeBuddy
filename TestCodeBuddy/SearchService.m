//
//  SearchService.m
//  TestCodeBuddy
//
//  Created on 2026-01-04.
//

#import "SearchService.h"
#import <AppKit/AppKit.h>
#import <Cocoa/Cocoa.h>

static NSString * const kSearchServiceErrorDomain = @"com.testcodebuddy.searchservice";
static NSString * const kAPIBaseURL = @"http://localhost:3000/api";

@interface SearchService ()

// URL会话
@property (nonatomic, strong) NSURLSession *urlSession;

// 搜索缓存
@property (nonatomic, strong) NSCache *searchCache;

// 当前正在进行的任务
@property (nonatomic, strong) NSMutableSet<NSURLSessionDataTask *> *activeTasks;

@end

@implementation SearchService

#pragma mark - 单例

+ (instancetype)sharedService {
    static SearchService *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] init];
    });
    return sharedInstance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        // 配置URL会话
        NSURLSessionConfiguration *config = [NSURLSessionConfiguration defaultSessionConfiguration];
        config.timeoutIntervalForRequest = 10.0;
        config.timeoutIntervalForResource = 10.0;
        _urlSession = [NSURLSession sessionWithConfiguration:config];
        
        // 初始化缓存
        _searchCache = [[NSCache alloc] init];
        _searchCache.countLimit = 50; // 最多缓存50个搜索结果
        
        // 初始化活动任务集合
        _activeTasks = [NSMutableSet set];
    }
    return self;
}

#pragma mark - 本地搜索

- (NSArray<ContentItem *> *)searchLocally:(NSString *)keyword inItems:(NSArray<ContentItem *> *)items {
    if (!keyword || [keyword length] == 0) {
        return items; // 空关键字返回所有内容
    }
    
    // 转义特殊字符
    NSString *escapedKeyword = [self escapeSpecialCharacters:keyword];
    
    // 过滤匹配的项
    NSMutableArray<ContentItem *> *results = [NSMutableArray array];
    for (ContentItem *item in items) {
        if ([item matchesKeyword:escapedKeyword]) {
            [results addObject:item];
        }
    }
    
    return [results copy];
}

- (NSArray<ContentItem *> *)searchWithMultipleKeywords:(NSString *)keywords inItems:(NSArray<ContentItem *> *)items {
    if (!keywords || [keywords length] == 0) {
        return items;
    }
    
    // 分割关键字（按空格）
    NSArray<NSString *> *keywordArray = [keywords componentsSeparatedByCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
    
    // 过滤空字符串
    NSMutableArray<NSString *> *validKeywords = [NSMutableArray array];
    for (NSString *keyword in keywordArray) {
        NSString *trimmed = [keyword stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
        if ([trimmed length] > 0) {
            [validKeywords addObject:trimmed];
        }
    }
    
    if ([validKeywords count] == 0) {
        return items;
    }
    
    // 使用NSSet避免重复
    NSMutableSet<ContentItem *> *resultSet = [NSMutableSet set];
    
    // 对每个关键字进行搜索
    for (NSString *keyword in validKeywords) {
        NSArray<ContentItem *> *keywordResults = [self searchLocally:keyword inItems:items];
        [resultSet addObjectsFromArray:keywordResults];
    }
    
    return [resultSet allObjects];
}

#pragma mark - 远程搜索

- (void)searchRemotely:(NSString *)keyword
                  page:(NSInteger)page
              pageSize:(NSInteger)pageSize
            completion:(SearchCompletionBlock)completion {
    
    // 验证关键字
    NSError *validationError = nil;
    if (![self validateKeyword:keyword error:&validationError]) {
        if (completion) {
            completion(nil, validationError);
        }
        return;
    }
    
    // 检查缓存
    NSString *cacheKey = [NSString stringWithFormat:@"%@_%ld_%ld", keyword, (long)page, (long)pageSize];
    NSArray *cachedResults = [self.searchCache objectForKey:cacheKey];
    if (cachedResults) {
        NSLog(@"使用缓存的搜索结果: %@", cacheKey);
        if (completion) {
            completion(cachedResults, nil);
        }
        return;
    }
    
    // 构建URL
    NSString *urlString = [NSString stringWithFormat:@"%@/search?keyword=%@&page=%ld&pageSize=%ld",
                          kAPIBaseURL,
                          [self urlEncode:keyword],
                          (long)page,
                          (long)pageSize];
    
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        NSError *error = [NSError errorWithDomain:kSearchServiceErrorDomain
                                             code:1001
                                         userInfo:@{NSLocalizedDescriptionKey: @"无效的URL"}];
        if (completion) {
            completion(nil, error);
        }
        return;
    }
    
    // 创建请求
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"GET";
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    
    // 发送请求
    __block NSURLSessionDataTask *task = nil;
    task = [self.urlSession dataTaskWithRequest:request
                                                     completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        // 从活动任务集合中移除
        @synchronized(self.activeTasks) {
            [self.activeTasks removeObject:task];
        }
        
        if (error) {
            // 检查是否是取消错误
            if (error.code == NSURLErrorCancelled) {
                NSLog(@"搜索请求已取消");
                return;
            }
            
            NSLog(@"搜索请求失败: %@", error.localizedDescription);
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(nil, error);
                });
            }
            return;
        }
        
        NSHTTPURLResponse *httpResponse = (NSHTTPURLResponse *)response;
        if (httpResponse.statusCode != 200) {
            NSError *httpError = [NSError errorWithDomain:kSearchServiceErrorDomain
                                                     code:httpResponse.statusCode
                                                 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"服务器返回错误: %ld", (long)httpResponse.statusCode]}];
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(nil, httpError);
                });
            }
            return;
        }
        
        // 解析JSON
        NSError *jsonError = nil;
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (jsonError) {
            NSLog(@"JSON解析失败: %@", jsonError.localizedDescription);
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(nil, jsonError);
                });
            }
            return;
        }
        
        // 检查API响应格式
        NSDictionary *dataDict = json[@"data"];
        NSArray *resultsArray = dataDict ? dataDict[@"results"] : json[@"results"];
        
        if (!resultsArray) {
            NSError *formatError = [NSError errorWithDomain:kSearchServiceErrorDomain
                                                       code:1002
                                                   userInfo:@{NSLocalizedDescriptionKey: @"API响应格式错误"}];
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(nil, formatError);
                });
            }
            return;
        }
        
        // 转换为ContentItem数组
        NSMutableArray<ContentItem *> *items = [NSMutableArray array];
        for (NSDictionary *itemDict in resultsArray) {
            ContentItem *item = [ContentItem itemFromDictionary:itemDict];
            if (item) {
                [items addObject:item];
            }
        }
        
        // 缓存结果
        [self.searchCache setObject:[items copy] forKey:cacheKey];
        
        // 回调
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion([items copy], nil);
            });
        }
    }];
    
    // 添加到活动任务集合
    @synchronized(self.activeTasks) {
        [self.activeTasks addObject:task];
    }
    
    [task resume];
}

- (void)fetchAllItemsWithPage:(NSInteger)page
                     pageSize:(NSInteger)pageSize
                   completion:(SearchCompletionBlock)completion {
    
    // 检查缓存
    NSString *cacheKey = [NSString stringWithFormat:@"all_%ld_%ld", (long)page, (long)pageSize];
    NSArray *cachedResults = [self.searchCache objectForKey:cacheKey];
    if (cachedResults) {
        NSLog(@"使用缓存的所有内容: %@", cacheKey);
        if (completion) {
            completion(cachedResults, nil);
        }
        return;
    }
    
    // 构建URL
    NSString *urlString = [NSString stringWithFormat:@"%@/items?page=%ld&pageSize=%ld",
                          kAPIBaseURL,
                          (long)page,
                          (long)pageSize];
    
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) {
        NSError *error = [NSError errorWithDomain:kSearchServiceErrorDomain
                                             code:1001
                                         userInfo:@{NSLocalizedDescriptionKey: @"无效的URL"}];
        if (completion) {
            completion(nil, error);
        }
        return;
    }
    
    // 创建请求
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url];
    request.HTTPMethod = @"GET";
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    
    // 发送请求
    __block NSURLSessionDataTask *task = nil;
    task = [self.urlSession dataTaskWithRequest:request
                                                     completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
        // 从活动任务集合中移除
        @synchronized(self.activeTasks) {
            [self.activeTasks removeObject:task];
        }
        
        if (error) {
            // 检查是否是取消错误
            if (error.code == NSURLErrorCancelled) {
                NSLog(@"获取内容请求已取消");
                return;
            }
            
            NSLog(@"获取内容请求失败: %@", error.localizedDescription);
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(nil, error);
                });
            }
            return;
        }
        
        NSHTTPURLResponse *httpResponse = (NSHTTPURLResponse *)response;
        if (httpResponse.statusCode != 200) {
            NSError *httpError = [NSError errorWithDomain:kSearchServiceErrorDomain
                                                     code:httpResponse.statusCode
                                                 userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"服务器返回错误: %ld", (long)httpResponse.statusCode]}];
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(nil, httpError);
                });
            }
            return;
        }
        
        // 解析JSON
        NSError *jsonError = nil;
        NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&jsonError];
        if (jsonError) {
            NSLog(@"JSON解析失败: %@", jsonError.localizedDescription);
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(nil, jsonError);
                });
            }
            return;
        }
        
        // 检查API响应格式
        NSDictionary *dataDict = json[@"data"];
        NSArray *resultsArray = dataDict ? dataDict[@"results"] : json[@"results"];
        
        if (!resultsArray) {
            NSError *formatError = [NSError errorWithDomain:kSearchServiceErrorDomain
                                                       code:1002
                                                   userInfo:@{NSLocalizedDescriptionKey: @"API响应格式错误"}];
            if (completion) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    completion(nil, formatError);
                });
            }
            return;
        }
        
        // 转换为ContentItem数组
        NSMutableArray<ContentItem *> *items = [NSMutableArray array];
        for (NSDictionary *itemDict in resultsArray) {
            ContentItem *item = [ContentItem itemFromDictionary:itemDict];
            if (item) {
                [items addObject:item];
            }
        }
        
        // 缓存结果
        [self.searchCache setObject:[items copy] forKey:cacheKey];
        
        // 回调
        if (completion) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion([items copy], nil);
            });
        }
    }];
    
    // 添加到活动任务集合
    @synchronized(self.activeTasks) {
        [self.activeTasks addObject:task];
    }
    
    [task resume];
}

- (void)cancelAllRequests {
    @synchronized(self.activeTasks) {
        NSLog(@"取消 %lu 个正在进行的请求", (unsigned long)[self.activeTasks count]);
        for (NSURLSessionDataTask *task in self.activeTasks) {
            [task cancel];
        }
        [self.activeTasks removeAllObjects];
    }
}

#pragma mark - 辅助方法

- (NSString *)escapeSpecialCharacters:(NSString *)keyword {
    if (!keyword) {
        return @"";
    }
    
    // 转义正则表达式特殊字符
    NSString *escaped = keyword;
    NSArray *specialChars = @[@"\\", @".", @"*", @"+", @"?", @"^", @"$", @"[", @"]", @"{", @"}", @"(", @")", @"|"];
    
    for (NSString *specialChar in specialChars) {
        escaped = [escaped stringByReplacingOccurrencesOfString:specialChar
                                                     withString:[NSString stringWithFormat:@"\\%@", specialChar]];
    }
    
    return escaped;
}

- (BOOL)validateKeyword:(NSString *)keyword error:(NSError **)error {
    // 检查是否为空
    if (!keyword || [keyword length] == 0) {
        if (error) {
            *error = [NSError errorWithDomain:kSearchServiceErrorDomain
                                         code:2001
                                     userInfo:@{NSLocalizedDescriptionKey: @"搜索关键字不能为空"}];
        }
        return NO;
    }
    
    // 检查长度（最大100字符）
    if ([keyword length] > 100) {
        if (error) {
            *error = [NSError errorWithDomain:kSearchServiceErrorDomain
                                         code:2002
                                     userInfo:@{NSLocalizedDescriptionKey: @"搜索关键字过长（最大100字符）"}];
        }
        return NO;
    }
    
    // 检查是否只包含空白字符
    NSString *trimmed = [keyword stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if ([trimmed length] == 0) {
        if (error) {
            *error = [NSError errorWithDomain:kSearchServiceErrorDomain
                                         code:2003
                                     userInfo:@{NSLocalizedDescriptionKey: @"搜索关键字不能只包含空白字符"}];
        }
        return NO;
    }
    
    return YES;
}

- (NSString *)urlEncode:(NSString *)string {
    NSCharacterSet *allowedCharacters = [NSCharacterSet URLQueryAllowedCharacterSet];
    return [string stringByAddingPercentEncodingWithAllowedCharacters:allowedCharacters];
}

- (NSAttributedString *)highlightKeyword:(NSString *)keyword inText:(NSString *)text {
    if (!keyword || [keyword length] == 0 || !text || [text length] == 0) {
        return [[NSAttributedString alloc] initWithString:text ?: @""];
    }
    
    NSMutableAttributedString *attributedString = [[NSMutableAttributedString alloc] initWithString:text];
    
    // 设置默认属性
    [attributedString addAttribute:NSFontAttributeName
                             value:[NSFont systemFontOfSize:13]
                             range:NSMakeRange(0, text.length)];
    
    // 查找并高亮关键字（不区分大小写）
    NSString *lowercaseText = [text lowercaseString];
    NSString *lowercaseKeyword = [keyword lowercaseString];
    
    NSRange searchRange = NSMakeRange(0, text.length);
    NSRange foundRange;
    
    while (searchRange.location < text.length) {
        foundRange = [lowercaseText rangeOfString:lowercaseKeyword options:0 range:searchRange];
        
        if (foundRange.location == NSNotFound) {
            break;
        }
        
        // 高亮找到的关键字
        [attributedString addAttribute:NSBackgroundColorAttributeName
                                 value:[NSColor yellowColor]
                                 range:foundRange];
        [attributedString addAttribute:NSForegroundColorAttributeName
                                 value:[NSColor blackColor]
                                 range:foundRange];
        
        // 更新搜索范围
        searchRange.location = foundRange.location + foundRange.length;
        searchRange.length = text.length - searchRange.location;
    }
    
    return [attributedString copy];
}

@end
