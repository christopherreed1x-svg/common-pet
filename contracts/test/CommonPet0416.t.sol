// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test, Actor} from "@goodbuild/Test.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

interface PaymentObserver { function onFixturePayment() external; }

contract CallbackDollar is ERC20 {
    PaymentObserver private observer;
    uint256 public callbacks;

    constructor() ERC20("Test Dollar", "TEST") {}
    function mint(address to, uint256 amount) external { _mint(to, amount); }
    function observe(PaymentObserver next) external { observer = next; }

    function _update(address from, address to, uint256 amount) internal override {
        super._update(from, to, amount);
        PaymentObserver next = observer;
        if (address(next) != address(0)) {
            delete observer;
            ++callbacks;
            next.onFixturePayment();
        }
    }
}

import {CommonPet0416} from "../CommonPet0416.sol";

contract CommonPet0416Test is Test, PaymentObserver {
    CallbackDollar private gd;
    CommonPet0416 private app;
    Actor private guest;
    Actor private another;
    bool private nestedBlocked;

    function setUp() public {
        gd = new CallbackDollar();
        app = new CommonPet0416(gd, address(this));
        guest = newActor();
        another = newActor();
        gd.mint(address(this), 10000 ether);
        gd.mint(address(guest), 10000 ether);
        gd.approve(address(app), 10000 ether);
        guest.exec(address(app), abi.encodeCall(app.adopt, ("Biscuit")));
    }

    function testExploitUnauthorizedCall() public {
        expectRevert(another, address(app), abi.encodeCall(app.feed, (0)), "no beast, nothing to feed");
        expectRevert(another, address(app), abi.encodeWithSignature("transferFrom(address,address,uint256)", address(guest), address(another), 1), "a stranger cannot take a beast");
    }

    function testExploitReentrancy() public {
        gd.observe(this);
        app.treat(1);
        assertEq(gd.callbacks(), 1, "ERC20 observer ran during payment");
        assertTrue(nestedBlocked, "the nested operation was blocked");
        assertEq(app.treats(), 1, "one treat");
        assertEq(gd.balanceOf(address(guest)), 10005 ether, "the owner got the treat");
    }

    function onFixturePayment() external {
        require(msg.sender == address(gd));
        try app.treat(1) {} catch { nestedBlocked = true; }
    }

    function testOwnerIsTheWalletPassedIn() public {
        assertEq(app.publisher(), address(this), "the wallet passed in is the publisher");
    }

    
}
