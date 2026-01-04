//
//  SearchHistory.h
//  TestCodeBuddy
//
//  Created on 2026-01-04.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/**
 * SearchHistory 搜索历史管理类
 * 用于保存和管理用户的搜索历史记录
 */
@interface SearchHistory : NSObject

/**
 * 单例实例
 */
+ (instancetype)sharedHistory;

/**
 * 添加搜索记录
 * @param keyword 搜索关键字
 */
- (void)addSearchKeyword:(NSString *)keyword;

/**
 * 获取搜索历史列表
 * @param limit 返回的最大数量，0表示返回全部
 * @return 搜索历史数组（按时间倒序）
 */
- (NSArray<NSString *> *)getSearchHistory:(NSInteger)limit;

/**
 * 清除所有搜索历史
 */
- (void)clearHistory;

/**
 * 删除指定的搜索记录
 * @param keyword 要删除的关键字
 */
- (void)removeKeyword:(NSString *)keyword;

/**
 * 获取搜索历史数量
 * @return 历史记录数量
 */
- (NSInteger)historyCount;

@end

NS_ASSUME_NONNULL_END
