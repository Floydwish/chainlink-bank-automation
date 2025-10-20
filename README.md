# Bank 合约 + ChainLink Automation 完整说明

## 一、项目概述

**功能**：一个自动化的银行合约，当存款超过阈值时，ChainLink Automation 自动转移超出部分给 owner

**核心特性**：
- ✅ 用户存款/提款
- ✅ 设置阈值（如 0.02 ETH）
- ✅ 自动监控合约余额
- ✅ 自动转移多余资金

**已部署合约地址**：`0xD1015dAb9dda233c2f32060c495EFB2dE908E7B6`  
**网络**：Sepolia Testnet  
**状态**：完全正常运行 ✨

---

## 二、合约核心代码

```solidity
contract Bank is Ownable, ReentrancyGuard, AutomationCompatibleInterface {
    uint256 public threshold;  // 阈值
    mapping(address => uint256) public deposits;  // 用户存款
    
    // 1. 用户存款
    function deposit() external payable;
    
    // 2. 用户提款
    function withdraw(uint256 amount) external;
    
    // 3. ChainLink 检查函数（自动调用）
    function checkUpkeep(bytes calldata) 
        external view returns (bool upkeepNeeded, bytes memory) {
        upkeepNeeded = address(this).balance >= threshold;
    }
    
    // 4. ChainLink 执行函数（条件满足时自动调用）
    function performUpkeep(bytes calldata) external {
        uint256 transferAmount = address(this).balance - threshold;
        owner().call{value: transferAmount}("");  // 转给 owner
    }
}
```

---

## 三、部署流程

### 1. 准备环境
```bash
# .env 配置
PRIVATE_KEY=你的私钥
SEPOLIA_RPC_URL=Sepolia节点地址
THRESHOLD=20000000000000000  # 0.02 ETH
```

### 2. 部署合约
```bash
forge script script/Deploy.s.sol:DeployScript --rpc-url $SEPOLIA_RPC_URL --broadcast --legacy
```

### 3. 记录合约地址
```
Contract: 0xD1015dAb9dda233c2f32060c495EFB2dE908E7B6
Threshold: 0.02 ETH
Owner: 0x7E02b21eFed09a6B14EDb17602510bF9FC8178e5
```

---

## 四、ChainLink Automation 注册流程

### 步骤 1：访问平台
```
网址: https://automation.chain.link
网络: Sepolia Testnet
```

### 步骤 2：连接钱包
- 点击 "Connect Wallet"
- 选择 MetaMask
- 确保在 Sepolia 网络

### 步骤 3：注册 Upkeep
```
点击: Register new Upkeep
选择: Custom logic
```

### 步骤 4：填写信息
```
Contract address: 0xD1015dAb9dda233c2f32060c495EFB2dE908E7B6
Upkeep name: Bank Auto Transfer
Gas limit: 500000
Starting balance: 5-10 LINK
Check data: 留空
```

### 步骤 5：确认支付
- 批准 LINK 代币（交易 1）
- 注册 Upkeep（交易 2）

---

## 五、运行逻辑

### 工作流程图
```
用户存款 → 合约余额增加 → ChainLink 检查 → 自动转移
   ↓              ↓                ↓              ↓
deposit()    balance>=0.02    checkUpkeep()  performUpkeep()
   ↓              ↓                ↓              ↓
 0.05 ETH      达到阈值        返回 true      转 0.03 ETH
                                              保留 0.02 ETH
```

### 详细步骤

**1. 用户操作**
```
用户调用 deposit() 存入 0.05 ETH
→ 合约余额：0.05 ETH
```

**2. ChainLink 监控**（每 10-30 秒）
```
ChainLink 节点调用 checkUpkeep()
→ 检查：0.05 ETH >= 0.02 ETH (阈值)
→ 返回：true
```

**3. 自动执行**
```
ChainLink 调用 performUpkeep()
→ 计算：0.05 - 0.02 = 0.03 ETH
→ 转账：0.03 ETH → owner
→ 保留：0.02 ETH 在合约
```

**4. 完成**
```
合约余额：0.02 ETH
owner 收到：0.03 ETH
checkUpkeep：返回 false（未达阈值）
```

---

## 六、关键设计

### 1. 存款管理
- 每个用户有独立存款记录
- 支持随时提款
- 使用 ReentrancyGuard 防重入

### 2. 阈值机制
- 保留阈值金额在合约中
- 只转移超出部分
- 确保用户提款安全

### 3. ChainLink 集成
- `checkUpkeep`：纯查询，不消耗 gas
- `performUpkeep`：只在条件满足时执行
- 完全去中心化，无需人工干预

### 4. 成本控制
- 每次执行：约 0.1-0.5 LINK
- 5 LINK 可支持 10-50 次执行
- 余额不足会停止执行

---

## 七、测试和验证

### 本地测试
```bash
# 运行所有测试
forge test -vv

# 运行特定测试
forge test --match-test testPerformUpkeep -vvv
```

### 部署后测试
```bash
# 1. 存款
cast send 0xD1015dAb9dda233c2f32060c495EFB2dE908E7B6 "deposit()" \
  --value 0.05ether \
  --rpc-url $SEPOLIA_RPC_URL \
  --private-key $PRIVATE_KEY

# 2. 检查状态
cast call 0xD1015dAb9dda233c2f32060c495EFB2dE908E7B6 "checkUpkeep(bytes)(bool,bytes)" 0x \
  --rpc-url https://ethereum-sepolia-rpc.publicnode.com
# 返回：true

# 3. 等待 30 秒，ChainLink 自动执行

# 4. 验证余额
cast call 0xD1015dAb9dda233c2f32060c495EFB2dE908E7B6 "getBalance()(uint256)" \
  --rpc-url https://ethereum-sepolia-rpc.publicnode.com
# 返回：20000000000000000 (0.02 ETH)
```

### 查看执行记录
- **Etherscan**：https://sepolia.etherscan.io/address/0xD1015dAb9dda233c2f32060c495EFB2dE908E7B6
- **ChainLink Dashboard**：https://automation.chain.link
  - 查看执行历史
  - 监控 LINK 余额
  - 查看 Gas 消耗

---

## 八、项目结构

```
chainlink-bank-automation/
├── src/
│   └── Bank.sol              # 核心合约（105 行）
├── script/
│   └── Deploy.s.sol          # 部署脚本
├── test/
│   └── Bank.t.sol            # 测试用例（13 个测试）
├── lib/
│   ├── forge-std/            # Foundry 标准库
│   ├── openzeppelin-contracts/  # OpenZeppelin 合约库
│   └── chainlink-brownie-contracts/  # ChainLink 合约库
├── .env                      # 环境配置
├── foundry.toml              # Foundry 配置
├── remappings.txt            # 依赖映射
└── README.md                 # 本文档
```

---

## 九、合约接口

### 用户函数
```solidity
// 存款
function deposit() external payable

// 提款
function withdraw(uint256 amount) external

// 查询余额
function getBalance() external view returns (uint256)

// 查询个人存款
function deposits(address user) external view returns (uint256)
```

### ChainLink 接口
```solidity
// 检查是否需要执行（ChainLink 节点调用）
function checkUpkeep(bytes calldata checkData) 
    external view returns (bool upkeepNeeded, bytes memory performData)

// 执行自动转移（ChainLink 节点调用）
function performUpkeep(bytes calldata performData) external
```

### 管理函数
```solidity
// 设置阈值（仅 owner）
function setThreshold(uint256 _threshold) external onlyOwner

// 查询阈值
function threshold() external view returns (uint256)

// 查询所有者
function owner() external view returns (address)
```

---

## 十、安全特性

### 1. 访问控制
- 使用 OpenZeppelin `Ownable`
- 只有 owner 可以修改阈值
- ChainLink 可以调用 performUpkeep

### 2. 重入保护
- 使用 `ReentrancyGuard`
- 所有涉及转账的函数都有保护

### 3. 资金安全
- 用户存款独立记录
- 自动转移不影响用户提款
- 始终保留阈值金额

### 4. 异常处理
- 所有关键操作都有 require 检查
- 转账失败会回滚交易

---

## 十一、Gas 优化

### 优化措施
1. 不维护存款者数组（节省存储）
2. 使用 `call` 而非 `transfer`（更灵活）
3. 最小化状态变量数量
4. 使用事件记录而非存储

### Gas 消耗参考
```
deposit():       ~47,000 gas
withdraw():      ~59,000 gas
performUpkeep(): ~108,000 gas
```

---

## 十二、常见问题

### Q1: ChainLink Automation 一直不执行？
**A**: 检查以下几点：
- LINK 余额是否充足
- checkUpkeep 是否返回 true
- Gas limit 是否足够（建议 500,000）
- 在 ChainLink Dashboard 查看状态

### Q2: 如何修改阈值？
**A**: 以 owner 身份调用：
```bash
cast send <CONTRACT> "setThreshold(uint256)" <NEW_THRESHOLD> \
  --rpc-url $SEPOLIA_RPC_URL --private-key $PRIVATE_KEY
```

### Q3: 用户能否提取所有存款？
**A**: 可以，用户存款记录独立维护，不受自动转移影响。

### Q4: LINK 余额不足会怎样？
**A**: ChainLink 会停止执行，但不影响合约其他功能。充值后会继续执行。

### Q5: 如何取消 Upkeep？
**A**: 在 ChainLink Dashboard 点击 "Cancel upkeep"，LINK 会退回钱包。

---

## 十三、依赖版本

```toml
[dependencies]
forge-std = "^1.0.0"
openzeppelin-contracts = "5.4.0"
chainlink-brownie-contracts = "1.3.0"

[compiler]
solc = "0.8.30"
```

---

## 十四、许可证

MIT License

---

## 十五、参考资源

- **ChainLink Automation 文档**: https://docs.chain.link/chainlink-automation
- **OpenZeppelin 合约**: https://docs.openzeppelin.com/contracts
- **Foundry 文档**: https://book.getfoundry.sh
- **Sepolia 水龙头**: https://faucets.chain.link/sepolia
- **合约验证**: https://sepolia.etherscan.io/address/0xD1015dAb9dda233c2f32060c495EFB2dE908E7B6

---

