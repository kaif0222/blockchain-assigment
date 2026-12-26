// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ProjectFactory} from "../src/ProjectFactory.sol";
import {SimpleERC20} from "../src/SimpleERC20.sol";
import {SimpleERC721} from "../src/SimpleERC721.sol";
import {Marketplace} from "../src/Marketplace.sol";

contract ProjectFactoryTest is Test {
    ProjectFactory factory;
    address alice = makeAddr("alice");
    address bob = makeAddr("bob");

    function setUp() public {
        factory = new ProjectFactory();
    }

    /// Spec: ONE call creates token + NFT + marketplace,
    /// and the addresses are recorded under the creator.
    function testOneCallCreatesAllThree() public {
        vm.prank(alice);
        (address token, address nft, address marketplace) =
            factory.createProject("Alice Token", "ALICE", "Alice NFT", "ANFT");

        // All three exist and are different contracts.
        assertTrue(token != address(0));
        assertTrue(nft != address(0));
        assertTrue(marketplace != address(0));
        assertTrue(token != nft && nft != marketplace && token != marketplace);

        // Recorded under Alice.
        assertEq(factory.getProjectCount(alice), 1);
        ProjectFactory.Project[] memory projects = factory.getProjects(alice);
        assertEq(projects[0].token, token);
        assertEq(projects[0].nft, nft);
        assertEq(projects[0].marketplace, marketplace);

        // The new token/NFT really carry Alice's chosen names.
        assertEq(SimpleERC20(token).name(), "Alice Token");
        assertEq(SimpleERC721(nft).symbol(), "ANFT");
    }

    /// Spec: a second creator gets their own separate projects.
    function testSecondCreatorGetsSeparateProjects() public {
        vm.prank(alice);
        factory.createProject("Alice Token", "ALICE", "Alice NFT", "ANFT");

        vm.prank(bob);
        (address bobToken,,) = factory.createProject("Bob Token", "BOB", "Bob NFT", "BNFT");

        assertEq(factory.getProjectCount(alice), 1);
        assertEq(factory.getProjectCount(bob), 1);
        // Bob's project is not Alice's project.
        assertTrue(factory.getProjects(alice)[0].token != bobToken);
        assertEq(factory.getProjects(bob)[0].token, bobToken);
    }

    /// Spec: the created marketplace actually works (approve + buy mints).
    function testCreatedMarketplaceWorks() public {
        vm.prank(alice);
        (address tokenAddr, address nftAddr, address marketplaceAddr) =
            factory.createProject("Alice Token", "ALICE", "Alice NFT", "ANFT");

        SimpleERC20 token = SimpleERC20(tokenAddr);
        SimpleERC721 nft = SimpleERC721(nftAddr);
        Marketplace marketplace = Marketplace(marketplaceAddr);

        // Alice received the initial supply, so she can buy right away.
        vm.startPrank(alice);
        token.approve(marketplaceAddr, 5e18);
        uint256 tokenId = marketplace.buyNFT();
        vm.stopPrank();

        assertEq(nft.ownerOf(tokenId), alice);
        assertEq(token.balanceOf(marketplaceAddr), 5e18);
    }
}
