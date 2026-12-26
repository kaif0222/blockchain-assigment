# Assignment 22 — Escrow Contract

A simple escrow contract built with Solidity and Foundry.

## How it works

1. The buyer deploys the contract with the seller and arbiter addresses.
2. The buyer deposits ETH using `deposit()`. The funds stay locked in the contract.
3. When the buyer receives the goods/service, they call `confirmDelivery()` and the funds are released to the seller.
4. If there is a dispute, the arbiter can either release the funds to the seller with `releaseToSeller()` or refund the buyer with `refundBuyer()`.

## States

- `AWAITING_PAYMENT` — contract deployed, waiting for the buyer's deposit
- `AWAITING_DELIVERY` — funds locked, waiting for delivery confirmation
- `COMPLETE` — funds released to the seller
- `REFUNDED` — funds returned to the buyer

## Run tests

```shell
forge test
```

## Deploy

```shell
SELLER_ADDRESS=<seller> ARBITER_ADDRESS=<arbiter> forge script script/DeployEscrow.s.sol --broadcast
```
