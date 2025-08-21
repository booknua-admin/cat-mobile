//
//  HistoryTableViewCell.swift
//  URLBrowser
//
//  历史记录表格视图单元格
//  用于显示历史记录项的自定义单元格
//

import UIKit

class HistoryTableViewCell: UITableViewCell {
    
    // MARK: - 重用标识符
    static let identifier = "HistoryTableViewCell"
    
    // MARK: - UI元素
    private let titleLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 16, weight: .medium)
        label.textColor = .label
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let urlLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 14, weight: .regular)
        label.textColor = .secondaryLabel
        label.numberOfLines = 1
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let timestampLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.systemFont(ofSize: 12, weight: .regular)
        label.textColor = .tertiaryLabel
        label.numberOfLines = 1
        label.textAlignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()
    
    private let secureIconImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.image = UIImage(systemName: "lock.fill")
        imageView.tintColor = .systemGreen
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.isHidden = true
        return imageView
    }()
    
    private let containerStackView: UIStackView = {
        let stackView = UIStackView()
        stackView.axis = .vertical
        stackView.spacing = 4
        stackView.alignment = .leading
        stackView.distribution = .fill
        stackView.translatesAutoresizingMaskIntoConstraints = false
        return stackView
    }()
    
    // MARK: - 初始化方法
    /**
     * 初始化方法
     * @param style: 单元格样式
     * @param reuseIdentifier: 重用标识符
     */
    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupUI()
    }
    
    /**
     * 从Storyboard初始化（必需的初始化方法）
     */
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupUI()
    }
    
    // MARK: - UI设置
    /**
     * 设置用户界面
     * 配置子视图和约束
     */
    private func setupUI() {
        // 设置单元格基本属性
        selectionStyle = .default
        accessoryType = .disclosureIndicator
        
        // 添加子视图到容器
        containerStackView.addArrangedSubview(titleLabel)
        containerStackView.addArrangedSubview(urlLabel)
        
        // 添加子视图到内容视图
        contentView.addSubview(containerStackView)
        contentView.addSubview(timestampLabel)
        contentView.addSubview(secureIconImageView)
        
        // 设置约束
        setupConstraints()
    }
    
    /**
     * 设置自动布局约束
     */
    private func setupConstraints() {
        NSLayoutConstraint.activate([
            // 安全图标约束
            secureIconImageView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16),
            secureIconImageView.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            secureIconImageView.widthAnchor.constraint(equalToConstant: 16),
            secureIconImageView.heightAnchor.constraint(equalToConstant: 16),
            
            // 容器堆栈视图约束
            containerStackView.leadingAnchor.constraint(equalTo: secureIconImageView.trailingAnchor, constant: 8),
            containerStackView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            containerStackView.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
            containerStackView.trailingAnchor.constraint(lessThanOrEqualTo: timestampLabel.leadingAnchor, constant: -8),
            
            // 时间戳标签约束
            timestampLabel.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -32),
            timestampLabel.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            timestampLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 80)
        ])
    }
    
    // MARK: - 配置方法
    /**
     * 配置单元格内容
     * @param historyItem: 历史记录项数据
     */
    func configure(with historyItem: HistoryItem) {
        // 设置标题
        titleLabel.text = historyItem.displayTitle
        
        // 设置URL
        urlLabel.text = historyItem.url
        
        // 设置时间戳
        timestampLabel.text = historyItem.formattedTimestamp
        
        // 设置安全图标可见性
        secureIconImageView.isHidden = !historyItem.isSecure
        
        // 更新约束（根据安全图标的可见性）
        updateConstraintsForSecureIcon()
    }
    
    /**
     * 根据安全图标的可见性更新约束
     */
    private func updateConstraintsForSecureIcon() {
        // 移除现有的leading约束
        containerStackView.constraints.forEach { constraint in
            if constraint.firstAttribute == .leading {
                constraint.isActive = false
            }
        }
        
        // 根据安全图标的可见性设置新的约束
        if secureIconImageView.isHidden {
            containerStackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 16).isActive = true
        } else {
            containerStackView.leadingAnchor.constraint(equalTo: secureIconImageView.trailingAnchor, constant: 8).isActive = true
        }
    }
    
    // MARK: - 重写方法
    /**
     * 准备重用单元格
     * 重置单元格状态以供重用
     */
    override func prepareForReuse() {
        super.prepareForReuse()
        
        // 重置所有标签内容
        titleLabel.text = nil
        urlLabel.text = nil
        timestampLabel.text = nil
        
        // 隐藏安全图标
        secureIconImageView.isHidden = true
    }
    
    /**
     * 设置选中状态
     * @param selected: 是否选中
     * @param animated: 是否使用动画
     */
    override func setSelected(_ selected: Bool, animated: Bool) {
        super.setSelected(selected, animated: animated)
        
        // 配置选中状态的外观
        if selected {
            contentView.backgroundColor = .systemGray6
        } else {
            contentView.backgroundColor = .systemBackground
        }
    }
    
    /**
     * 设置高亮状态
     * @param highlighted: 是否高亮
     * @param animated: 是否使用动画
     */
    override func setHighlighted(_ highlighted: Bool, animated: Bool) {
        super.setHighlighted(highlighted, animated: animated)
        
        // 配置高亮状态的外观
        if highlighted {
            contentView.backgroundColor = .systemGray5
        } else {
            contentView.backgroundColor = .systemBackground
        }
    }
    
    // MARK: - 静态方法
    /**
     * 计算单元格高度
     * @return 单元格的推荐高度
     */
    static func cellHeight() -> CGFloat {
        return 70.0
    }
    
    /**
     * 注册单元格到表格视图
     * @param tableView: 目标表格视图
     */
    static func register(to tableView: UITableView) {
        tableView.register(HistoryTableViewCell.self, forCellReuseIdentifier: identifier)
    }
}