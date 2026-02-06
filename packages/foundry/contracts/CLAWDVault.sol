// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDVault
 * @notice Deposit CLAWD, earn yield from reward deposits.
 *         1% burned on withdrawal.
 */
contract CLAWDVault is ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 public constant BURN_BPS = 100; // 1%

    uint256 public totalDeposited;
    uint256 public totalBurned;
    uint256 public totalShares;
    uint256 public totalRewardsAdded;

    mapping(address => uint256) public shares;

    event Deposited(address indexed user, uint256 amount, uint256 sharesIssued);
    event Withdrawn(address indexed user, uint256 amount, uint256 burned);
    event RewardAdded(uint256 amount);

    constructor(address _clawd) {
        clawd = IERC20(_clawd);
    }

    function deposit(uint256 amount) external nonReentrant {
        require(amount > 0, "Zero");
        uint256 bal = clawd.balanceOf(address(this));
        clawd.safeTransferFrom(msg.sender, address(this), amount);

        uint256 s;
        if (totalShares == 0 || bal == 0) {
            s = amount;
        } else {
            s = (amount * totalShares) / bal;
        }

        shares[msg.sender] += s;
        totalShares += s;
        totalDeposited += amount;

        emit Deposited(msg.sender, amount, s);
    }

    function withdraw(uint256 shareAmount) external nonReentrant {
        require(shareAmount > 0 && shares[msg.sender] >= shareAmount, "Bad shares");

        uint256 bal = clawd.balanceOf(address(this));
        uint256 amount = (shareAmount * bal) / totalShares;

        shares[msg.sender] -= shareAmount;
        totalShares -= shareAmount;

        uint256 burnAmt = (amount * BURN_BPS) / 10000;
        uint256 payout = amount - burnAmt;

        if (burnAmt > 0) { clawd.safeTransfer(DEAD, burnAmt); totalBurned += burnAmt; }
        clawd.safeTransfer(msg.sender, payout);

        emit Withdrawn(msg.sender, payout, burnAmt);
    }

    // Anyone can add rewards (increases value per share)
    function addReward(uint256 amount) external nonReentrant {
        require(amount > 0 && totalShares > 0, "Invalid");
        clawd.safeTransferFrom(msg.sender, address(this), amount);
        totalRewardsAdded += amount;
        emit RewardAdded(amount);
    }

    function shareValue(address user) external view returns (uint256) {
        if (totalShares == 0) return 0;
        return (shares[user] * clawd.balanceOf(address(this))) / totalShares;
    }
}
