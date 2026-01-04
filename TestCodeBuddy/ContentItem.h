//
//  ContentItem.h
//  TestCodeBuddy
//
//  Created on 2026-01-04.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * ContentItem 数据模型类
 * 用于表示可搜索的内容项，包含标题、描述等信息
 */
@interface ContentItem : NSObject

/// 唯一标识符
@property (nonatomic, strong) NSString *itemId;

/// 标题（必填，最大200字符）
@property (nonatomic, strong) NSString *title;

/// 描述（可选，最大1000字符）
@property (nonatomic, strong, nullable) NSString *itemDescription;

/// 创建时间
@property (nonatomic, strong) NSDate *createdAt;

/// 更新时间
@property (nonatomic, strong) NSDate *updatedAt;

/**
 * 初始化方法
 * @param itemId 唯一标识符
 * @param title 标题
 * @param description 描述
 * @return ContentItem实例
 */
- (instancetype)initWithId:(NSString *)itemId
                     title:(NSString *)title
               description:(nullable NSString *)description;

/**
 * 验证数据有效性
 * @param error 错误信息输出参数
 * @return YES表示数据有效，NO表示数据无效
 */
- (BOOL)validateWithError:(NSError **)error;

/**
 * 判断是否匹配搜索关键字
 * @param keyword 搜索关键字
 * @return YES表示匹配，NO表示不匹配
 */
- (BOOL)matchesKeyword:(NSString *)keyword;

/**
 * 从字典创建ContentItem实例
 * @param dictionary 包含数据的字典
 * @return ContentItem实例
 */
+ (instancetype)itemFromDictionary:(NSDictionary *)dictionary;

/**
 * 转换为字典
 * @return 包含所有字段的字典
 */
- (NSDictionary *)toDictionary;

@end

NS_ASSUME_NONNULL_END
