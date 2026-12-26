// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {Escrow} from "../src/Escrow.sol";

contract DeployEscrow is Script {
    function run() external returns (Escrow) {
        address seller = vm.envAddress("SELLER_ADDRESS");
        address arbiter = vm.envAddress("ARBITER_ADDRESS");
        vm.startBroadcast();
        Escrow escrow = new Escrow(seller, arbiter);
        vm.stopBroadcast();
        return escrow;
    }
}
