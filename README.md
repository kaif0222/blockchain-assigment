# Blockchain & Smart Contract Development — Assignments

All 21 assignments from the official assignment list (prepared by
Muhammad Sameer), in list order. Each folder is its own Foundry project
with simple, normal-complexity code: contract(s) in `src/`, tests in
`test/` proving every point in the assignment description, deploy
script in `script/`, and a README explaining the assignment and how to
run it. Assignment 01 is theory: a written answer in `ASSIGNMENT.md`.

Only dependency is `forge-std`. Where real projects use OpenZeppelin
or Chainlink (VRF, Automation, price feeds, CCIP), a minimal local
interface + mock is included so every project builds and tests on its
own — each README explains the real service and the substitution.

| # | Folder | Assignment |
|---|--------|-----------|
| 01 | 01-blockchain-fundamentals | Blockchain fundamentals (written: trace a Bitcoin payment, Ethereum model) |
| 02 | 02-solidity-programming | Solidity programming (store value, update, event; read vs transaction) |
| 03 | 03-fund-me | Fund Me contract |
| 04 | 04-erc20-token | ERC-20 token |
| 05 | 05-erc721-nft | ERC-721 NFT |
| 06 | 06-nft-marketplace | NFT marketplace (approve 5 ERC-20, mint NFT) |
| 07 | 07-factory-contract | Factory contract (token + NFT + marketplace in one tx) |
| 08 | 08-foundry-development-testing-deployment | Foundry development, testing, and deployment (Anvil + Cast + testnet) |
| 09 | 09-decentralized-lottery | Decentralized lottery (test USDC, Automation + VRF) |
| 10 | 10-multisignature-wallet | Multisignature wallet (3 owners, 2 approvals) |
| 11 | 11-eip191-signed-data | EIP-191 — Signed data |
| 12 | 12-eip712-typed-structured-data | EIP-712 — Typed structured data |
| 13 | 13-eip3009-transfer-with-authorization | EIP-3009 — Transfer with authorization |
| 14 | 14-low-level-call | Low-level call — call() |
| 15 | 15-delegate-call | Delegate call — delegatecall() |
| 16 | 16-uups-upgradeable-proxy | UUPS upgradeable proxy (Counter V1 -> V2) |
| 17 | 17-wrapped-ethereum | Wrapped Ethereum (WETH) |
| 18 | 18-collateral-backed-stablecoin | Collateral-backed stablecoin — Patrick Collins project |
| 19 | 19-custom-stablecoin-fee-uups | Custom stablecoin-minting fee and UUPS upgrade ($1 fee) |
| 20 | 20-chainlink-ccip-token-bridge | Chainlink CCIP token bridge |
| 21 | 21-custom-cross-chain-bridge | Custom cross-chain bridge |

## How to run any assignment

```bash
cd 02-solidity-programming
forge build
forge test
```

Deploy to a local chain: start `anvil` in a separate terminal, then
use the deploy command in that folder's README.

Total: 106 tests, all passing. All deploy scripts verified on local Anvil.
