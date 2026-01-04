//
//  ContentItem.m
//  TestCodeBuddy
//
//  Created on 2026-01-04.
//

#import "ContentItem.h"

// 常量定义
static const NSInteger kMaxTitleLength = 200;
static const NSInteger kMaxDescriptionLength = 1000;
static NSString * const kErrorDomain = @"com.testcodebuddy.contentitem";

@implementation ContentItem

#pragma mark - 初始化方法

- (instancetype)init {
    self = [super init];
    if (self) {
        _itemId = [[NSUUID UUID] UUIDString];
        _createdAt = [NSDate date];
        _updatedAt = [NSDate date];
    }
    return self;
}

- (instancetype)initWithId:(NSString *)itemId
                     title:(NSString *)title
               description:(NSString *)description {
    self = [super init];
    if (self) {
        _itemId = itemId ?: [[NSUUID UUID] UUIDString];
        _title = title;
        _itemDescription = description;
        _createdAt = [NSDate date];
        _updatedAt = [NSDate date];
    }
    return self;
}

#pragma mark - 验证方法

- (BOOL)validateWithError:(NSError **)error {
    // 验证标题不为空
    if (!self.title || [self.title length] == 0) {
        if (error) {
            *error = [NSError errorWithDomain:kErrorDomain
                                         code:1001
                                     userInfo:@{NSLocalizedDescriptionKey: @"标题不能为空"}];
        }
        return NO;
    }
    
    // 验证标题长度
    if ([self.title length] > kMaxTitleLength) {
        if (error) {
            *error = [NSError errorWithDomain:kErrorDomain
                                         code:1002
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"标题长度不能超过%ld个字符", (long)kMaxTitleLength]}];
        }
        return NO;
    }
    
    // 验证描述长度（如果存在）
    if (self.itemDescription && [self.itemDescription length] > kMaxDescriptionLength) {
        if (error) {
            *error = [NSError errorWithDomain:kErrorDomain
                                         code:1003
                                     userInfo:@{NSLocalizedDescriptionKey: [NSString stringWithFormat:@"描述长度不能超过%ld个字符", (long)kMaxDescriptionLength]}];
        }
        return NO;
    }
    
    return YES;
}

#pragma mark - 搜索匹配方法

- (BOOL)matchesKeyword:(NSString *)keyword {
    if (!keyword || [keyword length] == 0) {
        return YES; // 空关键字匹配所有内容
    }
    
    // 不区分大小写的模糊匹配
    NSString *lowercaseKeyword = [keyword lowercaseString];
    
    // 在标题中搜索
    if (self.title) {
        NSString *lowercaseTitle = [self.title lowercaseString];
        if ([lowercaseTitle rangeOfString:lowercaseKeyword].location != NSNotFound) {
            return YES;
        }
    }
    
    // 在描述中搜索
    if (self.itemDescription) {
        NSString *lowercaseDescription = [self.itemDescription lowercaseString];
        if ([lowercaseDescription rangeOfString:lowercaseKeyword].location != NSNotFound) {
            return YES;
        }
    }
    
    return NO;
}

#pragma mark - 字典转换方法

+ (instancetype)itemFromDictionary:(NSDictionary *)dictionary {
    if (!dictionary) {
        return nil;
    }
    
    NSString *itemId = dictionary[@"id"] ?: dictionary[@"itemId"];
    NSString *title = dictionary[@"title"];
    NSString *description = dictionary[@"description"] ?: dictionary[@"itemDescription"];
    
    ContentItem *item = [[ContentItem alloc] initWithId:itemId
                                                  title:title
                                            description:description];
    
    // 解析日期
    if (dictionary[@"createdAt"]) {
        if ([dictionary[@"createdAt"] isKindOfClass:[NSDate class]]) {
            item.createdAt = dictionary[@"createdAt"];
        } else if ([dictionary[@"createdAt"] isKindOfClass:[NSString class]]) {
            item.createdAt = [self dateFromString:dictionary[@"createdAt"]];
        }
    }
    
    if (dictionary[@"updatedAt"]) {
        if ([dictionary[@"updatedAt"] isKindOfClass:[NSDate class]]) {
            item.updatedAt = dictionary[@"updatedAt"];
        } else if ([dictionary[@"updatedAt"] isKindOfClass:[NSString class]]) {
            item.updatedAt = [self dateFromString:dictionary[@"updatedAt"]];
        }
    }
    
    return item;
}

- (NSDictionary *)toDictionary {
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    
    if (self.itemId) {
        dict[@"id"] = self.itemId;
    }
    
    if (self.title) {
        dict[@"title"] = self.title;
    }
    
    if (self.itemDescription) {
        dict[@"description"] = self.itemDescription;
    }
    
    if (self.createdAt) {
        dict[@"createdAt"] = [self.class stringFromDate:self.createdAt];
    }
    
    if (self.updatedAt) {
        dict[@"updatedAt"] = [self.class stringFromDate:self.updatedAt];
    }
    
    return [dict copy];
}

#pragma mark - 日期转换辅助方法

+ (NSDate *)dateFromString:(NSString *)dateString {
    static NSDateFormatter *formatter = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        formatter = [[NSDateFormatter alloc] init];
        formatter.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'";
        formatter.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    });
    
    return [formatter dateFromString:dateString];
}

+ (NSString *)stringFromDate:(NSDate *)date {
    static NSDateFormatter *formatter = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        formatter = [[NSDateFormatter alloc] init];
        formatter.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'";
        formatter.timeZone = [NSTimeZone timeZoneWithAbbreviation:@"UTC"];
    });
    
    return [formatter stringFromDate:date];
}

#pragma mark - NSObject方法重写

- (NSString *)description {
    return [NSString stringWithFormat:@"<ContentItem: %p> id=%@, title=%@, description=%@",
            self, self.itemId, self.title, self.itemDescription];
}

- (BOOL)isEqual:(id)object {
    if (self == object) {
        return YES;
    }
    
    if (![object isKindOfClass:[ContentItem class]]) {
        return NO;
    }
    
    ContentItem *other = (ContentItem *)object;
    return [self.itemId isEqualToString:other.itemId];
}

- (NSUInteger)hash {
    return [self.itemId hash];
}

@end
