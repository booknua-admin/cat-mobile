//
//  URLValidator.swift
//  URLBrowser
//
//  URL验证和格式化工具类
//

import Foundation

class URLValidator {
    
    // MARK: - URL验证和格式化
    /**
     * 验证并格式化URL字符串
     * @param urlString: 输入的URL字符串
     * @return 格式化后的有效URL，如果无效则返回nil
     */
    static func validateAndFormatURL(_ urlString: String) -> URL? {
        // 去除首尾空格
        let trimmedString = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // 检查是否为空
        guard !trimmedString.isEmpty else {
            return nil
        }
        
        // 尝试直接创建URL
        if let url = URL(string: trimmedString), isValidURL(url) {
            return url
        }
        
        // 如果没有协议前缀，添加https://
        let formattedString = addProtocolIfNeeded(trimmedString)
        
        // 再次尝试创建URL
        if let url = URL(string: formattedString), isValidURL(url) {
            return url
        }
        
        return nil
    }
    
    /**
     * 检查URL是否有效
     * @param url: 要检查的URL对象
     * @return 是否为有效URL
     */
    private static func isValidURL(_ url: URL) -> Bool {
        // 检查是否有有效的scheme
        guard let scheme = url.scheme?.lowercased(),
              ["http", "https"].contains(scheme) else {
            return false
        }
        
        // 检查是否有有效的host
        guard let host = url.host, !host.isEmpty else {
            return false
        }
        
        // 检查host格式是否合理
        return isValidHost(host)
    }
    
    /**
     * 检查主机名是否有效
     * @param host: 主机名字符串
     * @return 是否为有效主机名
     */
    private static func isValidHost(_ host: String) -> Bool {
        // 基本长度检查
        guard host.count > 0 && host.count <= 253 else {
            return false
        }
        
        // 检查是否包含有效字符
        let hostRegex = "^[a-zA-Z0-9]([a-zA-Z0-9\\-]{0,61}[a-zA-Z0-9])?(\\.([a-zA-Z0-9]([a-zA-Z0-9\\-]{0,61}[a-zA-Z0-9])?))*$"
        let hostPredicate = NSPredicate(format: "SELF MATCHES %@", hostRegex)
        
        return hostPredicate.evaluate(with: host)
    }
    
    /**
     * 如果需要，为URL添加协议前缀
     * @param urlString: 原始URL字符串
     * @return 添加协议后的URL字符串
     */
    private static func addProtocolIfNeeded(_ urlString: String) -> String {
        let lowercased = urlString.lowercased()
        
        // 如果已经有协议，直接返回
        if lowercased.hasPrefix("http://") || lowercased.hasPrefix("https://") {
            return urlString
        }
        
        // 默认添加https://
        return "https://" + urlString
    }
    
    // MARK: - URL分析工具
    /**
     * 从URL中提取域名
     * @param url: URL对象
     * @return 域名字符串，如果无法提取则返回nil
     */
    static func extractDomain(from url: URL) -> String? {
        return url.host
    }
    
    /**
     * 检查URL是否为HTTPS
     * @param url: URL对象
     * @return 是否为HTTPS协议
     */
    static func isHTTPS(_ url: URL) -> Bool {
        return url.scheme?.lowercased() == "https"
    }
    
    /**
     * 获取URL的显示字符串（去除协议前缀）
     * @param url: URL对象
     * @return 用于显示的简化URL字符串
     */
    static func getDisplayString(from url: URL) -> String {
        var displayString = url.absoluteString
        
        // 移除协议前缀
        if displayString.hasPrefix("https://") {
            displayString = String(displayString.dropFirst(8))
        } else if displayString.hasPrefix("http://") {
            displayString = String(displayString.dropFirst(7))
        }
        
        // 移除末尾的斜杠（如果只有域名）
        if displayString.hasSuffix("/") && displayString.filter({ $0 == "/" }).count == 1 {
            displayString = String(displayString.dropLast())
        }
        
        return displayString
    }
    
    // MARK: - 常用域名检查
    /**
     * 检查是否为常见的搜索引擎域名
     * @param url: URL对象
     * @return 是否为搜索引擎
     */
    static func isSearchEngine(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else {
            return false
        }
        
        let searchEngines = [
            "google.com", "www.google.com",
            "baidu.com", "www.baidu.com",
            "bing.com", "www.bing.com",
            "yahoo.com", "www.yahoo.com",
            "duckduckgo.com", "www.duckduckgo.com"
        ]
        
        return searchEngines.contains(host)
    }
    
    /**
     * 检查是否为社交媒体网站
     * @param url: URL对象
     * @return 是否为社交媒体网站
     */
    static func isSocialMedia(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else {
            return false
        }
        
        let socialMediaSites = [
            "facebook.com", "www.facebook.com",
            "twitter.com", "www.twitter.com", "x.com", "www.x.com",
            "instagram.com", "www.instagram.com",
            "linkedin.com", "www.linkedin.com",
            "weibo.com", "www.weibo.com",
            "zhihu.com", "www.zhihu.com"
        ]
        
        return socialMediaSites.contains(host)
    }
    
    // MARK: - URL安全检查
    /**
     * 基本的URL安全检查
     * @param url: URL对象
     * @return 是否通过基本安全检查
     */
    static func isBasicallySafe(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased() else {
            return false
        }
        
        // 检查是否包含可疑的字符或模式
        let suspiciousPatterns = [
            "localhost",
            "127.0.0.1",
            "0.0.0.0",
            "file://"
        ]
        
        for pattern in suspiciousPatterns {
            if host.contains(pattern) || url.absoluteString.lowercased().contains(pattern) {
                return false
            }
        }
        
        return true
    }
}