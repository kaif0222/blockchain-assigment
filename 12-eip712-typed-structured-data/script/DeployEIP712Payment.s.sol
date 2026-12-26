// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {EIP712Payment} from "../src/EIP712Payment.sol";

contract DeployEIP712Payment is Script {
    function run() external returns (EIP712Payment) {
        vm.startBroadcast();
        EIP712Payment paymentContract = new EIP712Payment();
        vm.stopBroadcast();
        return paymentContract;
    }
}
