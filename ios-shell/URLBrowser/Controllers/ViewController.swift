//
//  ViewController.swift
//  URLBrowser
//
//  主视图控制器，负责URL输入和历史记录显示
//

import UIKit
import SafariServices
import CoreData

class ViewController: UIViewController {
    
    // MARK: - IBOutlet连接
    @IBOutlet weak var urlTextField: UITextField!
    @IBOutlet weak var openButton: UIButton!
    @IBOutlet weak var historyTableView: UITableView!
    @IBOutlet weak var cjDevButton: UIButton!
    @IBOutlet weak var appServerButton: UIButton!
    
    // MARK: - 属性
    private var historyItems: [HistoryItem] = []
    private let historyManager = HistoryManager.shared
    
    // MARK: - 视图生命周期
    /**
     * 视图加载完成后调用
     * 初始化界面和数据
     */
    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupTableView()
        loadHistoryData()
    }
    
    /**
     * 视图即将出现时调用
     * 刷新历史记录数据
     */
    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        loadHistoryData()
    }
    
    // MARK: - UI设置
    /**
     * 设置用户界面
     * 配置文本框和按钮的外观
     */
    private func setupUI() {
        // 设置文本框
        urlTextField.borderStyle = .roundedRect
        urlTextField.placeholder = "Enter URL..."
        urlTextField.keyboardType = .URL
        urlTextField.autocapitalizationType = .none
        urlTextField.autocorrectionType = .no
        urlTextField.delegate = self
        
        // 设置按钮
        openButton.layer.cornerRadius = 8
        openButton.backgroundColor = .systemBlue
        openButton.setTitleColor(.white, for: .normal)
        
        // 设置导航栏
        self.title = "URL Browser"
    }
    
    /**
     * 设置表格视图
     * 配置表格视图的代理和数据源
     */
    private func setupTableView() {
        historyTableView.delegate = self
        historyTableView.dataSource = self
        historyTableView.register(UITableViewCell.self, forCellReuseIdentifier: "HistoryCell")
    }
    
    // MARK: - 数据加载
    /**
     * 加载历史记录数据
     * 从Core Data获取历史记录并刷新表格
     */
    private func loadHistoryData() {
        historyItems = historyManager.fetchHistoryItems()
        DispatchQueue.main.async {
            self.historyTableView.reloadData()
        }
    }
    
    // MARK: - IBAction方法
    /**
     * 打开URL按钮点击事件
     * 验证URL并打开Safari浏览器
     */
    @IBAction func openButtonTapped(_ sender: UIButton) {
        guard let urlString = urlTextField.text, !urlString.isEmpty else {
            showAlert(title: "Error", message: "Please enter a valid URL")
            return
        }
        
        // 打开URL
        openURL(urlString: urlString, title: urlString)
        
        // 清空输入框
        urlTextField.text = ""
    }
    
    /**
     * CJ Dev快捷方式按钮点击事件
     * 直接打开CJ Dev链接
     */
    @IBAction func cjDevButtonTapped(_ sender: UIButton) {
        let urlString = "https://cj-dev.rockstar-automations.com/cj-1.5/nonetelco/index.html"
        openURL(urlString: urlString, title: "CJ Dev")
    }
    
    /**
     * App Server快捷方式按钮点击事件
     * 直接打开App Server链接
     */
    @IBAction func appServerButtonTapped(_ sender: UIButton) {
        let urlString = "https://appserver.rockstar-automations.com/"
        openURL(urlString: urlString, title: "App Server")
    }
    
    // MARK: - 辅助方法
    /**
     * 打开指定URL
     * @param urlString: URL字符串
     * @param title: 显示标题
     */
    private func openURL(urlString: String, title: String) {
        guard let validURL = URLValidator.validateAndFormatURL(urlString) else {
            showAlert(title: "Error", message: "Invalid URL format")
            return
        }
        
        // 保存到历史记录
        historyManager.saveHistoryItem(url: validURL.absoluteString, title: title)
        
        // 打开Safari浏览器
        let safariVC = SFSafariViewController(url: validURL)
        safariVC.delegate = self
        present(safariVC, animated: true)
        
        // 刷新历史记录
        loadHistoryData()
    }
    
    /**
     * 显示警告对话框
     * @param title: 对话框标题
     * @param message: 对话框消息
     */
    private func showAlert(title: String, message: String) {
        let alert = UIAlertController(title: title, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

// MARK: - UITextFieldDelegate
extension ViewController: UITextFieldDelegate {
    /**
     * 文本框回车键点击事件
     * @param textField: 文本框实例
     * @return 是否处理回车事件
     */
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == urlTextField {
            openButtonTapped(openButton)
        }
        textField.resignFirstResponder()
        return true
    }
}

// MARK: - UITableViewDataSource
extension ViewController: UITableViewDataSource {
    /**
     * 返回表格行数
     * @param tableView: 表格视图
     * @param section: 分区索引
     * @return 行数
     */
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return historyItems.count
    }
    
    /**
     * 配置表格单元格
     * @param tableView: 表格视图
     * @param indexPath: 索引路径
     * @return 配置好的单元格
     */
    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "HistoryCell", for: indexPath)
        let historyItem = historyItems[indexPath.row]
        
        cell.textLabel?.text = historyItem.title ?? historyItem.url
        cell.detailTextLabel?.text = historyItem.url
        
        // 设置时间戳
        if let timestamp = historyItem.timestamp {
            let formatter = DateFormatter()
            formatter.dateStyle = .short
            formatter.timeStyle = .short
            cell.detailTextLabel?.text = "\(historyItem.url ?? "") - \(formatter.string(from: timestamp))"
        }
        
        return cell
    }
}

// MARK: - UITableViewDelegate
extension ViewController: UITableViewDelegate {
    /**
     * 表格行选择事件
     * @param tableView: 表格视图
     * @param indexPath: 选中的索引路径
     */
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        
        let historyItem = historyItems[indexPath.row]
        guard let urlString = historyItem.url,
              let url = URL(string: urlString) else {
            return
        }
        
        // 打开选中的历史记录URL
        let safariVC = SFSafariViewController(url: url)
        safariVC.delegate = self
        present(safariVC, animated: true)
    }
    
    /**
     * 支持删除操作
     * @param tableView: 表格视图
     * @param indexPath: 索引路径
     * @return 编辑样式
     */
    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let historyItem = historyItems[indexPath.row]
            historyManager.deleteHistoryItem(historyItem)
            historyItems.remove(at: indexPath.row)
            tableView.deleteRows(at: [indexPath], with: .fade)
        }
    }
}

// MARK: - SFSafariViewControllerDelegate
extension ViewController: SFSafariViewControllerDelegate {
    /**
     * Safari视图控制器完成时调用
     * @param controller: Safari视图控制器
     */
    func safariViewControllerDidFinish(_ controller: SFSafariViewController) {
        controller.dismiss(animated: true)
    }
}