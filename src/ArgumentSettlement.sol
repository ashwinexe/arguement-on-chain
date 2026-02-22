// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

contract ArgumentSettlement {
    // ============ Types ============

    enum Status {
        Proposed,
        Confirmed,
        Rejected
    }

    struct Settlement {
        uint256 id;
        string topic;
        string category;
        address winner;
        address loser;
        address proposedBy;
        Status status;
        uint256 proposedAt;
        uint256 settledAt;
        bytes32 settlementHash;
    }

    // ============ State ============

    address public immutable partyA;
    address public immutable partyB;

    uint256 public nextId;
    mapping(uint256 => Settlement) public settlements;
    uint256[] public settlementIds;

    mapping(address => uint256) public wins;
    mapping(address => uint256) public losses;

    // ============ Events ============

    event SettlementProposed(
        uint256 indexed id,
        string topic,
        string category,
        address indexed winner,
        address indexed loser,
        address proposedBy
    );

    event SettlementConfirmed(
        uint256 indexed id,
        string topic,
        address indexed winner,
        bytes32 settlementHash
    );

    event SettlementRejected(uint256 indexed id, address indexed rejectedBy);

    event SettlementRecorded(
        uint256 indexed id,
        string topic,
        string category,
        address indexed winner,
        address indexed loser,
        bytes32 settlementHash
    );

    // ============ Errors ============

    error NotAParty();
    error InvalidWinnerLoser();
    error SettlementNotFound();
    error NotInProposedState();
    error CannotConfirmOwnProposal();

    // ============ Modifiers ============

    modifier onlyParties() {
        if (msg.sender != partyA && msg.sender != partyB) revert NotAParty();
        _;
    }

    // ============ Constructor ============

    constructor(address _partyA, address _partyB) {
        partyA = _partyA;
        partyB = _partyB;
    }

    // ============ Write Functions ============

    function proposeSettlement(
        string calldata _topic,
        string calldata _category,
        address _winner,
        address _loser
    ) external onlyParties returns (uint256) {
        if (!_isValidPair(_winner, _loser)) revert InvalidWinnerLoser();

        uint256 id = nextId++;

        settlements[id] = Settlement({
            id: id,
            topic: _topic,
            category: _category,
            winner: _winner,
            loser: _loser,
            proposedBy: msg.sender,
            status: Status.Proposed,
            proposedAt: block.timestamp,
            settledAt: 0,
            settlementHash: bytes32(0)
        });

        settlementIds.push(id);

        emit SettlementProposed(id, _topic, _category, _winner, _loser, msg.sender);
        return id;
    }

    function confirmSettlement(uint256 _id) external onlyParties {
        Settlement storage s = settlements[_id];
        if (s.proposedAt == 0) revert SettlementNotFound();
        if (s.status != Status.Proposed) revert NotInProposedState();
        if (msg.sender == s.proposedBy) revert CannotConfirmOwnProposal();

        s.status = Status.Confirmed;
        s.settledAt = block.timestamp;
        s.settlementHash = keccak256(
            abi.encodePacked(s.id, s.topic, s.winner, s.loser, s.settledAt)
        );

        wins[s.winner]++;
        losses[s.loser]++;

        emit SettlementConfirmed(_id, s.topic, s.winner, s.settlementHash);
    }

    function rejectSettlement(uint256 _id) external onlyParties {
        Settlement storage s = settlements[_id];
        if (s.proposedAt == 0) revert SettlementNotFound();
        if (s.status != Status.Proposed) revert NotInProposedState();
        if (msg.sender == s.proposedBy) revert CannotConfirmOwnProposal();

        s.status = Status.Rejected;

        emit SettlementRejected(_id, msg.sender);
    }

    function recordSettlement(
        string calldata _topic,
        string calldata _category,
        address _winner,
        address _loser
    ) external onlyParties returns (uint256) {
        if (!_isValidPair(_winner, _loser)) revert InvalidWinnerLoser();

        uint256 id = nextId++;

        bytes32 hash = keccak256(
            abi.encodePacked(id, _topic, _winner, _loser, block.timestamp)
        );

        settlements[id] = Settlement({
            id: id,
            topic: _topic,
            category: _category,
            winner: _winner,
            loser: _loser,
            proposedBy: msg.sender,
            status: Status.Confirmed,
            proposedAt: block.timestamp,
            settledAt: block.timestamp,
            settlementHash: hash
        });

        settlementIds.push(id);

        wins[_winner]++;
        losses[_loser]++;

        emit SettlementRecorded(id, _topic, _category, _winner, _loser, hash);
        return id;
    }

    // ============ View Functions ============

    function getSettlement(uint256 _id) external view returns (Settlement memory) {
        if (settlements[_id].proposedAt == 0) revert SettlementNotFound();
        return settlements[_id];
    }

    function getSettlementCount() external view returns (uint256) {
        return settlementIds.length;
    }

    function getScoreboard()
        external
        view
        returns (
            address _partyA,
            uint256 _aWins,
            uint256 _aLosses,
            address _partyB,
            uint256 _bWins,
            uint256 _bLosses
        )
    {
        return (partyA, wins[partyA], losses[partyA], partyB, wins[partyB], losses[partyB]);
    }

    function getRecentHistory(uint256 _count) external view returns (Settlement[] memory) {
        uint256 total = settlementIds.length;
        uint256 found = 0;

        // Count confirmed settlements (up to _count)
        uint256 confirmedCount = 0;
        for (uint256 i = total; i > 0 && confirmedCount < _count; i--) {
            if (settlements[settlementIds[i - 1]].status == Status.Confirmed) {
                confirmedCount++;
            }
        }

        uint256 resultSize = confirmedCount < _count ? confirmedCount : _count;
        Settlement[] memory result = new Settlement[](resultSize);

        for (uint256 i = total; i > 0 && found < resultSize; i--) {
            Settlement memory s = settlements[settlementIds[i - 1]];
            if (s.status == Status.Confirmed) {
                result[found] = s;
                found++;
            }
        }

        return result;
    }

    function getPendingSettlements() external view returns (Settlement[] memory) {
        uint256 total = settlementIds.length;
        uint256 pendingCount = 0;

        for (uint256 i = 0; i < total; i++) {
            if (settlements[settlementIds[i]].status == Status.Proposed) {
                pendingCount++;
            }
        }

        Settlement[] memory result = new Settlement[](pendingCount);
        uint256 idx = 0;
        for (uint256 i = 0; i < total; i++) {
            if (settlements[settlementIds[i]].status == Status.Proposed) {
                result[idx] = settlements[settlementIds[i]];
                idx++;
            }
        }

        return result;
    }

    // ============ Internal ============

    function _isValidPair(address _winner, address _loser) internal view returns (bool) {
        return (_winner == partyA && _loser == partyB) || (_winner == partyB && _loser == partyA);
    }
}
