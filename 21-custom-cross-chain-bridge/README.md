# Assignment 21 — Custom Cross-Chain Bridge

## Spec
Build a cross-chain bridge without Chainlink: **burn** tokens on the
source chain, an authorized backend **relayer** relays the confirmed
transfer, the matching amount is **minted** on the destination chain,
and **transfer IDs** guarantee each transfer is processed once.

## How it works
- `src/BridgeToken.sol` — ERC-20 where only the bridge can mint/burn.
- `src/Bridge.sol` — deployed on both chains:
  1. `lock(amount, recipient, destinationChainId)` — user approves the
     bridge, tokens are burned, and a `BridgeLocked` event is emitted
     with a unique `transferId`.
  2. The backend relayer watches for `BridgeLocked`, waits for
     confirmations, then calls `release(transferId, recipient, amount)`
     on the destination bridge.
  3. `release()` is relayer-only, checks `processedTransfers[transferId]`
     (replay reverts), marks it processed, and mints to the recipient.

Combined supply across both chains stays constant: burning on A and
minting on B only moves supply. Trade-off vs CCIP (assignment 20): the
relayer is a trusted backend — if it is compromised or offline,
transfers can be faked or stuck. That trust assumption is the main
thing to explain to the teacher.

## Run
```bash
forge build
forge test
```

## Deploy to local Anvil
Start `anvil` in a separate terminal, then:
```bash
forge script script/DeployBridge.s.sol \
  --rpc-url http://127.0.0.1:8545 --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
