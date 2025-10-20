// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "forge-std/Script.sol";
import "../src/Bank.sol";

/**
 * @title DeployScript
 * @dev Bank 合约的部署脚本
 */
contract DeployScript is Script {
    function run() external returns (Bank) {
        uint256 threshold = vm.envUint("THRESHOLD"); // 从 .env 读取阈值
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY"); // 从 .env 读取私钥
        
        vm.startBroadcast(deployerPrivateKey);
        
        // 部署 Bank 合约
        Bank bank = new Bank(threshold);
        
        vm.stopBroadcast();
        
        console.log("==============================================");
        console.log("Bank Contract Deployed Successfully!");
        console.log("==============================================");
        console.log("Contract Address:", address(bank));
        console.log("Threshold (wei):", threshold);
        console.log("Owner:", bank.owner());
        console.log("");
        console.log("Next Steps:");
        console.log("1. Copy the contract address above");
        console.log("2. Visit: https://automation.chain.link");
        console.log("3. Register new Upkeep with Custom Logic");
        console.log("==============================================");
        
        return bank;
    }
}
