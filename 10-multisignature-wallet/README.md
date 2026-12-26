# Assignment 10 — Multisignature Wallet

## Spec
- **3 owners**, a payment needs **2 distinct approvals**.
- An owner submits a payment with `submitTransaction(to, value)`.
- Owners approve with `approveTransaction(txId)`; the same owner approving
  twice does not count (it reverts).
- `executeTransaction(txId)` only works at **>= 2 approvals**;
  **1 approval is insufficient** (execute reverts).
- A completed payment **executes only once** (second execute reverts).
- The wallet receives ETH.

## How it works
`src/MultiSigWallet.sol`:
1. Constructor takes exactly 3 distinct, non-zero owner addresses.
2. `submitTransaction(to, value)` (owner only) stores the proposed payment
   and returns its `txId`.
3. `approveTransaction(txId)` (owner only) records that owner's approval.
   `hasApproved[txId][owner]` stops double-counting.
4. `executeTransaction(txId)` checks `approvals >= 2`, marks the transaction
   executed **before** sending (so it can never run twice), then sends the ETH.
5. `receive()` lets anyone fund the wallet with ETH.

## Tests (`test/MultiSigWallet.t.sol`)
Each spec point has its own test:
- Exactly 3 owners, `REQUIRED_APPROVALS == 2`.
- 2 distinct approvals → payment executes, receiver gets the ETH.
- 1 approval → execute reverts with `"Need 2 approvals"`.
- Same owner approving twice reverts with `"Already approved by you"`.
- Executing a completed payment again reverts with `"Already executed"`.
- Non-owners cannot submit; wallet receives ETH.

## Run it
```bash
forge build
forge test
```

Deploy locally: start `anvil` in another terminal, then:
```bash
forge script script/DeployMultiSigWallet.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
The script uses Anvil's first three test accounts as owners. On a testnet,
replace them with the real owners' addresses first.
(That key is Anvil's well-known first test account — local use only, never on a real network.)
