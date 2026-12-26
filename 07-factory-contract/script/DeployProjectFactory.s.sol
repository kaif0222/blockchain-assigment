// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Script, console} from "forge-std/Script.sol";
import {ProjectFactory} from "../src/ProjectFactory.sol";

/// @notice Deploys the factory and creates one sample project with it,
///         so you can see token + NFT + marketplace appear in one go.
contract DeployProjectFactory is Script {
    function run() external returns (ProjectFactory) {
        vm.startBroadcast();

        ProjectFactory factory = new ProjectFactory();
        (address token, address nft, address marketplace) =
            factory.createProject("Class Token", "CLASS", "Class NFT", "CNFT");

        vm.stopBroadcast();

        console.log("ProjectFactory:", address(factory));
        console.log("Sample token:  ", token);
        console.log("Sample NFT:    ", nft);
        console.log("Sample market: ", marketplace);
        return factory;
    }
}
