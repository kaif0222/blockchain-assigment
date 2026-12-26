# Assignment 08 — Foundry Development, Testing, and Deployment

## Spec
Practise the full Foundry workflow on a small contract (`SimpleBank` —
deposit ETH, withdraw ETH):
1. **Build** with `forge build`.
2. **Test** with `forge test` — including a successful call AND a call that
   should revert (`vm.expectRevert`).
3. **Deploy locally** to Anvil with a script.
4. **Read state with Cast** (`cast call`) and change state (`cast send`).
5. Have the deployment script ready for a **testnet**.

## The contract
`src/SimpleBank.sol`: `deposit()` (payable, must be > 0), `withdraw(amount)`
(reverts with `"Not enough balance"` if you take out more than you put in),
`getBalance(user)`.

## Step by step

### 1. Build
```bash
forge build
```
Compiles everything in `src/`. Fix any compiler errors it reports.

### 2. Test
```bash
forge test
```
Expected output (real run):
```
Ran 4 tests for test/SimpleBank.t.sol:SimpleBankTest
[PASS] testDepositWorks()
[PASS] testDepositZeroReverts()
[PASS] testWithdrawTooMuchReverts()
[PASS] testWithdrawWorks()
Suite result: ok. 4 passed; 0 failed; 0 skipped
```
Two tests check successful calls (deposit, withdraw). Two check calls that
**should revert**, using `vm.expectRevert("...")` before the failing call —
for example withdrawing 2 ether after depositing only 1 ether.

### 3. Start a local chain (Anvil)
In a **separate terminal** (leave it running):
```bash
anvil
```
Anvil prints 10 test accounts with fake ETH. Account 0 is always:
- Address: `0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266`
- Private key: `0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80`

That key is public knowledge and only works on your local Anvil.
**Never** use it (or any key printed in a README) on a real network.

### 4. Deploy to Anvil
Back in the project terminal:
```bash
forge script script/DeploySimpleBank.s.sol \
  --rpc-url http://127.0.0.1:8545 \
  --broadcast \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
```
Real output pattern:
```
SimpleBank deployed at: 0x5FbDB2315678afecb367f032d93F642f64180aa3
ONCHAIN EXECUTION COMPLETE & SUCCESSFUL.
```
Copy the deployed address — you need it for Cast. (On a fresh Anvil the
first deployment from account 0 always lands at that same address.)

### 5. Read state with Cast (`cast call` — free, no transaction)
```bash
cast call 0x5FbDB2315678afecb367f032d93F642f64180aa3 \
  "getBalance(address)(uint256)" \
  0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 \
  --rpc-url http://127.0.0.1:8545
# -> 0        (nothing deposited yet)
```

### 6. Change state with Cast (`cast send` — a real transaction)
Deposit 0.1 ether:
```bash
cast send 0x5FbDB2315678afecb367f032d93F642f64180aa3 \
  "deposit()" --value 0.1ether \
  --rpc-url http://127.0.0.1:8545 \
  --private-key 0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80
# -> status  1 (success)
```
Read the balance again (step 5) and it now returns:
```
100000000000000000 [1e17]     <- 0.1 ether, in wei
```

### 7. Deploy to a testnet (e.g. Sepolia)
The **same script** works — only the RPC URL and key change. Put your own
values in environment variables first (get a Sepolia RPC URL from a provider
like Alchemy/Infura, and use a wallet that holds testnet ETH from a faucet):
```bash
export SEPOLIA_RPC_URL="https://eth-sepolia.g.alchemy.com/v2/YOUR_API_KEY"
export PRIVATE_KEY="0xYOUR_OWN_TESTNET_PRIVATE_KEY"

forge script script/DeploySimpleBank.s.sol \
  --rpc-url $SEPOLIA_RPC_URL \
  --broadcast \
  --private-key $PRIVATE_KEY
```
- `$SEPOLIA_RPC_URL` = the address of a Sepolia node your transactions go through.
- `$PRIVATE_KEY` = **your own** testnet wallet key. Never share it, never
  commit it to GitHub, and never use a mainnet key for class work.
