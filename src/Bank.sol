// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
import "@chainlink/contracts/src/v0.8/automation/AutomationCompatible.sol";

/**
 * 功能：支持存款、提款和自动化转移
 * 逻辑：当合约余额达到阈值时，ChainLink Automation 会自动转移超出部分给 owner
 */
contract Bank is Ownable, ReentrancyGuard, AutomationCompatibleInterface {
    uint256 public threshold; // 触发自动转移的阈值
    
    mapping(address => uint256) public deposits; // 用户存款记录
    
    event Deposit(address indexed user, uint256 amount);
    event Withdraw(address indexed user, uint256 amount);
    event AutoTransfer(uint256 amount, address to);
    event ThresholdUpdated(uint256 newThreshold);
    
    constructor(uint256 _threshold) Ownable(msg.sender) {
        threshold = _threshold; // 设置阈值
    }
    
    /**
     * 功能：用户存款
     */
    function deposit() external payable nonReentrant {
        require(msg.value > 0, "Amount must be greater than 0");
        
        deposits[msg.sender] += msg.value;
        
        emit Deposit(msg.sender, msg.value);
    }
    
    /**
     * 功能：用户提款
     * 参数：amount - 提款金额（wei）
     */
    function withdraw(uint256 amount) external nonReentrant {
        require(deposits[msg.sender] >= amount, "Insufficient balance");
        require(amount > 0, "Amount must be greater than 0");
        
        deposits[msg.sender] -= amount;
        
        payable(msg.sender).transfer(amount);
        emit Withdraw(msg.sender, amount);
    }
    
    /**
     * 功能：ChainLink Automation 检查函数
     * 逻辑：检查合约余额是否达到阈值
     */
    function checkUpkeep(bytes calldata /* checkData */)
        external
        view
        override
        returns (bool upkeepNeeded, bytes memory /* performData */)
    {
        upkeepNeeded = address(this).balance >= threshold;
    }
    
    /**
     * 功能：ChainLink Automation 执行函数
     * 逻辑：自动转移超出阈值的资金给 owner
     */
    function performUpkeep(bytes calldata /* performData */) external override {
        require(address(this).balance >= threshold, "Threshold not reached");
        
        // 只转移超出阈值的部分
        uint256 transferAmount = address(this).balance - threshold;
        require(transferAmount > 0, "No excess funds to transfer");
        
        // 转移资金给 owner
        address ownerAddr = owner();
        (bool success, ) = ownerAddr.call{value: transferAmount}("");
        require(success, "Transfer failed");
        
        emit AutoTransfer(transferAmount, ownerAddr);
    }
    
    /**
     * 功能：获取合约当前余额
     */
    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
    
    /**
     * 功能：设置触发自动转移的阈值
     * 参数：_threshold - 新的阈值（wei）
     * 权限：仅 owner 可调用
     */
    function setThreshold(uint256 _threshold) external onlyOwner {
        threshold = _threshold;
        emit ThresholdUpdated(_threshold);
    }
}
