# 02 — Solidity Programming

## Spec

Write a contract that stores a value, lets anyone update it, emits an event
when it changes, and lets anyone read it back. Explain the difference
between reading state and sending a transaction.

## How it works

`src/ValueStorage.sol` stores one `uint256` in contract storage.

- `setValue(newValue)` — stores the new value and emits
  `ValueChanged(oldValue, newValue, updatedBy)`, where `updatedBy` is
  `msg.sender`, the caller.
- `getValue()` — a `view` function that returns the stored value.

## Reading state vs sending a transaction

These are the two fundamentally different ways to interact with a contract:

**Reading state (a view call)**

- `getValue()` is marked `view`: it reads storage but cannot change it.
- When you call it from a wallet, website, or `cast call`, it runs locally
  on a single node as an `eth_call`. It is **not** sent to the network,
  **not** mined into a block, and costs **no gas** — it is free.
- The result comes back immediately, and nothing on-chain changes. A
  thousand people can read at the same time without affecting each other.
- Because it is not recorded on-chain, a view call cannot emit events that
  anyone else can see.

**Sending a transaction (a state change)**

- `setValue(42)` changes storage, so it must be sent as a signed
  **transaction**. It is broadcast to the network, picked up by a validator,
  executed, and **mined into a block** — permanently recorded on-chain.
- The sender pays **gas** for the computation and storage. The more state a
  transaction writes, the more gas it costs.
- The `ValueChanged` event is written into the transaction's logs inside
  that block, so any app can later prove the value changed, from what, to
  what, and who changed it.

Short version: reads are free, instant, and invisible; writes cost gas,
take time to be mined, and are permanent public records.

## Run it

```bash
forge build
forge test
```

Deploy to a local chain (start `anvil` in a separate terminal first):

```bash
forge script script/DeployValueStorage.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

(The key above is Anvil's well-known first test account — local use only,
never use it on a real network.)
