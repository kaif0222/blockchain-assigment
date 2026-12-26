# Assignment 19 — Custom Stablecoin Minting Fee + UUPS Upgrade

## Spec
A collateral-backed stablecoin that charges a **flat $1 fee per
successful mint**, sent to a treasury. The engine sits behind a **UUPS
proxy**: deploy V1 with fee-free minting, open a borrower position,
upgrade to V2 introducing the fee, and verify the proxy address,
collateral and debt are preserved and the next mint pays $1 to treasury.

## Fee model (documented choice)
Minting `X` DSC increases debt by the full `X`. In V2, **1 DSC ($1) of
that amount goes to the treasury and the borrower receives `X - 1`**.
The fee is flat — the same $1 whether you mint $10 or $10,000 — and is
charged on every successful mint. Mints of $1 or less revert.

## How it works
- `src/StableCoin.sol` — ERC-20 DSC; its owner is the **proxy address**,
  so mint/burn permission survives the engine upgrade.
- `src/StableCoinEngineV1.sol` — collateral engine (200%
  collateralization, health factor, mock $2,000 ETH feed) behind the
  proxy. `_mintFee()` returns 0 in V1.
- `src/StableCoinEngineV2.sol` — inherits V1 (identical storage layout)
  and overrides `_mintFee()` to return `1e18` ($1).
- `src/ERC1967Proxy.sol`, `src/UUPSUpgradeable.sol` — minimal local
  proxy/UUPS pieces (same as assignment 16). Only the owner can upgrade.

## Run
```bash
forge build
forge test
```

## Deploy to local Anvil
Start `anvil` in a separate terminal, then:
```bash
forge script script/DeployStableCoinFeeUUPS.s.sol \
  --rpc-url http://127.0.0.1:8545 --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
The script opens a position on V1, upgrades to V2, mints again, and logs
the treasury balance before (0) and after ($1 fee).
