// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {StableCoin} from "../src/StableCoin.sol";
import {StableCoinEngine} from "../src/StableCoinEngine.sol";
import {MockV3Aggregator} from "./mocks/MockV3Aggregator.sol";

contract StableCoinEngineTest is Test {
    StableCoin dsc;
    StableCoinEngine engine;
    MockV3Aggregator priceFeed;

    address user = makeAddr("user");
    address liquidator = makeAddr("liquidator");

    int256 constant ETH_PRICE = 2000e8; // $2,000, feed has 8 decimals

    function setUp() public {
        priceFeed = new MockV3Aggregator(8, ETH_PRICE);
        dsc = new StableCoin();
        engine = new StableCoinEngine(address(dsc), address(priceFeed));
        dsc.transferOwnership(address(engine)); // engine controls mint/burn

        vm.deal(user, 10 ether);
        vm.deal(liquidator, 100 ether);
    }

    function testDepositAndMint() public {
        vm.startPrank(user);
        engine.depositCollateral{value: 1 ether}(); // $2,000 of collateral
        engine.mintStableCoin(900 ether); // $900 debt, under the $1,000 max
        vm.stopPrank();

        assertEq(dsc.balanceOf(user), 900 ether);
        assertEq(engine.collateralDeposited(user), 1 ether);
        assertEq(engine.stableCoinMinted(user), 900 ether);
        // Health factor = ($2,000 * 50%) / $900 = 1.111...
        assertEq(engine.getHealthFactor(user), (uint256(1000e18) * 1e18) / uint256(900e18));
    }

    function testMintingTooMuchReverts() public {
        vm.startPrank(user);
        engine.depositCollateral{value: 1 ether}(); // max mint is $1,000
        vm.expectRevert(); // BreaksHealthFactor
        engine.mintStableCoin(1001 ether);
        vm.stopPrank();
    }

    function testPriceDropChangesHealthFactor() public {
        vm.startPrank(user);
        engine.depositCollateral{value: 1 ether}();
        engine.mintStableCoin(900 ether);
        vm.stopPrank();

        uint256 healthBefore = engine.getHealthFactor(user);
        assertGt(healthBefore, 1e18); // healthy

        priceFeed.updateAnswer(1500e8); // ETH crashes to $1,500

        uint256 healthAfter = engine.getHealthFactor(user);
        // ($1,500 * 50%) / $900 = 0.833... -> unhealthy now
        assertEq(healthAfter, (uint256(750e18) * 1e18) / uint256(900e18));
        assertLt(healthAfter, 1e18);
    }

    function testCannotLiquidateHealthyPosition() public {
        vm.startPrank(user);
        engine.depositCollateral{value: 1 ether}();
        engine.mintStableCoin(900 ether);
        vm.stopPrank();

        vm.prank(liquidator);
        vm.expectRevert(StableCoinEngine.HealthFactorOk.selector);
        engine.liquidate(user, 900 ether);
    }

    function testLiquidationAfterPriceCrash() public {
        // User position: 1 ETH collateral, 900 DSC debt.
        vm.startPrank(user);
        engine.depositCollateral{value: 1 ether}();
        engine.mintStableCoin(900 ether);
        vm.stopPrank();

        // Liquidator opens his own big position to get DSC to repay with.
        vm.startPrank(liquidator);
        engine.depositCollateral{value: 10 ether}();
        engine.mintStableCoin(5000 ether);
        vm.stopPrank();

        // Price crashes: user's health factor falls below 1.
        priceFeed.updateAnswer(1500e8);
        assertLt(engine.getHealthFactor(user), 1e18);

        uint256 liquidatorEthBefore = liquidator.balance;

        vm.startPrank(liquidator);
        dsc.approve(address(engine), 900 ether);
        engine.liquidate(user, 900 ether); // repay all of user's debt
        vm.stopPrank();

        // Debt is gone.
        assertEq(engine.stableCoinMinted(user), 0);
        // Liquidator received 900/1500 = 0.6 ETH + 10% bonus = 0.66 ETH.
        assertEq(liquidator.balance, liquidatorEthBefore + 0.66 ether);
        // User keeps the remaining collateral: 1 - 0.66 = 0.34 ETH.
        assertEq(engine.collateralDeposited(user), 0.34 ether);
    }

    function testBurnAndRedeem() public {
        vm.startPrank(user);
        engine.depositCollateral{value: 1 ether}();
        engine.mintStableCoin(500 ether);

        dsc.approve(address(engine), 500 ether);
        engine.burnStableCoin(500 ether); // repay all debt
        assertEq(engine.stableCoinMinted(user), 0);
        assertEq(dsc.balanceOf(user), 0);

        engine.redeemCollateral(1 ether); // take collateral back
        vm.stopPrank();

        assertEq(engine.collateralDeposited(user), 0);
        assertEq(user.balance, 10 ether);
    }

    function testRedeemThatBreaksHealthFactorReverts() public {
        vm.startPrank(user);
        engine.depositCollateral{value: 1 ether}();
        engine.mintStableCoin(900 ether);
        vm.expectRevert(); // removing collateral would break health factor
        engine.redeemCollateral(0.5 ether);
        vm.stopPrank();
    }
}
