// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Test.sol";
import "../src/Bank.sol";

/**
 * @title BankTest
 * @dev Bank 合约的测试用例
 */
contract BankTest is Test {
    Bank public bank;
    address public owner = address(1);
    address public user1 = address(2);
    address public user2 = address(3);
    
    uint256 public constant THRESHOLD = 1 ether;
    
    function setUp() public {
        vm.startPrank(owner);
        bank = new Bank(THRESHOLD);
        vm.stopPrank();
        
        vm.deal(user1, 2 ether);
        vm.deal(user2, 2 ether);
    }
    
    function testDeposit() public {
        vm.startPrank(user1);
        bank.deposit{value: 0.5 ether}();
        vm.stopPrank();
        
        assertEq(bank.deposits(user1), 0.5 ether);
        assertEq(bank.getBalance(), 0.5 ether);
    }
    
    function testWithdraw() public {
        // 先存款
        vm.startPrank(user1);
        bank.deposit{value: 1 ether}();
        vm.stopPrank();
        
        // 再提款
        vm.startPrank(user1);
        bank.withdraw(0.3 ether);
        vm.stopPrank();
        
        assertEq(bank.deposits(user1), 0.7 ether);
        assertEq(bank.getBalance(), 0.7 ether);
        assertEq(user1.balance, 1.3 ether); // 2 - 1 + 0.3
    }
    
    function testCheckUpkeepNotReached() public {
        vm.startPrank(user1);
        bank.deposit{value: 0.5 ether}();
        vm.stopPrank();
        
        (bool upkeepNeeded, ) = bank.checkUpkeep("");
        assertFalse(upkeepNeeded);
    }
    
    function testCheckUpkeepReached() public {
        vm.startPrank(user1);
        bank.deposit{value: 1 ether}();
        vm.stopPrank();
        
        (bool upkeepNeeded, ) = bank.checkUpkeep("");
        assertTrue(upkeepNeeded);
    }
    
    function testPerformUpkeep() public {
        // 给 owner 一些 ETH 用于接收转账
        vm.deal(owner, 1 ether);
        
        // 用户存款
        vm.startPrank(user1);
        bank.deposit{value: 0.6 ether}();
        vm.stopPrank();
        
        vm.startPrank(user2);
        bank.deposit{value: 0.6 ether}();
        vm.stopPrank();
        
        assertEq(bank.getBalance(), 1.2 ether);
        
        (bool upkeepNeeded, ) = bank.checkUpkeep("");
        assertTrue(upkeepNeeded);
        
        uint256 ownerBalanceBefore = owner.balance;
        
        // ChainLink Automation 执行转移
        bank.performUpkeep("");
        
        // 只转移超出阈值的部分：1.2 - 1.0 = 0.2 ether
        assertEq(bank.getBalance(), 1 ether); // 保留阈值金额
        assertEq(owner.balance, ownerBalanceBefore + 0.2 ether);
    }
    
    function testPerformUpkeepFailsWhenNotThreshold() public {
        vm.startPrank(user1);
        bank.deposit{value: 0.5 ether}();
        vm.stopPrank();
        
        (bool upkeepNeeded, ) = bank.checkUpkeep("");
        assertFalse(upkeepNeeded);
        
        // 尝试执行转移（应该失败）
        vm.expectRevert("Threshold not reached");
        bank.performUpkeep("");
    }
    
    function testSetThreshold() public {
        vm.startPrank(owner);
        bank.setThreshold(2 ether);
        vm.stopPrank();
        
        assertEq(bank.threshold(), 2 ether);
    }
    
    function testSetThresholdFailsWhenNotOwner() public {
        vm.startPrank(user1);
        vm.expectRevert();
        bank.setThreshold(2 ether);
        vm.stopPrank();
    }
    
    function testMultipleDeposits() public {
        vm.startPrank(user1);
        bank.deposit{value: 0.3 ether}();
        bank.deposit{value: 0.4 ether}();
        vm.stopPrank();
        
        assertEq(bank.deposits(user1), 0.7 ether);
        assertEq(bank.getBalance(), 0.7 ether);
    }
    
    function testWithdrawAll() public {
        vm.startPrank(user1);
        bank.deposit{value: 1 ether}();
        bank.withdraw(1 ether);
        vm.stopPrank();
        
        assertEq(bank.deposits(user1), 0);
        assertEq(bank.getBalance(), 0);
        assertEq(user1.balance, 2 ether); // 原始余额
    }
    
    function testWithdrawFailsWhenInsufficientBalance() public {
        vm.startPrank(user1);
        bank.deposit{value: 0.5 ether}();
        
        vm.expectRevert("Insufficient balance");
        bank.withdraw(1 ether);
        vm.stopPrank();
    }
    
    function testDepositFailsWhenZeroAmount() public {
        vm.startPrank(user1);
        vm.expectRevert("Amount must be greater than 0");
        bank.deposit{value: 0}();
        vm.stopPrank();
    }
    
    function testWithdrawFailsWhenZeroAmount() public {
        vm.startPrank(user1);
        bank.deposit{value: 1 ether}();
        
        vm.expectRevert("Amount must be greater than 0");
        bank.withdraw(0);
        vm.stopPrank();
    }
}
