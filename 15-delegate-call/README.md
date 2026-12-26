# Assignment 15 — Delegate Call (`delegatecall()`)

Contract A runs contract B's code against A's own storage, with matching
storage layouts, and we compare both contracts' stored values.

## Spec

- A runs B's code via `delegatecall` with **matching storage layouts**.
- Compare both contracts' stored values afterwards.
- Record which address the delegated code sees as `msg.sender`.

## How it works

`Logic` (B) and `Caller` (A) declare the same variables in the same
order — `num` (slot 0), `sender` (slot 1), `value` (slot 2).
`A.delegateSetVars(logic, newNum)` delegatecalls `Logic.setVars(newNum)`.

Result: A's `num/sender/value` are written, B's storage is untouched,
the recorded `sender` is the original user who called A (not A's
address), and any ETH sent stays in A. Tests assert all of this, plus
the opposite behaviour for a normal `call`.

## `call` vs `delegatecall`

| | `call` | `delegatecall` |
|---|---|---|
| Whose code runs | B's | B's |
| Whose storage is written | B's | **A's** |
| `msg.sender` inside B's code | A's address | **original caller** |
| `msg.value` inside B's code | ETH A forwards | **original value** |
| ETH ends up in | B | **A** |

This is the mechanism behind upgradeable proxies: users keep talking to
one address (the proxy, holding all storage and funds) while the logic
contract behind it can be swapped.

## ⚠️ Storage layout warning

Delegatecall writes by **slot number**, not by variable name. If A's
layout does not match B's exactly — same variables, same order, same
types — B's code will silently overwrite the wrong slots in A and
corrupt its state. This is one of the most dangerous bug classes in
Solidity; never delegatecall into code whose layout you have not
checked, and never delegatecall into untrusted contracts (their code
runs with full control over your storage and balance).

## Run

```bash
forge build
forge test
```

## Deploy to local Anvil

Start `anvil` in a separate terminal, then:

```bash
forge script script/DeployDelegateCall.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```

(The private key above is Anvil's well-known first test account — local
use only, never use it with real funds.)
