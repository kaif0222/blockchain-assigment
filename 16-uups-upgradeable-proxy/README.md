# Assignment 16 — UUPS Upgradeable Proxy

## Spec
Deploy a **Counter** behind a **UUPS proxy**, set its value through the
proxy, upgrade to a second implementation that **adds a function**, then
use the **same proxy address** to check the old value is preserved and
try the new function.

## How it works
- `src/ERC1967Proxy.sol` — minimal proxy. Stores the implementation
  address in the ERC-1967 slot and forwards every call with
  `delegatecall`, so implementation code runs on the proxy's storage.
- `src/UUPSUpgradeable.sol` — minimal UUPS base. The upgrade function
  (`upgradeToAndCall`) lives in the implementation; `onlyProxy` makes
  sure it is only called through the proxy, and `proxiableUUID`
  (ERC-1822) checks the new implementation is also UUPS.
- `src/CounterV1.sol` — `initialize(owner)` instead of a constructor,
  `setNumber()`, `number`, `version()` = 1. Only the owner can upgrade
  (`_authorizeUpgrade`). The implementation itself is locked in its
  constructor so it cannot be initialized directly.
- `src/CounterV2.sol` — inherits V1 (same storage layout, values
  preserved) and adds `increment()`; `version()` = 2.

Key idea: users always use the proxy address. Upgrading only changes
which implementation the proxy points at; storage stays in the proxy.

## Run
```bash
forge build
forge test
```

## Deploy to local Anvil
Start `anvil` in a separate terminal, then:
```bash
forge script script/DeployUUPSProxy.s.sol \
  --rpc-url http://127.0.0.1:8545 --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
The script deploys V1 behind the proxy, sets 42, upgrades to V2, and
logs the preserved value plus the new `increment()` result.
