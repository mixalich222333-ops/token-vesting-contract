// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.33; 

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";


contract MyVesting is AccessControl, ReentrancyGuard {

    /*--======VARIABLES======--*/
    bytes32 public constant VESTING_MANAGER_ROLE = keccak256("VESTING_MANAGER_ROLE"); //может создавать и отзывать графики вестинга
    IERC20 public immutable TOKEN; // "MyToken" token

    /*--======ERRORS======--*/
    error InvalidOwner(address provided);
    error InvalidVestingBeneficiary(address beneficiary);
    error InvalidAmount();
    error InvalidDurationAndCliffValues();

    
    /*--======EVENTS======--*/
    event VestingScheduleCreated(  uint256 indexed scheduleId
                                 , address indexed beneficiary
                                 , uint256 totalAmount
                                 , uint256 start
                                 , uint256 duration
                                 , uint256 cliff);

    /*--======VARIABLES======--*/
    struct VestingSchedule {
                            bool    initialized;        // Флаг существования 
                            address beneficiary;        // Адрес получателя (beneficiary)
                            uint256 cliff;              // Длительность клифа в секундах (cliff)
                            uint256 start;              // Время старта (timestamp)
                            uint256 duration;           // Общая длительность вестинга в секундах (duration)
                            uint256 totalAmount;        // Общее количество токенов (totalAmount)
                            uint256 released;           // Сколько уже выпущено (released)
                            bool    revocable;          // Возможность отзыва (revocable)
                            bool    revoked;            // Флаг отзыва (revoked)
                          }

    mapping(uint256 => VestingSchedule) public schedules; 
    uint256 public scheduleId;



    /*--======CONSTRUCTOR======--*/
    constructor(address _token, address admin) 
      {
        TOKEN = IERC20(_token);  //making an interface of "MyToken" to be able calling ERC20 functions from it
        if (admin == address(0)) { 
            revert InvalidOwner(admin); 
          }

        _grantRole(DEFAULT_ADMIN_ROLE, admin);
        _grantRole(VESTING_MANAGER_ROLE, admin);
    }

    

    function createVestingSchedule (  address _beneficiary
                                    , uint256 _start
                                    , uint256 _cliff
                                    , uint256 _duration
                                    , uint256 _amount
                                    , bool    _revocable
                                    )  external onlyRole(VESTING_MANAGER_ROLE) returns(uint256) {

        //адрес не нулевой, amount > 0, duration > 0, cliff <= duration
        if (_beneficiary == address(0)) {
            revert InvalidVestingBeneficiary(_beneficiary);
          }

        if (_amount <= 0) {
            revert InvalidAmount();
          }

        if (_cliff > _duration  ||  _duration == 0 ) {
            revert InvalidDurationAndCliffValues();
          }


        // Создавать новый график с уникальным ID
        scheduleId++;
        schedules[scheduleId] = VestingSchedule ({
                                                  initialized: true,              // Флаг существования 
                                                  beneficiary: _beneficiary,      // Адрес получателя (beneficiary)
                                                  cliff: _cliff,                  // Длительность клифа в секундах (cliff)
                                                  start: _start,                  // Время старта (timestamp)
                                                  duration: _duration,            // Общая длительность вестинга в секундах (duration)
                                                  totalAmount: _amount,           // Общее количество токенов (totalAmount)
                                                  released: 0,                    // Сколько уже выпущено (released)
                                                  revocable: _revocable,          // Возможность отзыва (revocable)
                                                  revoked: false                  // Флаг отзыва (revoked)
                                                });
        // Переводить токены из кошелька вызывающего в контракт
        TOKEN.transferFrom(msg.sender, address(this), _amount);

        // Эмитить событие VestingScheduleCreated
        emit VestingScheduleCreated(scheduleId, _beneficiary, _amount, _start, _duration, _cliff); 

        // Возвращать ID созданного графика
        return(scheduleId);
    }

}
    