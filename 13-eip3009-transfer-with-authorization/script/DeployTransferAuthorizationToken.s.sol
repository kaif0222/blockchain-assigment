// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script} from "forge-std/Script.sol";
import {TransferAuthorizationToken} from "../src/TransferAuthorizationToken.sol";

contract DeployTransferAuthorizationToken is Script {
    function run() external returns (TransferAuthorizationToken) {
        vm.startBroadcast();
        TransferAuthorizationToken token = new TransferAuthorizationToken(10000 ether);
        vm.stopBroadcast();
        return token;
    }
}
