# Assignment 18 — Collateral-Backed Stablecoin

## Spec
Deposit ETH collateral, value it with a price feed, mint a
dollar-targeting stablecoin at 200% collateralization, track a health
factor, show a price drop changing the health factor, and liquidate
positions whose health factor falls below 1.

## How it works (simplified Patrick Collins style)
- `src/StableCoin.sol` — ERC-20 "DSC" targeting $1. Only the owner
  (the engine) can mint/burn.
- `src/AggregatorV3Interface.sol` — minimal Chainlink feed interface.
  `test/mocks/MockV3Aggregator.sol` is a local fake feed ($2,000/ETH)
  whose price can be changed to simulate a crash.
- `src/StableCoinEngine.sol` — the logic:
  - `depositCollateral()` — lock ETH.
  - `mintStableCoin(amount)` — mint up to half the collateral's dollar
    value (200% collateralization).
  - Health factor = (collateral USD × 50%) / debt. Below 1.0 is unsafe.
  - `burnStableCoin()` repays debt, `redeemCollateral()` withdraws ETH.
  - `liquidate(user, debtToCover)` — anyone can repay an unhealthy
    user's debt and receives that value in ETH **+ 10% bonus**.

Example from the tests: deposit 1 ETH at $2,000, mint 900 DSC
(health factor 1.11). ETH crashes to $1,500, health factor falls to
0.83, and a liquidator repays the 900 DSC and receives 0.66 ETH.

## Run
```bash
forge build
forge test
```

## Deploy to local Anvil
Start `anvil` in a separate terminal, then:
```bash
forge script script/DeployStableCoin.s.sol \
  --rpc-url http://127.0.0.1:8545 --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
On Sepolia, use the real Chainlink ETH/USD feed address instead of the mock.
