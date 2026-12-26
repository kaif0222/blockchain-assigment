# Assignment 09 — Decentralized Lottery

## Spec
- Entry fees paid in **test USDC** (local `MockUSDC`, 6 decimals, **10 USDC** fee).
- Players enter with `enterLottery()`.
- **Chainlink Automation** pattern: `checkUpkeep` (entry period ended +
  players exist + lottery open) and `performUpkeep` starts the draw.
- **Chainlink VRF** pattern: request random words from a coordinator;
  `fulfillRandomWords` picks the winner.
- Winner gets the **whole USDC pot**; the lottery resets and the next
  round opens (players cleared, `round++`).

Chainlink contracts are implemented as minimal local interfaces + a mock
coordinator, so everything runs and tests locally with only forge-std.

## How it works
| Contract | File | Job |
|---|---|---|
| `MockUSDC` | `src/MockUSDC.sol` | Test USDC, 6 decimals (`10 USDC = 10e6`). Open `mint` faucet. |
| `Lottery` | `src/Lottery.sol` | Entry, Automation upkeep, VRF request + callback, payout, reset. |
| `MockVRFCoordinator` | `src/MockVRFCoordinator.sol` | Local VRF stand-in: records requests, delivers a word to the lottery. |
| Interfaces | `src/ChainlinkInterfaces.sol` | Minimal Automation + VRF interfaces. |

Round flow:
1. Player approves 10 USDC, calls `enterLottery()` — fee goes into the pot.
2. Keepers poll `checkUpkeep("")`. It is true only when the interval has
   passed, at least one player entered, and the state is `Open`.
3. A keeper calls `performUpkeep("")` → state becomes `Calculating`,
   lottery requests randomness from the coordinator.
4. Coordinator calls `rawFulfillRandomWords(...)` → winner =
   `players[word % players.length]`, winner receives the entire pot,
   players are cleared, `round` increments, state back to `Open`.

## Tests (`test/Lottery.t.sol`)
- Entering with USDC moves the fee into the pot.
- `checkUpkeep` is false before the period ends; `performUpkeep` reverts early.
- Full draw: warp time → upkeep true → `performUpkeep` requests randomness →
  mock fulfills → winner paid the whole pot → next round open and enterable.

## Run it
```bash
forge build
forge test
```

Deploy locally: start `anvil` in another terminal, then:
```bash
forge script script/DeployLottery.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
(That key is Anvil's well-known first test account — local use only, never on a real network.)
