// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {WETH} from "../src/WETH.sol";

contract DeployWETH is Script {
    function run() external returns (WETH) {
        vm.startBroadcast();
        WETH weth = new WETH();
        // Demo: wrap 1 ETH and unwrap half of it again.
        weth.deposit{value: 1 ether}();
        console.log("WETH deployed at:", address(weth));
        console.log("WETH balance after deposit:", weth.balanceOf(msg.sender));
        weth.withdraw(0.5 ether);
        console.log("WETH balance after withdraw:", weth.balanceOf(msg.sender));
        vm.stopBroadcast();
        return weth;
    }
}
