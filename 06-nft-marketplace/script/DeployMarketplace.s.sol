// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ClassToken} from "../src/ClassToken.sol";
import {ClassNFT} from "../src/ClassNFT.sol";
import {Marketplace} from "../src/Marketplace.sol";

/// @notice Deploys the payment token, the NFT collection and the marketplace,
///         then tells the NFT that the marketplace is allowed to mint.
contract DeployMarketplace is Script {
    function run() external returns (ClassToken, ClassNFT, Marketplace) {
        vm.startBroadcast();

        ClassToken token = new ClassToken("Class Token", "CLASS", 1000e18);
        ClassNFT nft = new ClassNFT("Class NFT", "CNFT");
        Marketplace marketplace = new Marketplace(address(token), address(nft));
        nft.setMinter(address(marketplace));

        vm.stopBroadcast();

        console.log("ClassToken:  ", address(token));
        console.log("ClassNFT:    ", address(nft));
        console.log("Marketplace: ", address(marketplace));
        return (token, nft, marketplace);
    }
}
