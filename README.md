# KipuBank - Personal ETH Vault

**KipuBank** is a secure smart contract that allows users to deposit and withdraw Ether (ETH) in personal vaults with configurable security limits.

## Description

KipuBank implements a personal vault system where each user can:

- **Deposit ETH** into their personal vault securely
- **Withdraw ETH** respecting a maximum limit per transaction
- **Query their balance** and bank statistics at any time

The contract applies Solidity security best practices, including:
- Checks-Effects-Interactions pattern
- Custom errors (gas-efficient)
- Immutable variables for configuration
- Events for operation tracking
- Modifiers for validation
- Safe ETH transfers

## 🏗️ Contract Architecture

### Immutable Variables
- `WITHDRAWAL_LIMIT`: Maximum withdrawal amount per transaction
- `BANK_CAP`: Maximum total bank capacity

### State Variables
- `s_vaults`: Mapping that stores each user's balance
- `s_totalDeposits`: Counter of total deposits
- `s_totalWithdrawals`: Counter of total withdrawals

### Main Functions

#### `deposit()` - External Payable
Allows users to deposit ETH into their vault.

#### `withdraw(uint256 amount)` - External
Requests a withdrawal (PULL pattern - Step 1). This marks ETH as pending withdrawal.

#### `claimWithdrawal()` - External
Claims pending withdrawals (PULL pattern - Step 2). User pulls their own ETH.

#### `getVaultBalance(address user)` - External View
Queries a specific user's vault balance.

#### `getPendingWithdrawal(address user)` - External View
Queries a user's pending withdrawal amount.

#### Other view functions:
- `getTotalDeposits()`: Total deposits made
- `getTotalWithdrawals()`: Total withdrawal requests made
- `getBankBalance()`: Total contract balance

### PULL over PUSH Pattern

This contract implements the **Withdrawal Pattern (PULL over PUSH)** for maximum security:

**How it works:**
1. User calls `withdraw(amount)` → Marks ETH as pending
2. User calls `claimWithdrawal()` → Receives their ETH

**Security benefits:**
- Prevents reentrancy attacks
- Prevents DoS if recipient contract reverts
- User controls when they receive funds
- Failures don't block other users

## Deployment Using Remix IDE

### Step 1: Access Remix
Go to [remix.ethereum.org](https://remix.ethereum.org)

### Step 2: Create the Contract File
1. In the File Explorer (left panel), create a new file called `KipuBank.sol`
2. Copy and paste the complete contract code
3. Save the file (Ctrl+S or Cmd+S)

### Step 3: Compile the Contract
1. Go to the "Solidity Compiler" tab (left sidebar)
2. Select compiler version **0.8.20** or higher
3. Click on **"Compile KipuBank.sol"**
4. Verify there are no errors (green checkmark should appear)

### Step 4: Configure MetaMask
1. Install [MetaMask](https://metamask.io/) if you haven't already
2. Switch to a testnet network (recommended: **Sepolia**)
3. Get testnet ETH from a faucet:
   - Sepolia: [sepoliafaucet.com](https://sepoliafaucet.com/)
   - Alternative: [faucets.chain.link](https://faucets.chain.link/)

### Step 5: Deploy the Contract
1. Go to the "Deploy & Run Transactions" tab
2. In "ENVIRONMENT", select **"Injected Provider - MetaMask"**
3. MetaMask will open - connect your account
4. Verify that your Sepolia account appears in "ACCOUNT"

5. **Configure constructor parameters:**
   - Click on the dropdown arrow next to "Deploy"
   - You'll see two input fields:
   
   **WITHDRAWALLIMIT:** `1000000000000000000`
   - This is 1 ETH in wei (1 ETH = 10^18 wei)
   - Users can withdraw maximum 1 ETH per transaction
   
   **BANKCAP:** `100000000000000000000`
   - This is 100 ETH in wei
   - The bank can hold maximum 100 ETH total

6. Click **"transact"** (orange button)
7. Confirm the transaction in MetaMask
8. Wait for deployment confirmation

### Step 6: Verify Deployment
Once deployed, you'll see the contract in "Deployed Contracts" section with:
- Contract address
- All available functions

## Verify Contract on Etherscan

### Automatic Verification (Recommended)
1. Copy your deployed contract address
2. Go to "Plugin Manager" in Remix (left sidebar)
3. Activate "ETHERSCAN - CONTRACT VERIFICATION"
4. Go to the new "Etherscan" tab
5. Enter:
   - Contract address
   - Contract name: `KipuBank`
6. Click "Verify"

### Manual Verification
1. Go to [sepolia.etherscan.io](https://sepolia.etherscan.io/)
2. Search for your contract address
3. Click on "Contract" tab
4. Click "Verify and Publish"
5. Fill in:
   - Compiler Type: Solidity (Single file)
   - Compiler Version: v0.8.20
   - License Type: MIT
6. Paste your complete contract code
7. In "Constructor Arguments ABI-encoded":
   - Go to [abi.hashex.org](https://abi.hashex.org/)
   - Enter: `uint256,uint256`
   - Enter values: `1000000000000000000,100000000000000000000`
   - Copy the result
8. Click "Verify and Publish"

## How to Interact with the Contract

### Using Remix Interface

After deployment, in "Deployed Contracts" you'll see all functions:

#### 1. **Deposit ETH**
- Locate the red `deposit` button
- In the "VALUE" field (above the Deploy button), enter amount in wei:
  - For 0.1 ETH: `100000000000000000`
  - For 0.5 ETH: `500000000000000000`
  - For 1 ETH: `1000000000000000000`
- Click `deposit`
- Confirm transaction in MetaMask
- Wait for confirmation

#### 2. **Check Your Balance**
- Expand `getVaultBalance`
- Enter your wallet address (copy from MetaMask)
- Click `call` (blue button)
- Result shows your balance in wei

#### 3. **Withdraw ETH**
- Expand `withdraw`
- Enter amount in wei (maximum 1 ETH = `1000000000000000000`)
- Click `transact`
- Confirm in MetaMask

#### 4. **View Statistics**
Click these blue buttons to query:
- `getTotalDeposits`: Total number of deposits
- `getTotalWithdrawals`: Total number of withdrawals
- `getBankBalance`: Total ETH in the contract
- `WITHDRAWAL_LIMIT`: View withdrawal limit
- `BANK_CAP`: View bank capacity

### Wei Conversion Helper

| ETH | Wei (value to enter) |
|-----|---------------------|
| 0.01 ETH | 10000000000000000 |
| 0.1 ETH | 100000000000000000 |
| 0.5 ETH | 500000000000000000 |
| 1 ETH | 1000000000000000000 |
| 2 ETH | 2000000000000000000 |

**Tip:** Use [eth-converter.com](https://eth-converter.com/) to convert values

## Events

The contract emits these events (visible in Etherscan and Remix console):

```solidity
event Deposit(address indexed user, uint256 amount, uint256 newBalance);
event Withdrawal(address indexed user, uint256 amount, uint256 newBalance);
```

To see events in Remix:
1. After a transaction, check the console at the bottom
2. Expand the transaction details
3. Look for "logs" section

## Custom Errors

The contract may revert with these errors:

- `KipuBank__DepositAmountMustBeGreaterThanZero()`: Amount must be > 0
- `KipuBank__DepositExceedsBankCap()`: Deposit would exceed bank capacity
- `KipuBank__WithdrawalAmountMustBeGreaterThanZero()`: Withdrawal must be > 0
- `KipuBank__WithdrawalExceedsLimit()`: Withdrawal exceeds per-transaction limit
- `KipuBank__InsufficientBalance()`: Insufficient funds in vault
- `KipuBank__TransferFailed()`: ETH transfer failed

## Testing in Remix

### Test Scenario 1: Successful Deposit
1. Set VALUE to `100000000000000000` (0.1 ETH)
2. Click `deposit`
3. Verify with `getVaultBalance(your_address)`
4. Should show: `100000000000000000`

### Test Scenario 2: Successful Withdrawal
1. First deposit some ETH (e.g., 0.5 ETH)
2. Call `withdraw` with `100000000000000000` (0.1 ETH)
3. Check balance again - should decrease by 0.1 ETH

### Test Scenario 3: Withdrawal Limit Error
1. Deposit 2 ETH
2. Try to withdraw `2000000000000000000` (2 ETH)
3. Should revert with `KipuBank__WithdrawalExceedsLimit()`

### Test Scenario 4: Insufficient Balance Error
1. Try to withdraw more than your balance
2. Should revert with `KipuBank__InsufficientBalance()`

## Security Features

This contract implements multiple security layers:

1. **Checks-Effects-Interactions**: Updates state before transfers
2. **Custom errors**: More gas-efficient than require strings
3. **Safe transfers**: Uses `call` with validation
4. **Immutable variables**: Prevents accidental modifications
5. **Modifiers**: Validates conditions in reusable way
6. **No delegate functions**: Prevents delegatecall vulnerabilities

## License

MIT

## Author

Hernan Fiorini - Web3 Student

## Important Links

- **Remix IDE**: [remix.ethereum.org](https://remix.ethereum.org)
- **Sepolia Faucet**: [sepoliafaucet.com](https://sepoliafaucet.com/)
- **Sepolia Explorer**: [sepolia.etherscan.io](https://sepolia.etherscan.io/)
- **MetaMask**: [metamask.io](https://metamask.io/)
- **Wei Converter**: [eth-converter.com](https://eth-converter.com/)

## Additional Resources

- **Solidity Documentation**: [docs.soliditylang.org](https://docs.soliditylang.org)
- **Remix Documentation**: [remix-ide.readthedocs.io](https://remix-ide.readthedocs.io)
- **Ethereum Testnets**: [ethereum.org/en/developers/docs/networks](https://ethereum.org/en/developers/docs/networks/)

---

**Note**: This project was developed as part of Module 2 exam for the Web3 bootcamp, applying smart contract development best practices.

## Project Checklist

Before submitting, verify you have:

- Created public GitHub repository named `kipu-bank`
- Added contract in `/contracts/KipuBank.sol`
- Included this README.md in repository root
- Deployed contract to testnet (Sepolia recommended)
- Verified contract on block explorer
- Tested all functions work correctly
- Contract includes all required elements:
  - Immutable variables 
  - Storage variables 
  - Mapping 
  - Events 
  - Custom errors 
  - Constructor 
  - Modifier 
  - External payable function 
  - Private function 
  - External view function 