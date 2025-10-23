// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

/**
 * @title KipuBank
 * @author Hernan Fiorini
 * @notice A secure personal vault contract that allows users to deposit and withdraw ETH with configurable limits
 * @dev Implements security patterns including checks-effects-interactions, custom errors, and PULL over PUSH pattern
 */
contract KipuBank {

    /// @notice Maximum withdrawal amount per transaction
    /// @dev Immutable variable set during deployment
    uint256 public immutable WITHDRAWAL_LIMIT;

    /// @notice Maximum total capacity the bank can hold
    /// @dev Immutable variable set during deployment
    uint256 public immutable BANK_CAP;

    /// @notice Mapping of user addresses to their vault balances
    mapping(address => uint256) private s_vaults;

    /// @notice Mapping of user addresses to their pending withdrawals (PULL pattern)
    /// @dev Users must call claimWithdrawal() to receive their ETH
    mapping(address => uint256) private s_pendingWithdrawals;

    /// @notice Total number of deposits made to the contract
    uint256 private s_totalDeposits;

    /// @notice Total number of withdrawals requested from the contract
    uint256 private s_totalWithdrawals;

    /// @notice Emitted when a user successfully deposits funds
    /// @param user Address of the user who deposited
    /// @param amount Amount deposited in wei
    /// @param newBalance User's new balance after deposit
    event Deposit(address indexed user, uint256 amount, uint256 newBalance);

    /// @notice Emitted when a user requests a withdrawal
    /// @param user Address of the user who requested withdrawal
    /// @param amount Amount requested to withdraw in wei
    /// @param newBalance User's new vault balance after withdrawal request
    event WithdrawalRequested(address indexed user, uint256 amount, uint256 newBalance);

    /// @notice Emitted when a user claims their pending withdrawal
    /// @param user Address of the user who claimed
    /// @param amount Amount claimed in wei
    event WithdrawalClaimed(address indexed user, uint256 amount);

    /// @notice Error thrown when deposit amount is zero
    error KipuBank__DepositAmountMustBeGreaterThanZero();

    /// @notice Error thrown when deposit would exceed bank capacity
    error KipuBank__DepositExceedsBankCap();

    /// @notice Error thrown when withdrawal amount is zero
    error KipuBank__WithdrawalAmountMustBeGreaterThanZero();

    /// @notice Error thrown when withdrawal exceeds the allowed limit per transaction
    error KipuBank__WithdrawalExceedsLimit();

    /// @notice Error thrown when user has insufficient balance
    error KipuBank__InsufficientBalance();

    /// @notice Error thrown when there are no pending withdrawals to claim
    error KipuBank__NoPendingWithdrawals();

    /// @notice Error thrown when ETH transfer fails
    error KipuBank__TransferFailed();

    /// @notice Validates that the amount is greater than zero
    /// @param amount Amount to validate
    modifier validAmount(uint256 amount) {
        if (amount == 0) {
            revert KipuBank__DepositAmountMustBeGreaterThanZero();
        }
        _;
    }

    /// @notice Validates that withdrawal amount is within allowed limit
    /// @param amount Amount to validate
    modifier withinWithdrawalLimit(uint256 amount) {
        if (amount > WITHDRAWAL_LIMIT) {
            revert KipuBank__WithdrawalExceedsLimit();
        }
        _;
    }

    /// @notice Validates that user has sufficient balance
    /// @param amount Amount to validate
    modifier hasSufficientBalance(uint256 amount) {
        if (s_vaults[msg.sender] < amount) {
            revert KipuBank__InsufficientBalance();
        }
        _;
    }

    /// @notice Validates that user has pending withdrawals
    modifier hasPendingWithdrawal() {
        if (s_pendingWithdrawals[msg.sender] == 0) {
            revert KipuBank__NoPendingWithdrawals();
        }
        _;
    }

    /// @notice Initializes the contract with configured limits
    /// @param withdrawalLimit Maximum withdrawal amount per transaction
    /// @param bankCap Maximum total capacity of the bank
    constructor(uint256 withdrawalLimit, uint256 bankCap) {
        WITHDRAWAL_LIMIT = withdrawalLimit;
        BANK_CAP = bankCap;
    }

    /// @notice Allows users to deposit ETH into their personal vault
    /// @dev Follows checks-effects-interactions pattern
    function deposit() external payable validAmount(msg.value) {
        // Checks: Verify that bank capacity won't be exceeded
        if (address(this).balance > BANK_CAP) {
            revert KipuBank__DepositExceedsBankCap();
        }

        // Effects: Update state before any external interaction
        // Cache the new balance to avoid multiple SLOAD operations
        uint256 newBalance;
        unchecked {
            // Safe: we're adding, overflow checked by Solidity ^0.8.0 by default
            // But since we verified capacity above, we can use unchecked for gas savings
            newBalance = s_vaults[msg.sender] + msg.value;
        }
        s_vaults[msg.sender] = newBalance;
        
        unchecked {
            // Safe: s_totalDeposits is extremely unlikely to overflow
            s_totalDeposits++;
        }

        // Interactions: Emit event using cached balance
        emit Deposit(msg.sender, msg.value, newBalance);
    }

    /// @notice Requests a withdrawal from the user's vault (PULL pattern - step 1)
    /// @param amount Amount to withdraw in wei
    /// @dev This function only marks the withdrawal as pending, user must call claimWithdrawal() to receive ETH
    function withdraw(uint256 amount) 
        external 
        validAmount(amount) 
        withinWithdrawalLimit(amount)
        hasSufficientBalance(amount)
    {
        // Effects: Update state (PULL pattern - mark as pending)
        // Cache values to avoid multiple SLOAD/SSTORE operations
        uint256 newVaultBalance;
        uint256 newPendingBalance;
        
        unchecked {
            // Safe: hasSufficientBalance modifier guarantees no underflow
            newVaultBalance = s_vaults[msg.sender] - amount;
            // Safe: adding to pending withdrawals won't overflow in practice
            newPendingBalance = s_pendingWithdrawals[msg.sender] + amount;
        }
        
        s_vaults[msg.sender] = newVaultBalance;
        s_pendingWithdrawals[msg.sender] = newPendingBalance;
        
        unchecked {
            // Safe: s_totalWithdrawals is extremely unlikely to overflow
            s_totalWithdrawals++;
        }

        // Interactions: Emit event using cached balance
        emit WithdrawalRequested(msg.sender, amount, newVaultBalance);
    }

    /// @notice Claims pending withdrawals (PULL pattern - step 2)
    /// @dev Users pull their own funds, preventing reentrancy and DoS attacks
    function claimWithdrawal() external hasPendingWithdrawal {
        // Cache the amount to avoid additional SLOAD
        uint256 amount = s_pendingWithdrawals[msg.sender];

        // Effects: Clear pending withdrawal BEFORE transfer (reentrancy protection)
        s_pendingWithdrawals[msg.sender] = 0;

        // Interactions: Transfer funds using private function
        _transferETH(msg.sender, amount);

        emit WithdrawalClaimed(msg.sender, amount);
    }

    /// @notice Gets the vault balance of a specific user
    /// @param user Address of the user to query
    /// @return User's current balance in wei
    function getVaultBalance(address user) external view returns (uint256) {
        return s_vaults[user];
    }

    /// @notice Gets the pending withdrawal amount for a specific user
    /// @param user Address of the user to query
    /// @return User's pending withdrawal amount in wei
    function getPendingWithdrawal(address user) external view returns (uint256) {
        return s_pendingWithdrawals[user];
    }

    /// @notice Gets the total number of deposits made
    /// @return Total deposits counter
    function getTotalDeposits() external view returns (uint256) {
        return s_totalDeposits;
    }

    /// @notice Gets the total number of withdrawals requested
    /// @return Total withdrawals counter
    function getTotalWithdrawals() external view returns (uint256) {
        return s_totalWithdrawals;
    }

    /// @notice Gets the total balance of the contract
    /// @return Total bank balance in wei
    function getBankBalance() external view returns (uint256) {
        return address(this).balance;
    }

    /// @notice Safely transfers ETH to an address
    /// @param to Recipient address
    /// @param amount Amount to transfer
    /// @dev This function is only called after state is updated (reentrancy protection)
    function _transferETH(address to, uint256 amount) private {
        (bool success, ) = payable(to).call{value: amount}("");
        if (!success) {
            revert KipuBank__TransferFailed();
        }
    }
}