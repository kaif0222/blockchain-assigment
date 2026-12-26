# Assignment 07 — Factory Contract

## Spec
A factory contract that deploys a **new ERC-20 token, a new NFT collection,
and a marketplace in ONE transaction**, and records their addresses per
creator so each creator can find their own projects.

## How it works
| Contract | File | Job |
|---|---|---|
| `ProjectFactory` | `src/ProjectFactory.sol` | `createProject(tokenName, tokenSymbol, nftName, nftSymbol)` deploys all three contracts, wires them together, and stores them under `msg.sender`. |
| `SimpleERC20` | `src/SimpleERC20.sol` | The project's payment token (from scratch). Initial supply goes to the creator. |
| `SimpleERC721` | `src/SimpleERC721.sol` | The project's NFT collection (from scratch). Only its marketplace can mint. |
| `Marketplace` | `src/Marketplace.sol` | Same minting marketplace as assignment 06: approve 5 tokens, `buyNFT()` takes 5 and mints one NFT. |

Inside one `createProject()` call the factory:
1. deploys the token (supply minted to the creator),
2. deploys the NFT collection,
3. deploys the marketplace pointing at that token + NFT,
4. sets the marketplace as the NFT's only minter,
5. records `{token, nft, marketplace}` in `projectsOf[creator]`.

Look projects up with `getProjects(creator)` and `getProjectCount(creator)`.

## Tests (`test/ProjectFactory.t.sol`)
- One call creates all three contracts; addresses recorded under the creator.
- A second creator gets separate projects.
- The created marketplace actually works: approve 5 tokens → `buyNFT()` mints.

## Run it
```bash
forge build
forge test
```

Deploy locally: start `anvil` in another terminal, then:
```bash
forge script script/DeployProjectFactory.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
(That key is Anvil's well-known first test account — local use only, never on a real network.)
