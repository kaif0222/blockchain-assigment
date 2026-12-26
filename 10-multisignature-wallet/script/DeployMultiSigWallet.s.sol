// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {MultiSigWallet} from "../src/MultiSigWallet.sol";

/// @notice Deploys the wallet with Anvil's first three test accounts as
///         owners (local demo). On a testnet, replace these with the real
///         owners' addresses before deploying.
contract DeployMultiSigWallet is Script {
    function run() external returns (MultiSigWallet) {
        address[3] memory owners = [
            0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266, // Anvil account 0
            0x70997970C51812dc3A010C7d01b50e0d17dc79C8, // Anvil account 1
            0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC // Anvil account 2
        ];

        vm.startBroadcast();
        MultiSigWallet wallet = new MultiSigWallet(owners);
        vm.stopBroadcast();

        console.log("MultiSigWallet deployed at:", address(wallet));
        return wallet;
    }
}
