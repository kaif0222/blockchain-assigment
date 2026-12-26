# Assignment 14 — Low-Level Call (`call()`)

Contract A calls a function on contract B using the low-level `call()`,
with hand-encoded calldata, a checked success flag, and decoded return
data.

## Spec

- A calls B via low-level `call` with encoded calldata.
- A checks the success flag and reads the returned data (`abi.decode`).
- B's storage shows where the update happened; A's storage is unchanged.
- A failing call (reverting or non-existent function) is handled, not
  propagated as a revert.

## How it works

A normal Solidity call (`contractB.setValue(42)`) needs B's interface
imported, and if B reverts, A reverts too. A low-level call is manual:

1. **Encode calldata** — `abi.encodeWithSignature("setValue(uint256)", x)`
   builds the bytes B expects: 4-byte function selector + arguments.
2. **Call** — `(bool success, bytes memory returnData) = contractB.call(payload);`
   If B reverts, A keeps running; `success` is simply `false`.
3. **Decode** — `abi.decode(returnData, (uint256))` reads B's return value.

Key point: B's code runs in **B's context** — B's storage is updated,
and inside B, `msg.sender` is contract A's address. A's own `value`
never changes. The tests assert all of this, plus both failure cases
(`alwaysReverts()` and a non-existent function return `success = false`).

Because failure does not auto-revert, you must **always check the
success flag** — ignoring it is a classic bug (e.g. thinking ETH was
sent when it was not).

## Run

```bash
forge build
forge test
```

## Deploy to local Anvil

Start `anvil` in a separate terminal, then:

```bash
forge script script/DeployLowLevelCall.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

(The private key above is Anvil's well-known first test account — local
use only, never use it with real funds.)
