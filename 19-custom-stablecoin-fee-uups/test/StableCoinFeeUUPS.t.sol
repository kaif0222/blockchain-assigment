// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {ERC1967Proxy} from "../src/ERC1967Proxy.sol";
import {StableCoin} from "../src/StableCoin.sol";
import {StableCoinEngineV1} from "../src/StableCoinEngineV1.sol";
import {StableCoinEngineV2} from "../src/StableCoinEngineV2.sol";
import {MockV3Aggregator} from "./mocks/MockV3Aggregator.sol";

contract StableCoinFeeUUPSTest is Test {
    StableCoin dsc;
    MockV3Aggregator priceFeed;
    ERC1967Proxy proxy;
    StableCoinEngineV1 engine; // typed view of the proxy address

    address owner = makeAddr("owner");
    address treasury = makeAddr("treasury");
    address borrower = makeAddr("borrower");

    function setUp() public {
        priceFeed = new MockV3Aggregator(8, 2000e8); // ETH = $2,000
        dsc = new StableCoin();

        StableCoinEngineV1 implementation = new StableCoinEngineV1();
        bytes memory initData =
            abi.encodeCall(StableCoinEngineV1.initialize, (address(dsc), address(priceFeed), treasury, owner));
        proxy = new ERC1967Proxy(address(implementation), initData);
        engine = StableCoinEngineV1(address(proxy));

        // The token's owner is the PROXY address, so mint permission
        // survives the engine upgrade (proxy address never changes).
        dsc.transferOwnership(address(proxy));

        vm.deal(borrower, 10 ether);
    }

    function testV1MintingIsFeeFree() public {
        vm.startPrank(borrower);
        engine.depositCollateral{value: 1 ether}(); // $2,000 collateral
        engine.mintStableCoin(500 ether);
        vm.stopPrank();

        assertEq(engine.version(), 1);
        assertEq(dsc.balanceOf(borrower), 500 ether); // received everything
        assertEq(dsc.balanceOf(treasury), 0); // no fee in V1
        assertEq(engine.stableCoinMinted(borrower), 500 ether);
    }

    function testUpgradeToV2IntroducesOneDollarFee() public {
        // 1. Open a borrower position on V1 (fee-free).
        vm.startPrank(borrower);
        engine.depositCollateral{value: 1 ether}();
        engine.mintStableCoin(500 ether);
        vm.stopPrank();

        address proxyBefore = address(proxy);
        uint256 collateralBefore = engine.collateralDeposited(borrower);
        uint256 debtBefore = engine.stableCoinMinted(borrower);

        // 2. Upgrade the engine behind the same proxy to V2.
        StableCoinEngineV2 implementationV2 = new StableCoinEngineV2();
        vm.prank(owner);
        engine.upgradeToAndCall(address(implementationV2), "");

        // 3. Same proxy address, position fully preserved.
        StableCoinEngineV2 engineV2 = StableCoinEngineV2(address(proxy));
        assertEq(address(engineV2), proxyBefore);
        assertEq(engineV2.version(), 2);
        assertEq(engineV2.collateralDeposited(borrower), collateralBefore);
        assertEq(engineV2.stableCoinMinted(borrower), debtBefore);
        assertEq(dsc.balanceOf(borrower), 500 ether);

        // 4. Next mint charges the flat $1 fee to the treasury.
        vm.prank(borrower);
        engineV2.mintStableCoin(100 ether);

        assertEq(dsc.balanceOf(treasury), 1 ether); // $1 fee
        assertEq(dsc.balanceOf(borrower), 500 ether + 99 ether); // got 100 - 1
        assertEq(engineV2.stableCoinMinted(borrower), 600 ether); // owes full 100 more

        // 5. Every mint charges the fee again (flat, per mint).
        vm.prank(borrower);
        engineV2.mintStableCoin(50 ether);
        assertEq(dsc.balanceOf(treasury), 2 ether);
    }

    function testNonOwnerCannotUpgrade() public {
        StableCoinEngineV2 implementationV2 = new StableCoinEngineV2();
        vm.prank(borrower);
        vm.expectRevert(StableCoinEngineV1.NotOwner.selector);
        engine.upgradeToAndCall(address(implementationV2), "");
    }

    function testMintSmallerThanFeeRevertsInV2() public {
        StableCoinEngineV2 implementationV2 = new StableCoinEngineV2();
        vm.prank(owner);
        engine.upgradeToAndCall(address(implementationV2), "");

        vm.startPrank(borrower);
        engine.depositCollateral{value: 1 ether}();
        vm.expectRevert(StableCoinEngineV1.AmountTooSmallForFee.selector);
        engine.mintStableCoin(1 ether); // mint must be more than the $1 fee
        vm.stopPrank();
    }
}
