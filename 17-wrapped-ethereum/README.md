# Assignment 17 — Wrapped Ethereum (WETH)

## Spec
Deposit ETH and mint **1 WETH per 1 ETH**; unwrap part of the balance by
burning WETH and receiving the same amount of ETH back.

## How it works
ETH is not an ERC-20 token, so DeFi contracts cannot handle it like
other tokens. `src/WETH.sol` wraps it:
- `deposit()` (payable) — mints WETH equal to `msg.value`.
- `receive()` — sending ETH directly to the contract also wraps it.
- `withdraw(amount)` — burns `amount` WETH and sends the same ETH back.
  State is updated before sending ETH (reentrancy safety).
- Full ERC-20 core: `transfer`, `approve`, `transferFrom`, `balanceOf`,
  `allowance`, `totalSupply`.

Invariant: the contract's ETH balance always equals `totalSupply`, so
every WETH is backed 1:1. Tests prove: deposit 2 ETH -> 2 WETH,
withdraw 0.5 -> balances correct, backing == supply.

## Run
```bash
forge build
forge test
```

## Deploy to local Anvil
Start `anvil` in a separate terminal, then:
```bash
forge script script/DeployWETH.s.sol \
  --rpc-url http://127.0.0.1:8545 --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
