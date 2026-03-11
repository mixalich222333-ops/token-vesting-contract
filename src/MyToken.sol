// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.28;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol"; 
import {ERC20Burnable} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Burnable.sol";
import {ERC20Pausable} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Pausable.sol";
import {ERC20Permit} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Permit.sol";
import {ERC20Capped} from "@openzeppelin/contracts/token/ERC20/extensions/ERC20Capped.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

/// @title Role-Based Managed Token
/// @author Trofimenko  Maksim
/// @notice ERC20 token with minting, burning and pausing capabilities
/// @dev Uses OpenZeppelin contracts and AccessControl for role management
 
contract MyToken is ERC20, 
                    ERC20Capped, 
                    ERC20Burnable, 
                    ERC20Pausable, 
                    ERC20Permit, 
                    AccessControl{

  /// @notice Roles for creating new tokens and pausing token operations
  /// @dev Can be granted and revoked by DEFAULT_ADMIN_ROLE
  bytes32 public constant MINTER_ROLE = keccak256("MINTER_ROLE"); 
  bytes32 public constant PAUSER_ROLE = keccak256("PAUSER_ROLE"); 

  /// @notice Maximum token supply that can ever exist 
  uint256 private constant MAX_SUPPLY = 1_000_000 * 10**18;

  /// @notice Error when attempting to set zero address as owner
  /// @param provided The address that was passed to constructor
  error InvalidOwner(address provided);

  /// @notice Creates a new token and assigns initial roles
  /// @dev Initializes token with name "MyToken" and symbol "MTK"
  /// @dev Mints 100,000 tokens to the owner address
  /// @param initialOwner Address that will receive initial tokens and all roles
  /// @custom:throws InvalidOwner if zero address is passed

  constructor(address initialOwner)
    ERC20("MyToken", "MTK")
    ERC20Permit("MyToken") 
    ERC20Capped(MAX_SUPPLY)
    AccessControl() 
  {
    
    if (initialOwner == address(0)) 
      {
        revert InvalidOwner(initialOwner);
      }

    _mint(initialOwner, 100_000*10**18);
 
    _grantRole(DEFAULT_ADMIN_ROLE, initialOwner);
    _grantRole(MINTER_ROLE, initialOwner);
    _grantRole(PAUSER_ROLE, initialOwner);
  }

  /// @notice Creates new tokens and sends them to the specified address
  /// @dev Can only be called by MINTER_ROLE
  /// @dev Contract must not be paused
  /// @param to Address receiving the newly minted tokens
  /// @param amount Amount of tokens to mint
  /// @custom:throws AccessControl if caller doesn't have MINTER_ROLE
  /// @custom:throws Pausable if contract is paused

  function mint(address to, uint256 amount) public onlyRole(MINTER_ROLE) whenNotPaused{
      _mint(to, amount);
  }


  /// @notice Pauses all token operations
  /// @dev Can only be called by PAUSER_ROLE
  /// @dev After this function is called, transfers, minting and burning will be blocked
  /// @custom:throws AccessControl if caller doesn't have PAUSER_ROLE
  function pause() public onlyRole(PAUSER_ROLE) {
      _pause();
  }


  /// @notice Resumes token operations after a pause
  /// @dev Can only be called by DEFAULT_ADMIN_ROLE
  /// @custom:throws AccessControl if caller doesn't have DEFAULT_ADMIN_ROLE

  function unpause() public onlyRole(DEFAULT_ADMIN_ROLE) {
      _unpause();
  }


  /// @notice Internal function that updates balances
  /// @dev Overridden to add pause check
  /// @dev Called during all token operations
  /// @param from Address sending tokens (address(0) for minting)
  /// @param to Address receiving tokens (address(0) for burning)
  /// @param amount Amount of tokens 

  function _update(address from, address to, uint256 amount) internal override(ERC20, ERC20Pausable, ERC20Capped) whenNotPaused {
     super._update(from, to, amount); 
  } 



}