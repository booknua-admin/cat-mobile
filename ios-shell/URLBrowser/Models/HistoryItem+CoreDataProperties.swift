//
//  HistoryItem+CoreDataProperties.swift
//  URLBrowser
//
//  Core Data属性定义 - HistoryItem
//  历史记录项的属性定义文件
//

import Foundation
import CoreData

extension HistoryItem {

    /**
     * 获取HistoryItem实体的获取请求
     * @return 配置好的NSFetchRequest<HistoryItem>
     */
    @nonobjc public class func fetchRequest() -> NSFetchRequest<HistoryItem> {
        return NSFetchRequest<HistoryItem>(entityName: "HistoryItem")
    }

    /**
     * 访问时间戳
     * 记录用户访问该URL的时间
     */
    @NSManaged public var timestamp: Date?

    /**
     * 网页标题
     * 存储网页的标题信息，可能为空
     */
    @NSManaged public var title: String?

    /**
     * 网址URL
     * 存储完整的URL字符串
     */
    @NSManaged public var url: String?

}

// MARK: - Identifiable协议支持
// NSManagedObject已自动遵循Identifiable协议