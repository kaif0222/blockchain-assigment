// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ClassToken} from "../src/ClassToken.sol";
import {ClassNFT} from "../src/ClassNFT.sol";
import {Marketplace} from "../src/Marketplace.sol";

contract MarketplaceTest is Test {
    ClassToken token;
    ClassNFT nft;
    Marketplace marketplace;

    address buyer = makeAddr("buyer");
    uint256 constant PRICE = 5e18; // 5 tokens, 18 decimals

    function setUp() public {
        token = new ClassToken("Class Token", "CLASS", 1000e18);
        nft = new ClassNFT("Class NFT", "CNFT");
        marketplace = new Marketplace(address(token), address(nft));
        nft.setMinter(address(marketplace));

        // Give the buyer 20 tokens to spend.
        token.transfer(buyer, 20e18);
    }

    /// Spec: approve 5 tokens, buy, marketplace balance +5,
    /// buyer balance -5, and the buyer owns the newly minted NFT.
    function testBuyNFTWithApproval() public {
        uint256 buyerBefore = token.balanceOf(buyer);
        uint256 marketplaceBefore = token.balanceOf(address(marketplace));

        vm.startPrank(buyer);
        token.approve(address(marketplace), PRICE);
        uint256 tokenId = marketplace.buyNFT();
        vm.stopPrank();

        assertEq(token.balanceOf(address(marketplace)), marketplaceBefore + PRICE);
        assertEq(token.balanceOf(buyer), buyerBefore - PRICE);
        assertEq(nft.ownerOf(tokenId), buyer);
        assertEq(nft.balanceOf(buyer), 1);
    }

    /// Spec: buying without approval must revert (no payment, no NFT).
    function testBuyWithoutApprovalReverts() public {
        vm.prank(buyer);
        vm.expectRevert();
        marketplace.buyNFT();

        assertEq(nft.balanceOf(buyer), 0);
        assertEq(token.balanceOf(address(marketplace)), 0);
    }

    /// Spec: a second buy mints the NEXT token ID.
    function testSecondBuyMintsNextTokenId() public {
        vm.startPrank(buyer);
        token.approve(address(marketplace), PRICE * 2);
        uint256 firstId = marketplace.buyNFT();
        uint256 secondId = marketplace.buyNFT();
        vm.stopPrank();

        assertEq(secondId, firstId + 1);
        assertEq(nft.ownerOf(firstId), buyer);
        assertEq(nft.ownerOf(secondId), buyer);
        assertEq(nft.balanceOf(buyer), 2);
        assertEq(token.balanceOf(address(marketplace)), PRICE * 2);
    }
}
