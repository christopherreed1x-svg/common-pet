// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Context} from "@openzeppelin/contracts/utils/Context.sol";
import {Strings} from "@openzeppelin/contracts/utils/Strings.sol";
import {Base64} from "@openzeppelin/contracts/utils/Base64.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";

import {GoodBuildContext} from "./goodbuild/GoodBuildContext.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

error AlreadySetUp();
error NotForThisWallet();
error CheckTheDetails();
error NotOpenRightNow();
error AlreadyDone();
error NothingToCollect();

abstract contract StudioApp is ReentrancyGuard, GoodBuildContext {
    using SafeERC20 for IERC20;

    IERC20 public immutable gd;
    /// The person this app belongs to: their own wallet, passed in, because GoodBuild's daily contract deploys it.
    address public publisher;
    /// G$ this app holds for people. Never more than its balance.
    uint256 public held;

    event MoneyIn(address indexed from, uint256 amount);
    event MoneyOut(address indexed to, uint256 amount);

    constructor(IERC20 gd_, address publisher_) {
        gd = gd_;
        if (publisher_ != address(0)) _start(publisher_);
    }

    /// Runs only while a pointer to the master is being created: a contract has no code until its creation ends.
    function setUp(address publisher_) external {
        if (address(this).code.length != 0 || publisher_ == address(0)) revert AlreadySetUp();
        _start(publisher_);
    }

    function _start(address publisher_) private {
        publisher = publisher_;
        _begin();
    }

    function _begin() internal virtual {}

    modifier onlyPublisher() {
        if (_msgSender() != publisher) revert NotForThisWallet();
        _;
    }

    function _take(uint256 amount) internal {
        if (amount == 0) revert CheckTheDetails();
        held += amount;
        emit MoneyIn(_msgSender(), amount);
        gd.safeTransferFrom(_msgSender(), address(this), amount);
    }

    function _give(address to, uint256 amount) internal {
        if (amount == 0) return;
        held -= amount;
        emit MoneyOut(to, amount);
        gd.safeTransfer(to, amount);
    }

    function _words(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 96) revert CheckTheDetails();
    }

    /// Longer writing: a page, a pitch, a message.
    function _long(string calldata text) internal pure {
        if (bytes(text).length == 0 || bytes(text).length > 280) revert CheckTheDetails();
    }

    /// Which records a page holds, newest first: the place after its newest one, and how many it has.
    function _page(uint256 count, uint256 back, uint256 size) internal pure returns (uint256 top, uint256 shown) {
        top = back > count / size ? 0 : count - back * size;
        shown = _min(top, size);
    }

    function _pages(uint256 count, uint256 size) internal pure returns (uint256) { return count == 0 ? 1 : (count + size - 1) / size; }

    function _min(uint256 a, uint256 b) internal pure returns (uint256) {
        return a < b ? a : b;
    }
}

contract CommonPet0416 is ERC721, StudioApp {
    using Strings for uint256;

    uint256 public minted;

    constructor(IERC20 gd_, address publisher_) ERC721("", "") StudioApp(gd_, publisher_) {}

    function name() public pure override returns (string memory) { return "Pocket Beast"; }
    function symbol() public pure override returns (string memory) { return "BEAST"; }

    function _msgSender() internal view override(Context, GoodBuildContext) returns (address) { return GoodBuildContext._msgSender(); }
    function _msgData() internal view override(Context, GoodBuildContext) returns (bytes calldata) { return GoodBuildContext._msgData(); }
    function _contextSuffixLength() internal view override(Context, GoodBuildContext) returns (uint256) { return GoodBuildContext._contextSuffixLength(); }

    /// The whole NFT is on Celo: its picture and details come from this contract, not from a website.
    function _art(string memory title, string memory line, string memory colour, uint256 id) private pure returns (string memory) {
        string memory image = Base64.encode(abi.encodePacked(
            '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 320 420"><rect width="320" height="420" rx="24" fill="', colour,
            '"/><circle cx="160" cy="165" r="', (50 + id * 17 % 45).toString(), '" fill="#fff" opacity=".22"/><circle cx="', (90 + id * 53 % 140).toString(),
            '" cy="150" r="34" fill="#fff" opacity=".5"/><g fill="#fff" font-family="sans-serif" text-anchor="middle"><text x="160" y="318" font-size="26" font-weight="700">', title,
            '</text><text x="160" y="350" font-size="17">', line, "</text></g></svg>"));
        return string.concat("data:application/json;base64,", Base64.encode(abi.encodePacked(
            '{"name":"', title, " #", id.toString(), '","description":"', line, '","image":"data:image/svg+xml;base64,', image, '"}')));
    }

    error ItIsFullToday();
    error OneBeastEach();

    struct Beast { uint256 id; address owner; string name; uint256 xp; uint256 streak; uint256 lastDay; uint256 speed; uint256 strength; uint256 wit; }
    struct Look { uint256 time; uint256 pages; uint256 beasts; uint256 feeds; uint256 treats; uint256 mine; bool fed; bool treated; Beast my; Beast[] top; }

    uint256 public constant TREAT = 5 ether;
    uint256 public feeds;
    uint256 public treats;
    mapping(uint256 => Beast) private beasts;
    mapping(address => uint256) public beastOf;
    mapping(address => uint256) public lastTreat;

    function adopt(string calldata name_) external {
        _words(name_);
        address me = _msgSender();
        if (beastOf[me] != 0) revert OneBeastEach();
        uint256 id = ++minted;
        beasts[id] = Beast(id, me, name_, 0, 0, 0, 1, 1, 1);
        _mint(me, id);
    }

    function feed(uint8 train) external {
        uint256 id = beastOf[_msgSender()];
        if (id == 0) revert NotForThisWallet();
        if (train > 2) revert CheckTheDetails();
        Beast storage beast = beasts[id];
        uint256 today = block.timestamp / 1 days;
        if (beast.lastDay == today) revert ItIsFullToday();
        beast.streak = beast.lastDay + 1 == today ? beast.streak + 1 : 1;
        beast.lastDay = today;
        beast.xp += 10 + _min(beast.streak, 10);
        if (train == 0) ++beast.speed; else if (train == 1) ++beast.strength; else ++beast.wit;
        ++feeds;
    }

    function treat(uint256 id) external nonReentrant {
        address to = _requireOwned(id);
        address me = _msgSender();
        uint256 today = block.timestamp / 1 days;
        if (to == me) revert NotForThisWallet();
        if (lastTreat[me] == today) revert AlreadyDone();
        lastTreat[me] = today;
        beasts[id].xp += 5;
        ++treats;
        _take(TREAT);
        _give(to, TREAT);
    }

    /// Level 1 needs nothing, level 2 needs 20, level 3 needs 60, then 120, 200 and so on.
    function levelOf(uint256 id) public view returns (uint256 level) {
        level = 1;
        while (level < 50 && beasts[id].xp >= 10 * level * (level + 1)) ++level;
    }

    function _update(address to, uint256 id, address auth) internal override returns (address from) {
        if (to != address(0) && beastOf[to] != 0) revert OneBeastEach();
        from = super._update(to, id, auth);
        beastOf[from] = 0;
        beastOf[to] = id;
        beasts[id].owner = to;
    }

    function tokenURI(uint256 id) public view override returns (string memory) {
        _requireOwned(id);
        return _art("Pocket Beast", string.concat("Level ", levelOf(id).toString()), "#1f5b2e", id);
    }

    function look(address user, uint256 back) external view returns (Look memory v) {
        uint256 id = beastOf[user];
        (uint256 top, uint256 size) = _page(minted, back, 12);
        v = Look(block.timestamp, _pages(minted, 12), minted, feeds, treats, id, id != 0 && beasts[id].lastDay == block.timestamp / 1 days, lastTreat[user] == block.timestamp / 1 days, beasts[id], new Beast[](size));
        for (uint256 i; i < size; ++i) v.top[i] = beasts[top - i];
    }
}
