# Token Vesting Contract

A simple but secure vesting contract I built while learning Solidity. It lets you lock tokens and release them over time - useful for team allocations, investor locks, or anything similar.

## What it does

You know how startups give tokens to employees but don't want them to sell everything on day one? This contract handles that:

- **Cliff period** - tokens stay locked for X days (like a probation period)
- **Linear vesting** - after cliff, tokens unlock gradually every day
- **Revocable option** - can cancel and get back unvested tokens (if you need this)
- **Role-based access** - different people can have different permissions

## The contracts
Two simple contracts that work together:
```
  MyToken.sol     # The token itself (ERC20 with some standard extensions)
  MyVesting.sol   # The vesting logic (works with any ERC20 token)
```

### MyToken.sol
Just a standard ERC20 with:
  Burnable 
  Pausable 
  Permit
  Capped supply (max 1 million tokens)
  Roles for minting and pausing

### MyVesting.sol
This is where the magic happens:
  Create vesting schedules with custom parameters
  Release tokens when they become available
  Revoke schedules (if they're marked revocable)
  Check how many tokens are claimable at any time

## Roles explained

**MyToken:**
   `MINTER_ROLE` - can create new tokens
   `PAUSER_ROLE` - can pause transfers (emergency button)
   `DEFAULT_ADMIN_ROLE` - admin, can assign roles

**MyVesting:**
   `VESTING_MANAGER_ROLE` - can create and revoke schedules
   `DEFAULT_ADMIN_ROLE` - admin

## Status

This is a work in progress. Tests pass, but I'm still adding features:
- [x] Create schedules
- [x] Basic tests
- [x] Events for tracking
- [ ] Release function (coming next)
- [ ] Revoke function
- [ ] More edge case tests


 ## Known limitations

- No batch operations (can't create 100 schedules at once)
- Gas costs could be optimized
- Need more tests for edge cases (working on it)

## License

UNLICENSED - do whatever you want with it, but no warranties.

## Tech stack

- **Solidity 0.8.28** - the language
- **OpenZeppelin** - audited building blocks (why reinvent the wheel?)
- **Foundry** - fast testing framework (much better than Hardhat for my needs)
 

