// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {SimpleERC20} from "./SimpleERC20.sol";
import {SimpleERC721} from "./SimpleERC721.sol";
import {Marketplace} from "./Marketplace.sol";

/// @title ProjectFactory
/// @notice One call to createProject() deploys THREE contracts in a single
///         transaction: a new ERC-20 token, a new NFT collection, and a
///         marketplace wired to both. The three addresses are recorded
///         under the creator, so every creator can find their own projects.
contract ProjectFactory {
    /// @notice The three contracts that make up one project.
    struct Project {
        address token;
        address nft;
        address marketplace;
    }

    /// @notice creator => list of projects that creator made.
    mapping(address => Project[]) public projectsOf;

    event ProjectCreated(address indexed creator, address token, address nft, address marketplace);

    /// @notice Create a whole project in ONE transaction.
    /// @param tokenName   Name of the new ERC-20 token, e.g. "Kaif Token".
    /// @param tokenSymbol Symbol of the new ERC-20 token, e.g. "KAIF".
    /// @param nftName     Name of the new NFT collection.
    /// @param nftSymbol   Symbol of the new NFT collection.
    function createProject(
        string memory tokenName,
        string memory tokenSymbol,
        string memory nftName,
        string memory nftSymbol
    ) external returns (address token, address nft, address marketplace) {
        // 1. New ERC-20 token. The creator gets the initial supply,
        //    so they can immediately spend it in their marketplace.
        SimpleERC20 newToken = new SimpleERC20(tokenName, tokenSymbol, 1000e18, msg.sender);

        // 2. New NFT collection.
        SimpleERC721 newNft = new SimpleERC721(nftName, nftSymbol);

        // 3. New marketplace wired to this token + this NFT.
        Marketplace newMarketplace = new Marketplace(address(newToken), address(newNft));

        // 4. Only this marketplace may mint from this NFT collection.
        newNft.setMinter(address(newMarketplace));

        // 5. Record the project under its creator.
        projectsOf[msg.sender].push(
            Project({token: address(newToken), nft: address(newNft), marketplace: address(newMarketplace)})
        );

        emit ProjectCreated(msg.sender, address(newToken), address(newNft), address(newMarketplace));
        return (address(newToken), address(newNft), address(newMarketplace));
    }

    /// @notice All projects created by `creator`.
    function getProjects(address creator) external view returns (Project[] memory) {
        return projectsOf[creator];
    }

    /// @notice How many projects `creator` has made.
    function getProjectCount(address creator) external view returns (uint256) {
        return projectsOf[creator].length;
    }
}
