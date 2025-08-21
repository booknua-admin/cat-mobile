//
//  HistoryManager.swift
//  URLBrowser
//
//  历史记录管理器，负责Core Data操作
//

import Foundation
import CoreData
import UIKit

class HistoryManager {
    
    // MARK: - 单例模式
    static let shared = HistoryManager()
    
    private init() {}
    
    // MARK: - Core Data上下文
    /**
     * 获取Core Data管理对象上下文
     * @return NSManagedObjectContext实例
     */
    private var context: NSManagedObjectContext {
        guard let appDelegate = UIApplication.shared.delegate as? AppDelegate else {
            fatalError("Unable to get AppDelegate")
        }
        return appDelegate.persistentContainer.viewContext
    }
    
    // MARK: - 保存历史记录
    /**
     * 保存新的历史记录项
     * @param url: 网址字符串
     * @param title: 网页标题
     */
    func saveHistoryItem(url: String, title: String) {
        // 检查是否已存在相同URL的记录
        if let existingItem = fetchHistoryItem(by: url) {
            // 更新现有记录的时间戳
            existingItem.timestamp = Date()
        } else {
            // 创建新的历史记录项
            let historyItem = HistoryItem(context: context)
            historyItem.url = url
            historyItem.title = title
            historyItem.timestamp = Date()
        }
        
        // 保存上下文
        saveContext()
    }
    
    // MARK: - 获取历史记录
    /**
     * 获取所有历史记录项，按时间倒序排列
     * @return 历史记录项数组
     */
    func fetchHistoryItems() -> [HistoryItem] {
        let request: NSFetchRequest<HistoryItem> = HistoryItem.fetchRequest()
        
        // 按时间戳倒序排列
        let sortDescriptor = NSSortDescriptor(key: "timestamp", ascending: false)
        request.sortDescriptors = [sortDescriptor]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Failed to fetch history items: \(error)")
            return []
        }
    }
    
    /**
     * 根据URL获取特定的历史记录项
     * @param url: 要查找的URL字符串
     * @return 匹配的历史记录项，如果不存在则返回nil
     */
    func fetchHistoryItem(by url: String) -> HistoryItem? {
        let request: NSFetchRequest<HistoryItem> = HistoryItem.fetchRequest()
        request.predicate = NSPredicate(format: "url == %@", url)
        request.fetchLimit = 1
        
        do {
            let results = try context.fetch(request)
            return results.first
        } catch {
            print("Failed to find history item: \(error)")
            return nil
        }
    }
    
    // MARK: - 删除历史记录
    /**
     * 删除指定的历史记录项
     * @param historyItem: 要删除的历史记录项
     */
    func deleteHistoryItem(_ historyItem: HistoryItem) {
        context.delete(historyItem)
        saveContext()
    }
    
    /**
     * 删除所有历史记录
     */
    func deleteAllHistoryItems() {
        let request: NSFetchRequest<NSFetchRequestResult> = HistoryItem.fetchRequest()
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
        
        do {
            try context.execute(deleteRequest)
            saveContext()
        } catch {
            print("Failed to delete all history items: \(error)")
        }
    }
    
    /**
     * 删除指定天数之前的历史记录
     * @param days: 保留最近多少天的记录
     */
    func deleteHistoryItemsOlderThan(days: Int) {
        let calendar = Calendar.current
        guard let cutoffDate = calendar.date(byAdding: .day, value: -days, to: Date()) else {
            return
        }
        
        let request: NSFetchRequest<NSFetchRequestResult> = HistoryItem.fetchRequest()
        request.predicate = NSPredicate(format: "timestamp < %@", cutoffDate as NSDate)
        
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
        
        do {
            try context.execute(deleteRequest)
            saveContext()
        } catch {
            print("Failed to delete expired history items: \(error)")
        }
    }
    
    // MARK: - 搜索历史记录
    /**
     * 根据关键词搜索历史记录
     * @param keyword: 搜索关键词
     * @return 匹配的历史记录项数组
     */
    func searchHistoryItems(with keyword: String) -> [HistoryItem] {
        let request: NSFetchRequest<HistoryItem> = HistoryItem.fetchRequest()
        
        // 在URL和标题中搜索关键词
        let urlPredicate = NSPredicate(format: "url CONTAINS[cd] %@", keyword)
        let titlePredicate = NSPredicate(format: "title CONTAINS[cd] %@", keyword)
        request.predicate = NSCompoundPredicate(orPredicateWithSubpredicates: [urlPredicate, titlePredicate])
        
        // 按时间戳倒序排列
        let sortDescriptor = NSSortDescriptor(key: "timestamp", ascending: false)
        request.sortDescriptors = [sortDescriptor]
        
        do {
            return try context.fetch(request)
        } catch {
            print("Failed to search history items: \(error)")
            return []
        }
    }
    
    // MARK: - 统计信息
    /**
     * 获取历史记录总数
     * @return 历史记录项的总数
     */
    func getHistoryItemsCount() -> Int {
        let request: NSFetchRequest<HistoryItem> = HistoryItem.fetchRequest()
        
        do {
            return try context.count(for: request)
        } catch {
            print("Failed to get history items count: \(error)")
            return 0
        }
    }
    
    // MARK: - 私有方法
    /**
     * 保存Core Data上下文
     * 将内存中的更改持久化到存储
     */
    private func saveContext() {
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                print("Failed to save Core Data context: \(error)")
            }
        }
    }
}