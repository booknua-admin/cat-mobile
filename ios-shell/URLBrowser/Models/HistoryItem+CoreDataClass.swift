//
//  HistoryItem+CoreDataClass.swift
//  URLBrowser
//
//  Core Data实体类 - HistoryItem
//  历史记录项的核心数据模型类
//

import Foundation
import CoreData

@objc(HistoryItem)
public class HistoryItem: NSManagedObject {
    
    // MARK: - 便利初始化方法
    /**
     * 便利初始化方法，创建新的历史记录项
     * @param context: Core Data管理对象上下文
     * @param url: 网址字符串
     * @param title: 网页标题
     * @param timestamp: 访问时间戳，默认为当前时间
     */
    convenience init(context: NSManagedObjectContext, url: String, title: String, timestamp: Date = Date()) {
        self.init(context: context)
        self.url = url
        self.title = title
        self.timestamp = timestamp
    }
    
    // MARK: - 计算属性
    /**
     * 获取格式化的时间字符串
     * @return 格式化后的时间字符串
     */
    var formattedTimestamp: String {
        guard let timestamp = self.timestamp else {
            return "Unknown time"
        }
        
        let formatter = DateFormatter()
        let calendar = Calendar.current
        
        if calendar.isDateInToday(timestamp) {
            formatter.timeStyle = .short
            return "Today " + formatter.string(from: timestamp)
        } else if calendar.isDateInYesterday(timestamp) {
            formatter.timeStyle = .short
            return "Yesterday " + formatter.string(from: timestamp)
        } else {
            formatter.dateStyle = .short
            formatter.timeStyle = .short
            return formatter.string(from: timestamp)
        }
    }
    
    /**
     * 获取显示用的标题
     * 如果title为空，则使用URL作为标题
     * @return 显示用的标题字符串
     */
    var displayTitle: String {
        if let title = self.title, !title.isEmpty {
            return title
        }
        return self.url ?? "Unknown URL"
    }
    
    /**
     * 获取域名
     * 从URL中提取域名部分
     * @return 域名字符串，如果无法提取则返回完整URL
     */
    var domain: String {
        guard let urlString = self.url,
              let url = URL(string: urlString),
              let host = url.host else {
            return self.url ?? "Unknown domain"
        }
        return host
    }
    
    /**
     * 检查是否为HTTPS连接
     * @return 是否为安全连接
     */
    var isSecure: Bool {
        guard let urlString = self.url,
              let url = URL(string: urlString) else {
            return false
        }
        return url.scheme?.lowercased() == "https"
    }
    
    // MARK: - 实例方法
    /**
     * 更新访问时间戳为当前时间
     */
    func updateTimestamp() {
        self.timestamp = Date()
    }
    
    /**
     * 检查URL是否有效
     * @return URL是否有效
     */
    func isValidURL() -> Bool {
        guard let urlString = self.url,
              let _ = URL(string: urlString) else {
            return false
        }
        return true
    }
    
    /**
     * 获取URL对象
     * @return URL对象，如果URL字符串无效则返回nil
     */
    func getURL() -> URL? {
        guard let urlString = self.url else {
            return nil
        }
        return URL(string: urlString)
    }
    
    // MARK: - 类方法
    
    /**
     * 获取按时间排序的获取请求
     * @param ascending: 是否升序排列，默认为false（降序）
     * @return 配置好的NSFetchRequest
     */
    class func fetchRequestSortedByTime(ascending: Bool = false) -> NSFetchRequest<HistoryItem> {
        let request = fetchRequest()
        let sortDescriptor = NSSortDescriptor(key: "timestamp", ascending: ascending)
        request.sortDescriptors = [sortDescriptor]
        return request
    }
    
    /**
     * 获取指定URL的获取请求
     * @param url: 要查找的URL字符串
     * @return 配置好的NSFetchRequest
     */
    class func fetchRequest(for url: String) -> NSFetchRequest<HistoryItem> {
        let request = fetchRequest()
        request.predicate = NSPredicate(format: "url == %@", url)
        return request
    }
    
    /**
     * 获取搜索请求
     * @param searchText: 搜索关键词
     * @return 配置好的NSFetchRequest
     */
    class func searchFetchRequest(with searchText: String) -> NSFetchRequest<HistoryItem> {
        let request = fetchRequestSortedByTime()
        let urlPredicate = NSPredicate(format: "url CONTAINS[cd] %@", searchText)
        let titlePredicate = NSPredicate(format: "title CONTAINS[cd] %@", searchText)
        request.predicate = NSCompoundPredicate(orPredicateWithSubpredicates: [urlPredicate, titlePredicate])
        return request
    }
}

// MARK: - Identifiable协议支持
// objectID作为唯一标识符（NSManagedObject已自动遵循Identifiable协议）