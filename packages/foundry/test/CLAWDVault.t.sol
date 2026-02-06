// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDVault.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDVaultTest is Test {
    CLAWDVault public vault;
    MockCLAWD public clawd;
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant AMT = 100_000 * 1e18;

    function setUp() public {
        clawd = new MockCLAWD();
        vault = new CLAWDVault(address(clawd));
        clawd.transfer(alice, 10e24);
        clawd.transfer(bob, 10e24);
        vm.prank(alice); clawd.approve(address(vault), type(uint256).max);
        vm.prank(bob); clawd.approve(address(vault), type(uint256).max);
    }

    function test_Deposit() public {
        vm.prank(alice); vault.deposit(AMT);
        assertEq(vault.shares(alice), AMT);
        assertEq(vault.totalShares(), AMT);
    }

    function test_Withdraw() public {
        vm.prank(alice); vault.deposit(AMT);
        uint256 before = clawd.balanceOf(alice);
        vm.prank(alice); vault.withdraw(AMT);
        uint256 burn = AMT / 100;
        assertEq(clawd.balanceOf(alice), before + AMT - burn);
    }

    function test_RewardIncreasesValue() public {
        vm.prank(alice); vault.deposit(AMT);
        vm.prank(bob); vault.addReward(AMT); // double the vault
        uint256 val = vault.shareValue(alice);
        assertEq(val, AMT * 2); // alice's shares now worth 2x
    }

    function test_BurnOnWithdraw() public {
        vm.prank(alice); vault.deposit(AMT);
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); vault.withdraw(AMT);
        assertEq(clawd.balanceOf(DEAD), deadBefore + AMT / 100);
    }

    function test_MultipleDepositors() public {
        vm.prank(alice); vault.deposit(AMT);
        vm.prank(bob); vault.deposit(AMT);
        assertEq(vault.totalShares(), AMT * 2);
        assertEq(vault.shares(alice), AMT);
        assertEq(vault.shares(bob), AMT);
    }

    function test_RevertZeroDeposit() public {
        vm.prank(alice);
        vm.expectRevert(bytes("Zero"));
        vault.deposit(0);
    }
}
