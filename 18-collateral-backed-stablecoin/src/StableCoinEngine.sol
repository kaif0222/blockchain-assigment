// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {StableCoin} from "./StableCoin.sol";
import {AggregatorV3Interface} from "./AggregatorV3Interface.sol";

/// @title StableCoinEngine
/// @notice Simplified Patrick Collins style collateral-backed stablecoin.
///         1. Deposit ETH as collateral.
///         2. Mint DSC (targets $1) up to half the collateral's dollar
///            value, i.e. 200% collateralization. ETH price comes from
///            a Chainlink-style price feed.
///         3. Health factor = (collateral USD * 50%) / debt.
///            Below 1.0 the position can be liquidated: a liquidator
///            repays the debt and receives the collateral + 10% bonus.
contract StableCoinEngine {
    uint256 public constant LIQUIDATION_THRESHOLD = 50; // 50% -> 200% collateralized
    uint256 public constant LIQUIDATION_BONUS = 10; // 10% bonus for liquidator
    uint256 public constant MIN_HEALTH_FACTOR = 1e18; // 1.0
    uint256 private constant PRECISION = 1e18;
    uint256 private constant ADDITIONAL_FEED_PRECISION = 1e10; // feed has 8 decimals

    StableCoin public immutable stableCoin;
    AggregatorV3Interface public immutable priceFeed;

    mapping(address => uint256) public collateralDeposited; // ETH wei
    mapping(address => uint256) public stableCoinMinted; // debt, in DSC (=$)

    event CollateralDeposited(address indexed user, uint256 amount);
    event CollateralRedeemed(address indexed from, address indexed to, uint256 amount);
    event StableCoinMinted(address indexed user, uint256 amount);
    event StableCoinBurned(address indexed user, uint256 amount);
    event Liquidated(address indexed user, address indexed liquidator, uint256 debtCovered);

    error ZeroAmount();
    error InsufficientCollateral();
    error BreaksHealthFactor(uint256 healthFactor);
    error HealthFactorOk();
    error TransferFailed();

    constructor(address _stableCoin, address _priceFeed) {
        stableCoin = StableCoin(_stableCoin);
        priceFeed = AggregatorV3Interface(_priceFeed);
    }

    // ---------------- user actions ----------------

    /// @notice Deposit ETH collateral.
    function depositCollateral() public payable {
        if (msg.value == 0) revert ZeroAmount();
        collateralDeposited[msg.sender] += msg.value;
        emit CollateralDeposited(msg.sender, msg.value);
    }

    /// @notice Mint DSC against your collateral. Reverts if the position
    ///         would drop below 200% collateralization (health factor < 1).
    function mintStableCoin(uint256 amount) public {
        if (amount == 0) revert ZeroAmount();
        stableCoinMinted[msg.sender] += amount;
        _revertIfHealthFactorBroken(msg.sender);
        stableCoin.mint(msg.sender, amount);
        emit StableCoinMinted(msg.sender, amount);
    }

    /// @notice Convenience: deposit collateral and mint in one call.
    function depositCollateralAndMint(uint256 amountToMint) external payable {
        depositCollateral();
        mintStableCoin(amountToMint);
    }

    /// @notice Repay debt by burning DSC (approve the engine first).
    function burnStableCoin(uint256 amount) public {
        _burnStableCoin(amount, msg.sender, msg.sender);
        _revertIfHealthFactorBroken(msg.sender);
    }

    /// @notice Withdraw collateral, as long as the position stays healthy.
    function redeemCollateral(uint256 amount) public {
        _redeemCollateral(msg.sender, msg.sender, amount);
        _revertIfHealthFactorBroken(msg.sender);
    }

    /// @notice Liquidate an unhealthy position (health factor < 1).
    ///         The liquidator repays `debtToCover` DSC (approve first)
    ///         and receives that much collateral value in ETH + 10% bonus.
    function liquidate(address user, uint256 debtToCover) external {
        uint256 startingHealthFactor = getHealthFactor(user);
        if (startingHealthFactor >= MIN_HEALTH_FACTOR) revert HealthFactorOk();

        // How much ETH is the repaid debt worth? Then add the 10% bonus.
        uint256 tokenAmountFromDebt = getTokenAmountFromUsd(debtToCover);
        uint256 bonus = (tokenAmountFromDebt * LIQUIDATION_BONUS) / 100;
        uint256 totalCollateralToRedeem = tokenAmountFromDebt + bonus;

        _redeemCollateral(user, msg.sender, totalCollateralToRedeem);
        _burnStableCoin(debtToCover, user, msg.sender);

        emit Liquidated(user, msg.sender, debtToCover);
    }

    // ---------------- internal helpers ----------------

    function _redeemCollateral(address from, address to, uint256 amount) internal {
        if (collateralDeposited[from] < amount) revert InsufficientCollateral();
        collateralDeposited[from] -= amount;
        emit CollateralRedeemed(from, to, amount);
        (bool success,) = payable(to).call{value: amount}("");
        if (!success) revert TransferFailed();
    }

    function _burnStableCoin(uint256 amount, address onBehalfOf, address dscFrom) internal {
        stableCoinMinted[onBehalfOf] -= amount;
        // Pull DSC from the payer into the engine, then burn it.
        bool success = stableCoin.transferFrom(dscFrom, address(this), amount);
        if (!success) revert TransferFailed();
        stableCoin.burn(amount);
        emit StableCoinBurned(onBehalfOf, amount);
    }

    function _revertIfHealthFactorBroken(address user) internal view {
        uint256 healthFactor = getHealthFactor(user);
        if (healthFactor < MIN_HEALTH_FACTOR) {
            revert BreaksHealthFactor(healthFactor);
        }
    }

    // ---------------- views / math ----------------

    /// @notice Dollar value of an ETH amount, scaled to 1e18.
    ///         Feed answer has 8 decimals, so multiply by 1e10.
    function getUsdValue(uint256 ethAmount) public view returns (uint256) {
        (, int256 price,,,) = priceFeed.latestRoundData();
        return ((uint256(price) * ADDITIONAL_FEED_PRECISION) * ethAmount) / PRECISION;
    }

    /// @notice How much ETH a dollar amount is worth.
    function getTokenAmountFromUsd(uint256 usdAmount) public view returns (uint256) {
        (, int256 price,,,) = priceFeed.latestRoundData();
        return (usdAmount * PRECISION) / (uint256(price) * ADDITIONAL_FEED_PRECISION);
    }

    function getAccountInformation(address user) public view returns (uint256 totalMinted, uint256 collateralValueUsd) {
        totalMinted = stableCoinMinted[user];
        collateralValueUsd = getUsdValue(collateralDeposited[user]);
    }

    /// @notice Health factor scaled to 1e18. >= 1e18 is safe, < 1e18 can
    ///         be liquidated. No debt means infinite health.
    function getHealthFactor(address user) public view returns (uint256) {
        (uint256 totalMinted, uint256 collateralValueUsd) = getAccountInformation(user);
        if (totalMinted == 0) return type(uint256).max;
        uint256 collateralAdjusted = (collateralValueUsd * LIQUIDATION_THRESHOLD) / 100;
        return (collateralAdjusted * PRECISION) / totalMinted;
    }
}
