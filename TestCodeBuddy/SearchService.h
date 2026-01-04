//
//  SearchService.h
//  TestCodeBuddy
//
//  Created on 2026-01-04.
//

#import <Foundation/Foundation.h>
#import "ContentItem.h"

NS_ASSUME_NONNULL_BEGIN

/**
 * 搜索结果回调block
 * @param results 搜索结果数组
 * @param error 错误信息（如果有）
 */
typedef void(^SearchCompletionBlock)(NSArray<ContentItem *> * _Nullable results, NSError * _Nullable error);

/**
 * SearchService 搜索服务类
 * 封装搜索相关的业务逻辑，支持本地和远程搜索
 */
@interface SearchService : NSObject

/**
 * 单例实例
 */
+ (instancetype)sharedService;

/**
 * 本地模糊搜索
 * @param keyword 搜索关键字
 * @param items 要搜索的内容项数组
 * @return 匹配的内容项数组
 */
- (NSArray<ContentItem *> *)searchLocally:(NSString *)keyword inItems:(NSArray<ContentItem *> *)items;

/**
 * 多关键字搜索（空格分隔）
 * @param keywords 搜索关键字字符串（可包含多个关键字，用空格分隔）
 * @param items 要搜索的内容项数组
 * @return 匹配的内容项数组
 */
- (NSArray<ContentItem *> *)searchWithMultipleKeywords:(NSString *)keywords inItems:(NSArray<ContentItem *> *)items;

/**
 * 远程搜索（通过API）
 * @param keyword 搜索关键字
 * @param page 页码（从1开始）
 * @param pageSize 每页数量
 * @param completion 完成回调
 */
- (void)searchRemotely:(NSString *)keyword
                  page:(NSInteger)page
              pageSize:(NSInteger)pageSize
            completion:(SearchCompletionBlock)completion;

/**
 * 获取所有内容（通过API）
 * @param page 页码（从1开始）
 * @param pageSize 每页数量
 * @param completion 完成回调
 */
- (void)fetchAllItemsWithPage:(NSInteger)page
                     pageSize:(NSInteger)pageSize
                   completion:(SearchCompletionBlock)completion;

/**
 * 取消所有正在进行的请求
 */
- (void)cancelAllRequests;

/**
 * 转义特殊字符
 * @param keyword 原始关键字
 * @return 转义后的关键字
 */
- (NSString *)escapeSpecialCharacters:(NSString *)keyword;

/**
 * 验证搜索关键字
 * @param keyword 搜索关键字
 * @param error 错误信息输出参数
 * @return YES表示有效，NO表示无效
 */
- (BOOL)validateKeyword:(NSString *)keyword error:(NSError **)error;

/**
 * 高亮搜索关键字
 * @param text 原始文本
 * @param keyword 要高亮的关键字
 * @return 包含高亮标记的属性字符串
 */
- (NSAttributedString *)highlightKeyword:(NSString *)keyword inText:(NSString *)text;

@end

NS_ASSUME_NONNULL_END
