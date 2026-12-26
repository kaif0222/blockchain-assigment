// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {MyNFT} from "../src/MyNFT.sol";

contract MyNFTTest is Test {
    MyNFT public nft;
    address public alice = makeAddr("alice");
    address public bob = makeAddr("bob");

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);

    function setUp() public {
        nft = new MyNFT();
    }

    /// Spec flow: mint TWO NFTs with distinct token IDs, transfer one to
    /// another wallet, then check ownerOf for each NFT afterwards.
    function testMintTwoNftsAndTransferOne() public {
        // Mint two NFTs to Alice. They get distinct IDs: 0 and 1.
        uint256 firstId = nft.mint(alice, "ipfs://nft-0");
        uint256 secondId = nft.mint(alice, "ipfs://nft-1");

        assertEq(firstId, 0);
        assertEq(secondId, 1);
        assertTrue(firstId != secondId);
        assertEq(nft.ownerOf(firstId), alice);
        assertEq(nft.ownerOf(secondId), alice);
        assertEq(nft.balanceOf(alice), 2);

        // Alice transfers the first NFT to Bob.
        vm.prank(alice);
        nft.transferFrom(alice, bob, firstId);

        // Afterwards: Bob owns the first, Alice still owns the second.
        assertEq(nft.ownerOf(firstId), bob);
        assertEq(nft.ownerOf(secondId), alice);
        assertEq(nft.balanceOf(alice), 1);
        assertEq(nft.balanceOf(bob), 1);
    }

    /// Minting emits Transfer from the zero address and stores the URI.
    function testMintEmitsEventAndStoresUri() public {
        vm.expectEmit(true, true, true, true);
        emit Transfer(address(0), alice, 0);

        uint256 tokenId = nft.mint(alice, "ipfs://my-nft");
        assertEq(nft.tokenURI(tokenId), "ipfs://my-nft");
    }

    /// ownerOf reverts for an NFT that was never minted.
    function testOwnerOfNonExistentReverts() public {
        vm.expectRevert("ERC721: token does not exist");
        nft.ownerOf(999);
    }

    /// Only the owner (or an approved address) can transfer an NFT.
    function testTransferByStrangerReverts() public {
        uint256 tokenId = nft.mint(alice, "");

        vm.prank(bob); // Bob does not own it and is not approved.
        vm.expectRevert("ERC721: caller is not owner or approved");
        nft.transferFrom(alice, bob, tokenId);
    }

    /// The owner can approve someone, and that person can then transfer.
    function testApproveThenTransferFrom() public {
        uint256 tokenId = nft.mint(alice, "");

        vm.expectEmit(true, true, true, true);
        emit Approval(alice, bob, tokenId);
        vm.prank(alice);
        nft.approve(bob, tokenId);
        assertEq(nft.getApproved(tokenId), bob);

        // Bob uses the approval to move Alice's NFT to himself.
        vm.prank(bob);
        nft.transferFrom(alice, bob, tokenId);

        assertEq(nft.ownerOf(tokenId), bob);
        // Approval is cleared after the transfer.
        assertEq(nft.getApproved(tokenId), address(0));
    }

    /// Only the owner can approve; a stranger cannot.
    function testApproveByNonOwnerReverts() public {
        uint256 tokenId = nft.mint(alice, "");

        vm.prank(bob);
        vm.expectRevert("ERC721: only owner can approve");
        nft.approve(bob, tokenId);
    }
}
