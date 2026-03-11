// SPDX-License-Identifier: UNLICENSED
 pragma solidity ^0.8.33;

 import {Test, console} from "forge-std/Test.sol";
 import {MyVesting} from "../src/MyVesting.sol";
 import {MyToken} from "../src/MyToken.sol";

 interface IErrors {
        error InvalidOwner(address provided);
        error InvalidVestingBeneficiary(address beneficiary);
        error InvalidAmount();
        error InvalidDurationAndCliffValues();
        error AccessControlUnauthorizedAccount(address account, bytes32 role);
    }

 contract VestingTest is Test {
     MyVesting public myVesting;
     MyToken public token;

     //test accounts
     address public alice;
     address public bob; 

     //roles
     bytes32 public constant VESTING_MANAGER_ROLE = keccak256("VESTING_MANAGER_ROLE"); //может создавать и отзывать графики вестинга
     bytes32 public constant DEFAULT_ADMIN_ROLE = 0x00;
    
    //events
     event VestingScheduleCreated( uint256 indexed scheduleId
                                 , address indexed beneficiary
                                 , uint256 totalAmount
                                 , uint256 start
                                 , uint256 duration
                                 , uint256 cliff);
    

      function setUp() public {
         alice = makeAddr("alice");
         bob = makeAddr("bob");

         vm.prank(alice);
         token = new MyToken(alice);
         myVesting = new MyVesting(address(token), alice);    
      }
  

    function test_createVesting_Revert_WithoutManagerRole() public {
        address beneficiaryAddr = address(0);
        uint256 start = 1774990800;  // April 1st
        uint256 amount = 0;
        uint256 cliff = 180;
        uint256 duration = 360;
        bool revocable = false;

        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(
                IErrors.AccessControlUnauthorizedAccount.selector,
                bob,
                VESTING_MANAGER_ROLE
            )
         );

        myVesting.createVestingSchedule(
            beneficiaryAddr,
            start, // April 1st
            cliff,
            duration,
            amount,
            revocable
        );
    }

    function test_createVesting_Revert_InvalidBeneficiary() public {
        address beneficiaryAddr = address(0);
        uint256 start = 1774990800;  // April 1st
        uint256 amount = 0;
        uint256 cliff = 180;
        uint256 duration = 360;
        bool revocable = false;

        // giving to bob manager's role
        vm.prank(alice);
        myVesting.grantRole(VESTING_MANAGER_ROLE, bob);

        vm.prank(bob);
        vm.expectRevert(
            abi.encodeWithSelector(
                IErrors.InvalidVestingBeneficiary.selector,
                beneficiaryAddr
            )
        );

        myVesting.createVestingSchedule(
            beneficiaryAddr,
            start,
            cliff,
            duration,
            amount,
            revocable
        );
    }

    function test_createVesting_Revert_ZeroAmount() public {
        address beneficiaryAddr = address(1);
        uint256 start = 1774990800;  // April 1st
        uint256 amount = 0;
        uint256 cliff = 180;
        uint256 duration = 360;
        bool revocable = false;

        vm.prank(alice);
        myVesting.grantRole(VESTING_MANAGER_ROLE, bob);

        vm.prank(bob);
        vm.expectRevert(IErrors.InvalidAmount.selector);

        myVesting.createVestingSchedule(
            beneficiaryAddr,
            start,
            cliff,
            duration,
            amount,
            revocable
        );
    }

    function test_createVesting_Revert_InvalidDurationAndCliff() public {
        address beneficiaryAddr = address(1);
        uint256 start = 1774990800;  // April 1st
        uint256 amount = 1;
        uint256 cliff = 180;
        uint256 duration = 90; // duration < cliff = revert
        bool revocable = false;

        vm.prank(alice);
        myVesting.grantRole(VESTING_MANAGER_ROLE, bob);

        vm.prank(bob);
        vm.expectRevert(IErrors.InvalidDurationAndCliffValues.selector);

        myVesting.createVestingSchedule(
            beneficiaryAddr,
            start,
            cliff,
            duration,
            amount,
            revocable
        );
    }

     function test_createVesting_returns_correct_Id() public {
         address beneficiaryAddr =  address(1);
         uint256 amount = 1 ether;
         uint256 start = 1774990800;  // April 1st
         uint256 cliff = 180;
         uint256 duration = 360; 
         bool revocable = false;

         uint256 scheduleId;

         vm.prank(alice); 
         token.approve(address(myVesting), 100 * 10 **18); 
  
         vm.prank(alice); 
         vm.expectEmit(true, true, false, true);
         emit VestingScheduleCreated(1, beneficiaryAddr, amount, start, duration, cliff); 
         scheduleId= myVesting.createVestingSchedule( beneficiaryAddr,
                                                     start,
                                                     cliff,
                                                     duration,
                                                     amount,
                                                     revocable 
                 );
         assertEq(scheduleId,1); 
     }


 }
