// SPDX-License-Identifier: UNLICENSED
pragma solidity  ^0.8.33;

import {Test} from "forge-std/Test.sol";
import {MyToken} from "../src/MyToken.sol";

// Интерфейс для ошибок (как мы обсуждали)
interface IErrors {
    error ERC20ExceededCap(uint256 increasedSupply, uint256 cap);
    error ERC20InsufficientBalance(address sender, uint256 balance, uint256 needed);
    error ERC20InsufficientAllowance(address spender, uint256 allowance, uint256 needed);
    error EnforcedPause();
    error AccessControlUnauthorizedAccount(address account, bytes32 role);
}

contract MyTokenTest is Test {
    MyToken public token;
    address public alice;
    address public bob;
    
    // Роли для удобства
    bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE");
    bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE");
    bytes32 public constant BURNER_ROLE = keccak256("BURNER_ROLE");
    bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    
    // Константы
    uint256 constant INITIAL_SUPPLY = 100_000 * 10**18;
    uint256 constant MAX_SUPPLY = 1_000_000 * 10**18;
    uint256 constant DECIMALS = 10**18;
    
    function setUp() public {
        // Создаем тестовые аккаунты
        alice = makeAddr("alice");
        bob = makeAddr("bob");
        
        // Деплоим контракт с Alice как owner
        vm.prank(alice);
        token = new MyToken(alice);
         
    }
    
    function test_DeployerHas100kTokens() public view {
        uint256 aliceBalance = token.balanceOf(alice);
        uint256 totalSupply = token.totalSupply();
        
        assertEq(aliceBalance, INITIAL_SUPPLY, "Alice should have 100k tokens");
        assertEq(totalSupply, INITIAL_SUPPLY, "Total supply should be 100k");
    }
    
    function test_AliceCanTransferToBob() public {
        uint256 amount = 45 * DECIMALS;
        
        uint256 aliceBalanceBefore = token.balanceOf(alice);
        uint256 bobBalanceBefore = token.balanceOf(bob);
        
        vm.prank(alice);
        token.transfer(bob, amount);
        
        uint256 aliceBalanceAfter = token.balanceOf(alice);
        uint256 bobBalanceAfter = token.balanceOf(bob);
        
        assertEq(aliceBalanceAfter, aliceBalanceBefore - amount, "Alice balance should decrease");
        assertEq(bobBalanceAfter, bobBalanceBefore + amount, "Bob balance should increase");
    }
    
     function test_TransferMoreThanBalanceReverts() public {
         uint256 aliceBalance = token.balanceOf(alice);
         uint256 tooMuch = aliceBalance + 1;
        
         vm.prank(alice);
         vm.expectRevert(
             abi.encodeWithSelector(
                 IErrors.ERC20InsufficientBalance.selector,
                 alice,
                 aliceBalance,
                 tooMuch
             )
         );
         token.transfer(bob, tooMuch);
     }
    
    function test_ApproveTransferFromFlow() public {
        uint256 approveAmount = 100 * DECIMALS;
        uint256 transferAmount = 50 * DECIMALS;
        uint256 aliceInitialBalance = token.balanceOf(alice);
        
        // Alice approves Bob
        vm.prank(alice);
        token.approve(bob, approveAmount);
        
        // Bob transfers from Alice to himself
        vm.prank(bob);
        token.transferFrom(alice, bob, transferAmount);
        
        // Check remaining allowance
        uint256 remainingAllowance = token.allowance(alice, bob);
        assertEq(remainingAllowance, approveAmount - transferAmount, "Allowance should decrease");
        
        // Check balances
        assertEq(token.balanceOf(bob), transferAmount, "Bob should have received tokens");
        assertEq(
            token.balanceOf(alice), 
            aliceInitialBalance - transferAmount, 
            "Alice balance should decrease"
        );
    }
    
    function test_BobCannotTakeMoreThanAllowance() public {
        uint256 approveAmount = 30 * DECIMALS;
        uint256 transferAmount = 40 * DECIMALS;
        
        // Alice approves 30 tokens to Bob
        vm.prank(alice);
        token.approve(bob, approveAmount);
        
        // Bob tries to transfer 40 tokens (more than allowance)
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(
                IErrors.ERC20InsufficientAllowance.selector,
                bob,
                approveAmount,
                transferAmount
            )
        );
        token.transferFrom(alice, bob, transferAmount);
    }
    
    function test_OnlyMinterRoleCanMint() public {
        // Bob (without MINTER_ROLE) tries to mint
        uint256 mintAmount = 100 * DECIMALS;
        
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(
                IErrors.AccessControlUnauthorizedAccount.selector,
                bob,
                MINTER_ROLE
            )
        );
        token.mint(bob, mintAmount);
    }
    
    function test_MinterCanMintButCannotExceedCap() public {
        uint256 mintAmount = 900_000 * DECIMALS; // 900k tokens
        
        // Alice (with MINTER_ROLE) mints 900k tokens
        vm.prank(alice);
        token.mint(alice, mintAmount);
        
        // Alice should now have 1M total (100k initial + 900k minted)
        assertEq(token.balanceOf(alice), MAX_SUPPLY, "Alice should have max supply");
        assertEq(token.totalSupply(), MAX_SUPPLY, "Total supply should be max");
        
        // Try to mint 1 more token - should revert with ExceededCap
        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(
                IErrors.ERC20ExceededCap.selector,
                MAX_SUPPLY + 1 * DECIMALS,
                MAX_SUPPLY
            )
        );
        token.mint(alice, 1 * DECIMALS);
    }
    
    function test_OnlyPauserRoleCanPause() public {
        // Bob (without PAUSER_ROLE) tries to pause
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(
                IErrors.AccessControlUnauthorizedAccount.selector,
                bob,
                PAUSER_ROLE
            )
        );
        token.pause();
        
        // Alice (with PAUSER_ROLE) pauses
        vm.prank(alice);
        token.pause();
        
        // Check that contract is paused
        assertTrue(token.paused(), "Contract should be paused");
        
        // Try to transfer while paused - should revert
        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(IErrors.EnforcedPause.selector)
        );
        token.transfer(bob, 10);
        
        // Try to mint while paused - should revert
        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(IErrors.EnforcedPause.selector)
        );
        token.mint(alice, 10);
        
        // Try to burn while paused - should revert
        vm.prank(alice);
        vm.expectRevert(
            abi.encodeWithSelector(IErrors.EnforcedPause.selector)
        );
        token.burn(10);
    }
    
    function test_OnlyAdminCanUnpause() public {
        // Alice pauses
        vm.prank(alice);
        token.pause();
        
        // Bob tries to unpause - should revert
        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(
                IErrors.AccessControlUnauthorizedAccount.selector,
                bob,
                DEFAULT_ADMIN_ROLE
            )
        );
        token.unpause();
        
        // Alice (admin) unpauses
        vm.prank(alice);
        token.unpause();
        
        // Check that contract is unpaused
        assertFalse(token.paused(), "Contract should be unpaused");
        
        // Transfer should work now
        vm.prank(alice);
        token.transfer(bob, 10);
        
        // Test passes if no revert
    }
    
}